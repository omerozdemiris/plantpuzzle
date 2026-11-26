import SwiftUI

struct PuzzlePieceView: View {
    let sliceImage: UIImage?
    let backTextChunk: String
    let size: CGSize
    let isFlipped: Bool
    let isMergedWithAll: Bool
    let totalPieces: Int

    var body: some View {
        ZStack {
            // Front Face: Watercolor Artwork Slice
            frontFace
                .opacity(isFlipped ? 0 : 1)

            // Back Face: Pure Text Chunk (no artwork)
            backFace
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                .opacity(isFlipped ? 1 : 0)
        }
        .frame(width: size.width, height: size.height)
        .rotation3DEffect(
            .degrees(isFlipped ? 180 : 0),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.42
        )
        .shadow(
            color: isMergedWithAll ? .clear : Color.black.opacity(0.10),
            radius: isMergedWithAll ? 0 : 3,
            x: 0,
            y: isMergedWithAll ? 0 : 2
        )
    }

    @ViewBuilder
    private var frontFace: some View {
        if let sliceImage {
            Image(uiImage: sliceImage)
                .resizable()
                .frame(width: size.width, height: size.height)
                .overlay(
                    Rectangle()
                        .strokeBorder(
                            isMergedWithAll ? Color.clear : Color.white.opacity(0.55),
                            lineWidth: isMergedWithAll ? 0 : 1
                        )
                )
        } else {
            Rectangle()
                .fill(BatonelaTheme.cardPaper)
        }
    }

    private var backFace: some View {
        let fontSize: CGFloat = totalPieces >= 20 ? 11 : (totalPieces >= 12 ? 13 : 16)
        return ZStack {
            Rectangle()
                .fill(BatonelaTheme.cardPaper)
            Text(backTextChunk)
                .font(.system(size: fontSize, weight: .regular, design: .serif))
                .foregroundStyle(BatonelaTheme.forestInk)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.55)
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
        }
        .overlay(
            Rectangle()
                .strokeBorder(
                    isMergedWithAll ? Color.clear : BatonelaTheme.softBorder.opacity(0.8),
                    lineWidth: isMergedWithAll ? 0 : 1
                )
        )
    }
}
