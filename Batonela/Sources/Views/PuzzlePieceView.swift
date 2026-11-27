import SwiftUI

/// Renders a single puzzle tile adhering to `design.md` §4 & §8:
/// - Zero drop shadows
/// - Thin `hairline` (`#DCD5C9`) separation lines that vanish along merged edges
/// - Back side: `paper` (`#FBF8F1`) background with `18pt` Cormorant Garamond / Serif text in `ink`
struct PuzzlePieceView: View {
    let sliceImage: UIImage?
    let backTextChunk: String
    let size: CGSize
    let isFlipped: Bool
    let mergedEdges: Edge.Set
    let totalPieces: Int

    var body: some View {
        ZStack {
            frontFace
                .opacity(isFlipped ? 0 : 1)

            backFace
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(isFlipped ? 1 : 0)
        }
        .frame(width: size.width, height: size.height)
        .overlay(unmergedHairlineOverlay)
        .rotation3DEffect(
            .degrees(isFlipped ? 180 : 0),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.35
        )
    }

    @ViewBuilder
    private var frontFace: some View {
        if let sliceImage {
            Image(uiImage: sliceImage)
                .resizable()
                .frame(width: size.width, height: size.height)
        } else {
            Rectangle()
                .fill(BatonelaTheme.paperDeep)
        }
    }

    private var backFace: some View {
        let baseFontSize: CGFloat = totalPieces >= 28 ? 11.5 : (totalPieces >= 18 ? 13 : (totalPieces >= 10 ? 14 : 15))
        return ZStack {
            Rectangle()
                .fill(BatonelaTheme.paper)
            Text(backTextChunk)
                .font(BatonelaTypography.botanicalCardText(size: baseFontSize))
                .foregroundStyle(BatonelaTheme.ink)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.45)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
        }
    }

    private var unmergedHairlineOverlay: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            var path = Path()

            if !mergedEdges.contains(.top) {
                path.move(to: CGPoint(x: 0, y: 0.5))
                path.addLine(to: CGPoint(x: w, y: 0.5))
            }
            if !mergedEdges.contains(.bottom) {
                path.move(to: CGPoint(x: 0, y: h - 0.5))
                path.addLine(to: CGPoint(x: w, y: h - 0.5))
            }
            if !mergedEdges.contains(.leading) {
                path.move(to: CGPoint(x: 0.5, y: 0))
                path.addLine(to: CGPoint(x: 0.5, y: h))
            }
            if !mergedEdges.contains(.trailing) {
                path.move(to: CGPoint(x: w - 0.5, y: 0))
                path.addLine(to: CGPoint(x: w - 0.5, y: h))
            }

            context.stroke(path, with: .color(BatonelaTheme.inkSoft.opacity(0.32)), lineWidth: 1.15)
        }
        .allowsHitTesting(false)
    }
}
