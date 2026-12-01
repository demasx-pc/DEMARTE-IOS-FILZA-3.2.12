// ThreeOneOSSix/helpers/DevicePatchService.swift
import Foundation

enum DevicePatchService {
    static func apply(project: PatchProject) throws -> PatchTransactionReceipt {
        let bundleIDs = orderedBundleIdentifiers(in: project)
        return try withResolvedContainers(bundleIDs: bundleIDs, writable: true) { roots in
            try PatchTransaction.apply(
                project: project,
                backupRoot: try PatchProjectLibrary.backupRootURL(),
                containerResolver: { bundleID in
                    guard let root = roots[bundleID] else {
                        throw PatchPackageError.targetAppUnavailable(bundleID)
                    }
                    return root
                }
            )
        }
    }

    static func inspectRestore(receipt: PatchTransactionReceipt) throws -> PatchRestoreInspection {
        let bundleIDs = try PatchTransaction.requiredBundleIdentifiers(for: receipt)
        return try withResolvedContainers(bundleIDs: bundleIDs, writable: false) { roots in
            try PatchTransaction.inspectRestore(
                receipt: receipt,
                containerResolver: { bundleID in
                    guard let root = roots[bundleID] else {
                        throw PatchPackageError.targetAppUnavailable(bundleID)
                    }
                    return root
                }
            )
        }
    }

    static func restore(
        receipt: PatchTransactionReceipt,
        allowChangedTargets: Bool = false
    ) throws {
        let bundleIDs = try PatchTransaction.requiredBundleIdentifiers(for: receipt)
        try withResolvedContainers(bundleIDs: bundleIDs, writable: true) { roots in
            try PatchTransaction.restore(
                receipt: receipt,
                allowChangedTargets: allowChangedTargets,
                containerResolver: { bundleID in
                    guard let root = roots[bundleID] else {
                        throw PatchPackageError.targetAppUnavailable(bundleID)
                    }
                    return root
                }
            )
        }
    }

    static func resetToAppliedState(
        receipt: PatchTransactionReceipt,
        project: PatchProject
    ) throws {
        let bundleIDs = try PatchTransaction.requiredBundleIdentifiers(for: receipt)
        try withResolvedContainers(bundleIDs: bundleIDs, writable: true) { roots in
            try PatchTransaction.resetToAppliedState(
                receipt: receipt,
                fallbackProject: project,
                containerResolver: { bundleID in
                    guard let root = roots[bundleID] else {
                        throw PatchPackageError.targetAppUnavailable(bundleID)
                    }
                    return root
                }
            )
        }
    }

    static func latestReceipt(projectID: UUID) -> PatchTransactionReceipt? {
        guard let backupRoot = try? PatchProjectLibrary.backupRootURL() else { return nil }
        return PatchTransaction.latestReceipt(projectID: projectID, backupRoot: backupRoot)
    }

    private static func orderedBundleIdentifiers(in project: PatchProject) -> [String] {
        project.allBundleIdentifiers
    }

    // A failed patch leaves a rolled-back journal, so a second attempt is safe.
    // Retry only on failures that a stale token, a stale container lookup or a
    // transient read-back mismatch can cause. Semantic refusals pass through.
    private static func shouldRetry(_ error: Error) -> Bool {
        if let patchError = error as? PatchPackageError {
            switch patchError {
            case .applyFailed, .restoreFailed, .resetFailed, .targetAppUnavailable:
                return true
            case .restoreTargetsChanged, .projectAlreadyApplied, .targetOccupied:
                return false
            default:
                return false
            }
        }
        if let grantFailure = error as? GrantFailure,
           case .denied(let code, _, _) = grantFailure {
            return code == -5 || code == -6 || code == -7 || code == -8
        }
        return GrantRetry.isPermissionDenied(error)
    }

