import SwiftUI

public struct ConfettiParticle: Identifiable {
    public let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var color: Color
    var rotation: Double
    var speedY: CGFloat
    var speedX: CGFloat
    var opacity: Double
}

public struct ConfettiView: View {
    @State private var particles: [ConfettiParticle] = []
    @State private var timer: Timer?

    private let colors: [Color] = [
        AppTheme.primaryBlue, .yellow, AppTheme.neonGreen, .orange, .pink, .purple, AppTheme.runwayLime
    ]

    public init() {}

    public var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(particles) { p in
                    Rectangle()
                        .fill(p.color)
                        .frame(width: p.size, height: p.size * 1.45)
                        .rotationEffect(.degrees(p.rotation))
                        .position(x: p.x, y: p.y)
                        .opacity(p.opacity)
                }
            }
            .onAppear {
                spawnParticles(in: geometry.size)
                startAnimation(in: geometry.size)
            }
            .onDisappear {
                timer?.invalidate()
                timer = nil
            }
        }
        .allowsHitTesting(false)
    }

    private func spawnParticles(in size: CGSize) {
        var next: [ConfettiParticle] = []
        for _ in 0..<45 {
            next.append(
                ConfettiParticle(
                    x: CGFloat.random(in: size.width * 0.08...max(size.width * 0.92, 40)),
                    y: CGFloat.random(in: -40...max(size.height * 0.25, 40)),
                    size: CGFloat.random(in: 8...14),
                    color: colors.randomElement() ?? .yellow,
                    rotation: Double.random(in: 0...360),
                    speedY: CGFloat.random(in: 4...9),
                    speedX: CGFloat.random(in: -2...2),
                    opacity: 1.0
                )
            )
        }
        particles = next
    }

    private func startAnimation(in size: CGSize) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { _ in
            for i in particles.indices {
                particles[i].y += particles[i].speedY
                particles[i].x += particles[i].speedX
                particles[i].rotation += 4.0
                if particles[i].y > size.height * 0.72 {
                    particles[i].opacity = max(particles[i].opacity - 0.03, 0.0)
                }
            }
        }
    }
}
