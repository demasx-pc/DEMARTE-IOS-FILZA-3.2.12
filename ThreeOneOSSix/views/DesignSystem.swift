import SwiftUI
import UIKit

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
                .buttonStyle(.appBubble)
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

    init(flakeCount: Int = 28) {
        self.flakeCount = flakeCount
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                ForEach(0..<flakeCount, id: \.self) { index in
                    SnowFlakeView(
                        containerSize: size,
                        index: index,
                        reduceMotion: reduceMotion
                    )
                }
            }
            .frame(width: size.width, height: size.height)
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

    @State private var yOffset: CGFloat = -60
    @State private var xDrift: CGFloat = 0
    @State private var opacity: Double = 0.0
    @State private var rotation: Double = 0

    private let symbols = ["✻"]

    private var seed: CGFloat { CGFloat((index * 37) % 100) / 100.0 }
    private var xSeed: CGFloat { CGFloat((index * 73 + 17) % 100) / 100.0 }
    private var ySeed: CGFloat { CGFloat((index * 41 + 29) % 100) / 100.0 }
    private var symbol: String { symbols[index % symbols.count] }
    private var flakeSize: CGFloat { 6 + (seed * 9) }
    private var xBase: CGFloat { max(containerSize.width, 1) * xSeed }
    private var fallDuration: Double { 8.0 + Double(seed) * 7.0 }
    private var driftAmount: CGFloat { 10 + (seed * 18) }
    private var initialDelay: Double { 0 }

    var body: some View {
        Text(symbol)
            .font(.system(size: flakeSize))
            .foregroundStyle(.white.opacity(0.88))
            .shadow(color: .white.opacity(0.30), radius: 2)
            .rotationEffect(.degrees(rotation))
            .position(
                x: min(max(8, xBase + xDrift), max(containerSize.width - 8, 8)),
                y: yOffset
            )
            .opacity(opacity)
            .onAppear { start() }
    }

    private func start() {
        let h = max(containerSize.height, 1)

        if reduceMotion {
            yOffset = h * (0.15 + (ySeed * 0.7))
            xDrift = 0
            opacity = 0.28
            rotation = 0
            return
        }

        let startY = (ySeed * (h + 120)) - 60

        var t = Transaction()
        t.disablesAnimations = true
        withTransaction(t) {
            opacity = 0.45 + (Double(seed) * 0.35)
            xDrift = 0
            rotation = 0
            yOffset = startY
        }

        withAnimation(.easeInOut(duration: 3.0 + Double(seed)).repeatForever(autoreverses: true)) {
            xDrift = driftAmount
        }
        withAnimation(.linear(duration: 6.0 + Double(seed) * 4.0).repeatForever(autoreverses: false)) {
            rotation = 360
        }

        let totalTravel = h + 120
        let remaining = max(40, (h + 60) - startY)
        let firstDuration = fallDuration * Double(remaining / totalTravel)

        DispatchQueue.main.async {
            animateFall(duration: max(0.4, firstDuration), height: h, first: true)
        }
    }

    private func animateFall(duration: Double, height: CGFloat, first: Bool) {
        let h = max(containerSize.height, 1)
        let endY = h + 60
        let startY: CGFloat = -60 - (ySeed * 120)

        if !first {
            var t = Transaction()
            t.disablesAnimations = true
            withTransaction(t) { yOffset = startY }
        }

        withAnimation(.linear(duration: duration)) {
            yOffset = endY
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            guard !reduceMotion else { return }
            animateFall(duration: fallDuration, height: h, first: false)
        }
    }
}

// MARK: - Touch feedback (bubble)

struct AppBubbleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let base = configuration.label
            .scaleEffect(configuration.isPressed ? 0.84 : 1.0)
            .opacity(configuration.isPressed ? 0.58 : 1.0)
            .brightness(configuration.isPressed ? -0.10 : 0)
            .animation(.spring(response: 0.16, dampingFraction: 0.38, blendDuration: 0.05), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed {
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 1.0)
                }
            }

        if configuration.role == .destructive {
            base.foregroundStyle(.red)
        } else {
            base
        }
    }
}
extension ButtonStyle where Self == AppBubbleButtonStyle {
    static var appBubble: AppBubbleButtonStyle { .init() }
}

struct AppPressEffectModifier: ViewModifier {
    @GestureState private var pressed = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(pressed ? 0.90 : 1.0)
            .opacity(pressed ? 0.72 : 1.0)
            .animation(.spring(response: 0.16, dampingFraction: 0.42), value: pressed)
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .updating($pressed) { _, state, _ in
                        state = true
                    }
                    .onChanged { _ in
                        UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.9)
                    }
            )
    }
}
extension View {
    func appPressEffect() -> some View {
        modifier(AppPressEffectModifier())
    }
}

enum AppWindowTransition {
    static let tab = AnyTransition.asymmetric(
        insertion: .move(edge: .trailing).combined(with: .opacity),
        removal: .move(edge: .leading).combined(with: .opacity)
    )
}

extension View {
    func appTabTransition() -> some View {
        self.transition(AppWindowTransition.tab)
    }
}
