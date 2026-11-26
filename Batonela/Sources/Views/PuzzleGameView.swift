import SwiftUI

/// Gameplay screen ("Sergi Salonu" — `design.md` §8):
/// - Flat `ivory` (`#FFFEFA`) background
/// - Top strip: left back arrow, center level name (`20pt` Serif Italic), right progress (`"4 / 9"`)
/// - Canvas: pieces at least `16pt` from edges, `hairline` edges vanish when merged
/// - Card flip: bottom-right small secondary button (`1pt` `ink` border, `2pt` corners)
/// - Completion: quiet museum plaque below canvas (level name + "Tamamlandı.") + single primary button
struct PuzzleGameView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var audioEngine: StringChordEngine
    @EnvironmentObject private var gameCenter: GameCenterService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let level: FlowerLevel
    let onSelectNextLevel: (FlowerLevel) -> Void
    let onDismiss: () -> Void

    @StateObject private var viewModel: PuzzleViewModel
    @State private var sliceImages: [UIImage] = []
    @State private var textChunks: [String] = []
    @State private var didReportCompletion = false

    init(
        level: FlowerLevel,
        audioEngine: StringChordEngine,
        onSelectNextLevel: @escaping (FlowerLevel) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.level = level
        self.onSelectNextLevel = onSelectNextLevel
        self.onDismiss = onDismiss
        _viewModel = StateObject(wrappedValue: PuzzleViewModel(level: level, audioEngine: audioEngine))
    }

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height

            VStack(spacing: 0) {
                topStrip

                BatonelaHairline(thickness: 0.5)

                if isLandscape {
                    HStack(spacing: 0) {
                        puzzleCanvas
                        if viewModel.isCompleted || level.allowsFlip {
                            landscapeRightRail
                                .frame(width: geo.size.width > 900 ? 240 : 196)
                        }
                    }
                } else {
                    ZStack(alignment: .bottomTrailing) {
                        puzzleCanvas

                        if level.allowsFlip && !viewModel.isCompleted {
                            flipSecondaryButton
                                .padding(.trailing, 24)
                                .padding(.bottom, 20)
                        }
                    }

                    if viewModel.isCompleted {
                        completionPlaque
                            .transition(.opacity)
                    }
                }
            }
            .background(BatonelaTheme.ivory.ignoresSafeArea())
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            sliceImages = ArtworkLoader.sliceImages(
                named: level.artworkName,
                rows: level.rows,
                cols: level.cols
            )
            textChunks = level.textChunks(for: progressStore.language)
        }
        .onChange(of: progressStore.language) { _, newLang in
            textChunks = level.textChunks(for: newLang)
        }
        .onChange(of: viewModel.isCompleted) { _, completed in
            guard completed, !didReportCompletion else { return }
            didReportCompletion = true
            progressStore.markCompleted(level: level, moves: viewModel.movesCount)

            let springCompleted = FlowerCatalog.groups.first(where: { $0.id == "spring" })
                .map { progressStore.isGroupCompleted($0) } ?? false
            let allCompleted = progressStore.completedLevelIDs.count >= FlowerCatalog.allLevels.count

            gameCenter.reportLevelCompletion(
                level: level,
                usedBackSide: viewModel.usedBackSide,
                hadMistake: viewModel.hadMistake,
                completedCount: progressStore.completedLevelIDs.count,
                springCompleted: springCompleted,
                allCompleted: allCompleted
            )
        }
    }

    // MARK: - Top Strip (`design.md` §8)

    private var topStrip: some View {
        HStack {
            Button(action: onDismiss) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(BatonelaTheme.ink)
                    .frame(width: 44, height: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(progressStore.localized("back_to_collections"))

            Spacer()

            Text(level.title(for: progressStore.language))
                .font(BatonelaTypography.gameplayTitle)
                .foregroundStyle(BatonelaTheme.ink)
                .lineLimit(1)

            Spacer()

            Text("\(viewModel.settledPiecesCount) / \(level.totalPieces)")
                .font(BatonelaTypography.label)
                .tracking(0.8)
                .foregroundStyle(BatonelaTheme.inkSoft)
                .monospacedDigit()
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
        }
        .padding(.horizontal, 24)
        .frame(height: 52)
        .background(BatonelaTheme.ivory)
    }

    // MARK: - Canvas

    private var puzzleCanvas: some View {
        GeometryReader { canvasGeo in
            ZStack {
                // Subtle museum mounting frame
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(
                        BatonelaTheme.hairline.opacity(viewModel.isCompleted ? 0.85 : 0.55),
                        lineWidth: 0.5
                    )
                    .frame(width: viewModel.boardSize.width, height: viewModel.boardSize.height)
                    .position(x: canvasGeo.size.width / 2, y: canvasGeo.size.height / 2)

                ForEach(viewModel.pieces) { piece in
                    let slice = piece.id < sliceImages.count ? sliceImages[piece.id] : nil
                    let chunk = piece.id < textChunks.count ? textChunks[piece.id] : ""

                    PuzzlePieceView(
                        sliceImage: slice,
                        backTextChunk: chunk,
                        size: viewModel.pieceSize,
                        isFlipped: viewModel.isFlipped,
                        mergedEdges: viewModel.mergedEdges(for: piece),
                        totalPieces: level.totalPieces
                    )
                    .position(piece.position)
                    .zIndex(piece.zIndex)
                    .gesture(
                        DragGesture(minimumDistance: 2)
                            .onChanged { value in
                                viewModel.updateDrag(pieceID: piece.id, translation: value.translation)
                            }
                            .onEnded { _ in
                                viewModel.endDrag(pieceID: piece.id, reduceMotion: reduceMotion)
                            }
                    )
                }
            }
            .onAppear {
                viewModel.configureCanvas(size: canvasGeo.size)
            }
            .onChange(of: canvasGeo.size) { _, newSize in
                viewModel.configureCanvas(size: newSize)
            }
        }
    }

    // MARK: - Card Flip Secondary Button

    private var flipSecondaryButton: some View {
        Button {
            viewModel.toggleFlip(reduceMotion: reduceMotion)
        } label: {
            Text(progressStore.localized(viewModel.isFlipped ? "show_painting" : "flip_card"))
        }
        .buttonStyle(BatonelaSecondaryButtonStyle(height: 44))
    }

    // MARK: - Portrait Completion Plaque (`design.md` §8)

    private var completionPlaque: some View {
        VStack(spacing: 16) {
            BatonelaHairline(thickness: 0.5)

            VStack(spacing: 6) {
                Rectangle()
                    .fill(BatonelaTheme.sage)
                    .frame(width: 28, height: 1.5)

                Text(level.title(for: progressStore.language))
                    .font(BatonelaTypography.levelTitle)
                    .foregroundStyle(BatonelaTheme.ink)

                Text(progressStore.localized("completed_period"))
                    .font(BatonelaTypography.body)
                    .foregroundStyle(BatonelaTheme.inkSoft)
            }

            if let next = FlowerCatalog.nextLevel(after: level) {
                Button {
                    onSelectNextLevel(next)
                } label: {
                    Text(progressStore.localized("next_level"))
                }
                .buttonStyle(BatonelaPrimaryButtonStyle(fullWidth: false))
            } else {
                Button(action: onDismiss) {
                    Text(progressStore.localized("back_to_collections"))
                }
                .buttonStyle(BatonelaPrimaryButtonStyle(fullWidth: false))
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity)
        .background(BatonelaTheme.ivory)
        .animation(.easeInOut(duration: 0.35), value: viewModel.isCompleted)
    }

    // MARK: - Landscape Side Rail

    private var landscapeRightRail: some View {
        VStack(alignment: .leading, spacing: 20) {
            if level.allowsFlip {
                Button {
                    viewModel.toggleFlip(reduceMotion: reduceMotion)
                } label: {
                    Text(progressStore.localized(viewModel.isFlipped ? "show_painting" : "flip_card"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(BatonelaSecondaryButtonStyle(height: 44))
            }

            Spacer()

            if viewModel.isCompleted {
                VStack(alignment: .leading, spacing: 10) {
                    Rectangle()
                        .fill(BatonelaTheme.sage)
                        .frame(width: 28, height: 1.5)

                    Text(level.title(for: progressStore.language))
                        .font(BatonelaTypography.levelTitle)
                        .foregroundStyle(BatonelaTheme.ink)

                    Text(progressStore.localized("completed_period"))
                        .font(BatonelaTypography.body)
                        .foregroundStyle(BatonelaTheme.inkSoft)

                    if let next = FlowerCatalog.nextLevel(after: level) {
                        Button {
                            onSelectNextLevel(next)
                        } label: {
                            Text(progressStore.localized("next_level"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(BatonelaPrimaryButtonStyle(fullWidth: true))
                        .padding(.top, 6)
                    }
                }
            }
        }
        .padding(24)
        .frame(maxHeight: .infinity)
        .background(BatonelaTheme.paper)
        .overlay(alignment: .leading) {
            Rectangle().fill(BatonelaTheme.hairline).frame(width: 0.5)
        }
    }
}
