import SwiftUI

enum AppTheme {
    static let accent = Color(
        uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.78, green: 0.66, blue: 1.00, alpha: 1.00)
                : UIColor(red: 0.55, green: 0.39, blue: 0.90, alpha: 1.00)
        }
    )
    static let pageBackground = Color(uiColor: .systemBackground)
    static let consoleBackground = Color(uiColor: .secondarySystemBackground)
    static let pageInset: CGFloat = 16
    static let rowIconSize: CGFloat = 17
    static let rowIconFrame: CGFloat = 28
    static let fileRowIconSize: CGFloat = 17
    static let fileRowIconFrame: CGFloat = 30
    static let fileRowHeight: CGFloat = 60
    static let appIconSize: CGFloat = 32
    static let emptyIconSize: CGFloat = 30
    static let selectionIconSize: CGFloat = 18
    static let contentCardCornerRadius: CGFloat = 20
    static let contentCardInset: CGFloat = 16
    static let contentCardPadding: CGFloat = 16
}

struct AppCardBorder: View {
    var body: some View {
        RoundedRectangle(
            cornerRadius: AppTheme.contentCardCornerRadius,
            style: .continuous
        )
        .strokeBorder(
            Color(uiColor: .separator).opacity(0.22),
            lineWidth: 0.5
        )
        .accessibilityHidden(true)
    }
}

struct AppRowIcon: View {
    let systemName: String
    var tint: Color = AppTheme.accent
    var symbolSize: CGFloat = AppTheme.rowIconSize
    var frameSize: CGFloat = AppTheme.rowIconFrame

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(tint.opacity(0.12))
            Image(systemName: systemName)
                .font(.system(size: symbolSize, weight: .medium))
                .foregroundStyle(tint)
        }
        .frame(width: frameSize, height: frameSize)
        .accessibilityHidden(true)
    }
}

struct AppSearchField: View {
    @Binding var text: String
    let prompt: String
    let clearLabel: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            TextField(prompt, text: $text)
                .font(.body)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)

            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(clearLabel)
            }
       }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}

struct AppLogo: View {
    var size: CGFloat = 44

    var body: some View {
        Group {
            if let icon = UIImage(named: "AppIcon60x60")
                ?? Bundle.main.path(forResource: "AppIcon60x60@2x", ofType: "png").flatMap(UIImage.init(contentsOfFile:))
                ?? UIImage(named: "AppIcon") {
                Image(uiImage: icon)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "slider.horizontal.3")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.accent)
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
        .accessibilityHidden(true)
    }
}

// MARK: - Seasonal (Christmas)

struct SeasonalSnowOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let flakeCount: Int

    init(flakeCount: Int = 26) {
        self.flakeCount = flakeCount
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                ForEach(0..<flakeCount, id: \.self) { index in
                    SnowFlakeView(
                        containerSize: proxy.size,
                        index: index,
                        reduceMotion: reduceMotion
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct SnowFlakeView: View {
    let containerSize: CGSize
    let index: Int
    let reduceMotion: Bool

    @State private var yOffset: CGFloat = -40
    @State private var xDrift: CGFloat = 0
    @State private var opacity: Double = 0.0

    private var seed: CGFloat { CGFloat((index * 37) % 100) / 100.0 }
    private var size: CGFloat { 6 + (seed * 8) }              // 6...14
    private var xBase: CGFloat {
        let w = max(containerSize.width, 1)
        return w * seed
    }
    private var fallDuration: Double { 11 + Double(seed) * 9 }  // 11...20s (lento)
    private var delay: Double { Double(index) * 0.35 }
    private var drift: CGFloat { 10 + seed * 18 }

    var body: some View {
        Text("❄︎")
            .font(.system(size: size))
            .foregroundStyle(.white.opacity(0.88))
            .shadow(color: .white.opacity(0.35), radius: 2)
            .position(x: min(max(8, xBase + xDrift), max(containerSize.width - 8, 8)),
                      y: yOffset)
            .opacity(opacity)
            .onAppear {
                let h = max(containerSize.height, 1)
                if reduceMotion {
                    yOffset = h * (0.15 + seed * 0.7)
                    xDrift = 0
                    opacity = 0.25
                    return
                }
                yOffset = -30 - (seed * 140)
                opacity = 0.0
                withAnimation(.easeOut(duration: 0.8).delay(delay)) {
                    opacity = 0.45 + Double(seed) * 0.40
                }
                withAnimation(
                    .linear(duration: fallDuration)
                    .delay(delay)
                    .repeatForever(autoreverses: false)
                ) {
                    yOffset = h + 40
                }
                withAnimation(
                    .easeInOut(duration: 3.2)
                    .delay(delay)
                    .repeatForever(autoreverses: true)
                ) {
                    xDrift = drift
                }
            }
    }
}
