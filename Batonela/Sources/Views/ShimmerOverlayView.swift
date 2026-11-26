import SwiftUI

struct ShimmerOverlayView: View {
    let size: CGSize
    @State private var sweepProgress: CGFloat = -0.6
    @State private var sparkleOpacity: Double = 0.0

    private let sparkleOffsets: [(x: CGFloat, y: CGFloat, size: CGFloat, delay: Double)] = [
        (0.18, 0.22, 14, 0.1),
        (0.76, 0.19, 18, 0.35),
        (0.45, 0.38, 12, 0.55),
        (0.82, 0.54, 16, 0.25),
        (0.24, 0.68, 15, 0.65),
        (0.62, 0.78, 13, 0.45),
        (0.35, 0.85, 11, 0.80)
    ]

    var body: some View {
        ZStack {
            // Diagonal luminous watercolor glaze sweep
            LinearGradient(
                colors: [
                    .clear,
                    Color.white.opacity(0.42),
                    BatonelaTheme.antiqueGold.opacity(0.28),
                    Color.white.opacity(0.42),
                    .clear
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(width: size.width * 1.6, height: size.height * 1.6)
            .offset(x: sweepProgress * size.width, y: sweepProgress * size.height * 0.4)
            .blendMode(.screen)

            // Delicate botanical sparkles
            ForEach(0..<sparkleOffsets.count, id: \.self) { idx in
                let item = sparkleOffsets[idx]
                Image(systemName: "sparkle")
                    .font(.system(size: item.size, weight: .light))
                    .foregroundStyle(BatonelaTheme.antiqueGold.opacity(0.9))
                    .shadow(color: .white.opacity(0.8), radius: 4)
                    .position(x: size.width * item.x, y: size.height * item.y)
                    .opacity(sparkleOpacity)
                    .scaleEffect(sparkleOpacity > 0.5 ? 1.08 : 0.75)
                    .animation(
                        .easeInOut(duration: 1.4)
                        .repeatForever(autoreverses: true)
                        .delay(item.delay),
                        value: sparkleOpacity
                    )
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4)) {
                sweepProgress = 1.2
            }
            withAnimation(.easeIn(duration: 0.7)) {
                sparkleOpacity = 1.0
            }
        }
    }
}
