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
                },
                backupCenter: .shared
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
        do {
            return try perform(bundleIDs: bundleIDs, writable: writable, operation: operation)
        } catch {
            guard shouldRetry(error) else { throw error }
            SandboxAccess.invalidateWorseQueryCache()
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
