import SwiftUI

struct LightningBoltShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height

        p.move(to: CGPoint(x: w * 0.58, y: h * 0.0))
        p.addLine(to: CGPoint(x: w * 0.36, y: h * 0.28))
        p.addLine(to: CGPoint(x: w * 0.52, y: h * 0.30))
        p.addLine(to: CGPoint(x: w * 0.28, y: h * 0.56))
        p.addLine(to: CGPoint(x: w * 0.46, y: h * 0.56))
        p.addLine(to: CGPoint(x: w * 0.18, y: h * 1.0))
        p.addLine(to: CGPoint(x: w * 0.62, y: h * 0.48))
        p.addLine(to: CGPoint(x: w * 0.44, y: h * 0.46))
        p.addLine(to: CGPoint(x: w * 0.72, y: h * 0.18))
        p.addLine(to: CGPoint(x: w * 0.54, y: h * 0.18))
        p.closeSubpath()
        return p
    }
}

struct LightningTransitionOverlay: View {
    @Binding var isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var flashOpacity: Double = 0
    @State private var boltOpacity: Double = 0
    @State private var boltScale: CGFloat = 0.7
    @State private var boltY: CGFloat = -40
    @State private var glowOpacity: Double = 0
    @State private var shake: CGFloat = 0

    var body: some View {
        ZStack {
            // Flash roxo de fundo
            RadialGradient(
                colors: [
                    Color(red: 0.75, green: 0.35, blue: 1.0).opacity(0.95),
                    Color(red: 0.35, green: 0.0, blue: 0.75).opacity(0.55),
                    Color.black.opacity(0.0)
                ],
                center: .center,
                startRadius: 10,
                endRadius: 520
            )
            .opacity(flashOpacity)
            .ignoresSafeArea()

            // Brilho central
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.9),
                            Color(red: 0.7, green: 0.3, blue: 1.0).opacity(0.8),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: 180
                    )
                )
                .frame(width: 320, height: 320)
                .blur(radius: 10)
                .opacity(glowOpacity)
                .blendMode(.screen)

            // Raio principal
            LightningBoltShape()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white,
                            Color(red: 0.85, green: 0.55, blue: 1.0),
                            Color(red: 0.55, green: 0.1, blue: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 180, height: 420)
                .shadow(color: Color(red: 0.75, green: 0.25, blue: 1.0).opacity(0.95), radius: 18)
                .shadow(color: Color.white.opacity(0.9), radius: 6)
                .overlay(
                    LightningBoltShape()
                        .stroke(Color.white.opacity(0.95), lineWidth: 2)
                        .blur(radius: 0.5)
                )
                .scaleEffect(boltScale)
                .offset(y: boltY)
                .opacity(boltOpacity)
                .blendMode(.screen)

            // Raios secundários
            Group {
                LightningBoltShape()
                    .fill(Color(red: 0.8, green: 0.45, blue: 1.0).opacity(0.9))
                    .frame(width: 90, height: 220)
                    .offset(x: -110, y: -60)
                    .rotationEffect(.degrees(-12))
                    .blur(radius: 0.5)

                LightningBoltShape()
                    .fill(Color(red: 0.8, green: 0.45, blue: 1.0).opacity(0.9))
                    .frame(width: 80, height: 200)
                    .offset(x: 120, y: 40)
                    .rotationEffect(.degrees(14))
                    .blur(radius: 0.5)
            }
            .shadow(color: Color.purple.opacity(0.9), radius: 12)
            .opacity(boltOpacity * 0.75)
            .blendMode(.screen)

            // Flash branco rápido (impacto)
            Color.white
                .opacity(glowOpacity * 0.35)
                .ignoresSafeArea()
                .blendMode(.screen)
        }
        .offset(x: shake)
        .allowsHitTesting(false)
        .onChange(of: isActive) { active in
            if active { play() }
        }
    }

    private func play() {
        if reduceMotion {
            flashOpacity = 0.35
            boltOpacity = 1
            glowOpacity = 0.4
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                withAnimation(.easeOut(duration: 0.2)) {
                    flashOpacity = 0
                    boltOpacity = 0
                    glowOpacity = 0
                    isActive = false
                }
            }
            return
        }

        // reset
        flashOpacity = 0
        boltOpacity = 0
        boltScale = 0.7
        boltY = -40
        glowOpacity = 0
        shake = 0

        // impacto
        withAnimation(.easeOut(duration: 0.06)) {
            flashOpacity = 0.85
            glowOpacity = 1.0
            boltOpacity = 1.0
            boltScale = 1.05
            boltY = 0
        }

        // tremida rápida
        withAnimation(.linear(duration: 0.05).repeatCount(4, autoreverses: true)) {
            shake = 8
        }

        // settle
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.easeOut(duration: 0.12)) {
                boltScale = 1.0
                shake = 0
            }
        }

        // fade out
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            withAnimation(.easeOut(duration: 0.35)) {
                flashOpacity = 0
                boltOpacity = 0
                glowOpacity = 0
                boltScale = 1.08
            }
        }

        // desligar overlay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.75) {
            isActive = false
            boltScale = 0.7
            boltY = -40
        }
    }
}

extension View {
    func lightningTransition(active: Binding<Bool>) -> some View {
        overlay {
            LightningTransitionOverlay(isActive: active)
        }
    }
}