    private static func withResolvedContainers<T>(
        bundleIDs: [String],
        writable: Bool = true,
        operation: ([String: URL]) throws -> T
    ) throws -> T {
        // Force a cold cache on every patch write. The 60 s worse_query
        // identifier-map TTL and the token LRU are dropped here, before any
        // grant is issued, so apply and restore can run back-to-back.
        SandboxAccess.invalidateWorseQueryCache()
        SandboxAccess.invalidateProbeCache()

        do {
            return try perform(bundleIDs: bundleIDs, writable: writable, operation: operation)
                } catch {
            guard shouldRetry(error) else { throw error }
            SandboxAccess.invalidateWorseQueryCache()
            SandboxAccess.invalidateProbeCache()
            // A cached container path can point at a UUID that no longer exists
            // (app reinstalled between sessions); drop it so the retry rescans.
            ContainerStore.invalidateResolvedContainerPaths()
            return try perform(bundleIDs: bundleIDs, writable: writable, operation: operation)
        }
    }

    private static func perform<T>(
        bundleIDs: [String],
        writable: Bool,
        operation: ([String: URL]) throws -> T
    ) throws -> T {
        var roots: [String: URL] = [:]
        var paths: [String] = []

        for bundleID in bundleIDs {
            guard let path = ContainerStore.resolveAppContainerPath(bundleID: bundleID),
                  ContainerStore.isApplicationContainerPath(path) else {
                throw PatchPackageError.targetAppUnavailable(bundleID)
            }
            roots[bundleID] = PatchPathValidator.canonicalFileURL(
                URL(fileURLWithPath: path, isDirectory: true)
            )
            paths.append(path)
        }

        return try withGrants(paths, writable: writable) {
            try operation(roots)
        }
    }

    // Nest one grant per target container and keep every token alive until the
    // transaction finishes. withGrant also carries the EPERM/EACCES self-heal:
    // invalidate the token cache, re-grant, retry the body exactly once.
    private static func withGrants<T>(
        _ paths: [String],
        writable: Bool,
        body: () throws -> T
    ) throws -> T {
        guard let first = paths.first else { return try body() }
        return try SandboxAccess.withGrant(directory: first, writable: writable) {
            try withGrants(Array(paths.dropFirst()), writable: writable, body: body)
        }
    }
}

extension DevicePatchService {
    enum CycleTestError: Error {
        case invalidCycleCount
    }

    struct CycleReport: Sendable {
        let cycle: Int
        let receiptID: UUID
        let restored: Bool
    }

    /// Lobby→training cadence. No Task.sleep remains: the 60 s identifier-map
    /// TTL and the 10 s filesystem-list TTL are replaced by explicit cache
    /// drops in withResolvedContainers.
    static func runFastCycles(
        project: PatchProject,
        cycles: Int = 3,
        leaveLastApplied: Bool = false,
        progress: @escaping (String) -> Void,
        completion: @escaping (Result<[CycleReport], Error>) -> Void
    ) {
        Task.detached(priority: .userInitiated) {
            do {
                guard (1...10).contains(cycles) else {
                    throw CycleTestError.invalidCycleCount
                }

                var reports: [CycleReport] = []

                for cycle in 1...cycles {
                    await MainActor.run { progress("apply \(cycle)") }
                    let receipt = try apply(project: project)

                    await MainActor.run { progress("restore \(cycle)") }
                    // Same path as the UI's "Restore Anyway": snapshot the
                    // current state first, roll everything back on failure.
                    try restore(receipt: receipt, allowChangedTargets: true)

                    reports.append(
                        CycleReport(cycle: cycle, receiptID: receipt.id, restored: true)
                    )
                }

                if leaveLastApplied {
                    await MainActor.run { progress("final apply") }
                    let receipt = try apply(project: project)
                    reports.append(
                        CycleReport(cycle: cycles + 1, receiptID: receipt.id, restored: false)
                    )
                }

                await MainActor.run { completion(.success(reports)) }
            } catch {
                await MainActor.run { completion(.failure(error)) }
            }
        }
    }
}
