import SwiftUI

/// Splash screen adhering strictly to `design.md` §10:
/// - Undistorted splash flower from `splash.jpeg` centered at ~40% width (or seamless full portrait canvas on iPhone)
/// - "Batonela" underneath in 40pt SemiBold Serif (`ink`)
/// - Only animation: flower fades in (`0 -> 1` over `800 ms`)
/// - Duration: ~1.8s, followed by 350ms crossfade to main gallery
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var flowerOpacity: Double = 0.0

    var body: some View {
        GeometryReader { geo in
            let isPortraitPhone = geo.size.height > geo.size.width && geo.size.width < 600
            let flowerWidth = min(geo.size.width * 0.42, geo.size.height * 0.34, 280)

            ZStack {
                BatonelaTheme.paper.ignoresSafeArea()

                if isPortraitPhone {
                    // Undistorted iPhone-resolution SplashArtwork with gentle flower fade-in
                    ZStack(alignment: .bottom) {
                        BatonelaTheme.splashCream.ignoresSafeArea()

                        Image("SplashArtwork")
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: geo.size.width, maxHeight: geo.size.height)
                            .opacity(flowerOpacity)

                        Text("Batonela")
                            .font(BatonelaTypography.splashTitle)
                            .foregroundStyle(BatonelaTheme.ink)
                            .padding(.bottom, max(56, geo.size.height * 0.10))
                    }
                } else {
                    // Adaptive centered composition for iPad & Landscape (zero stretching or clipping)
                    VStack(spacing: 24) {
                        Spacer()

                        Image("SplashFlower")
                            .resizable()
                            .scaledToFit()
                            .frame(width: flowerWidth)
                            .opacity(flowerOpacity)

                        Text("Batonela")
                            .font(BatonelaTypography.splashTitle)
                            .foregroundStyle(BatonelaTheme.ink)

                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(BatonelaTheme.paper)
                }
            }
        }
        .onAppear {
            if reduceMotion {
                flowerOpacity = 1.0
            } else {
                withAnimation(.easeInOut(duration: 0.8)) {
                    flowerOpacity = 1.0
                }
            }
        }
    }
}
