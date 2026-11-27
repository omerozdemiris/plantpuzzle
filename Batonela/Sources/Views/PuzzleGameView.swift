import SwiftUI

/// Gameplay screen ("Sergi Salonu") adaptive across iPhone & iPad in Portrait & Landscape.
/// Shows the unified, framed completed watercolor artwork when finished.
struct PuzzleGameView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var gameCenter: GameCenterService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let level: FlowerLevel
    let onSelectNextLevel: (FlowerLevel) -> Void
    let onDismiss: () -> Void

    @StateObject private var viewModel: PuzzleViewModel
    @State private var sliceImages: [UIImage] = []
    @State private var fullArtwork: UIImage?
    @State private var textChunks: [String] = []
    @State private var didReportCompletion = false

    init(
        level: FlowerLevel,
        difficulty: DifficultyMode,
        audioEngine: StringChordEngine,
        hapticManager: HapticManager,
        onSelectNextLevel: @escaping (FlowerLevel) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.level = level
        self.onSelectNextLevel = onSelectNextLevel
        self.onDismiss = onDismiss
        _viewModel = StateObject(
            wrappedValue: PuzzleViewModel(
                level: level,
                difficulty: difficulty,
                audioEngine: audioEngine,
                hapticManager: hapticManager
            )
        )
    }

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height

            ZStack {
                PaperBackgroundView(baseColor: BatonelaTheme.ivory, showArchivalFrame: true)

                VStack(spacing: 0) {
                    topStrip

                    BatonelaHairline(thickness: 0.75)

                    if isLandscape {
                        HStack(spacing: 0) {
                            puzzleCanvas
                            if viewModel.isCompleted || level.allowsFlip {
                                landscapeRightRail
                                    .frame(width: geo.size.width > 900 ? 250 : 205)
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
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            fullArtwork = ArtworkLoader.image(for: level)
            sliceImages = ArtworkLoader.sliceImages(
                for: level,
                rows: viewModel.activeRows,
                cols: viewModel.activeCols
            )
            textChunks = level.textChunks(
                for: progressStore.language,
                pieceCount: viewModel.activeTotalPieces
            )
        }
        .onChange(of: progressStore.language) { _, newLang in
            textChunks = level.textChunks(
                for: newLang,
                pieceCount: viewModel.activeTotalPieces
            )
        }
        .onChange(of: viewModel.isCompleted) { _, completed in
            guard completed, !didReportCompletion else { return }
            didReportCompletion = true
            progressStore.markCompleted(level: level, moves: viewModel.movesCount)

            let springCompleted = FlowerCatalog.groups.first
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

            Text("\(viewModel.settledPiecesCount) / \(viewModel.activeTotalPieces)")
                .font(BatonelaTypography.label)
                .tracking(0.8)
                .foregroundStyle(BatonelaTheme.inkSoft)
                .monospacedDigit()
                .frame(minWidth: 44, minHeight: 44, alignment: .trailing)
        }
        .padding(.horizontal, 24)
        .frame(height: 52)
    }

    private var puzzleCanvas: some View {
        GeometryReader { canvasGeo in
            ZStack {
                // Tuval playable boundary & subtle museum mounting guide
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(
                        BatonelaTheme.hairline.opacity(0.65),
                        lineWidth: 0.75
                    )
                    .padding(14)

                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .strokeBorder(
                        viewModel.isCompleted ? BatonelaTheme.sage : BatonelaTheme.hairline.opacity(0.55),
                        lineWidth: viewModel.isCompleted ? 1.5 : 0.5
                    )
                    .frame(width: viewModel.boardSize.width, height: viewModel.boardSize.height)
                    .position(x: canvasGeo.size.width / 2, y: canvasGeo.size.height / 2)

                if viewModel.isCompleted {
                    completedArtworkDisplay(in: canvasGeo.size)
                        .transition(.opacity)
                } else {
                    ForEach(viewModel.pieces) { piece in
                        let slice = piece.id < sliceImages.count ? sliceImages[piece.id] : nil
                        let chunk = piece.id < textChunks.count ? textChunks[piece.id] : ""

                        PuzzlePieceView(
                            sliceImage: slice,
                            backTextChunk: chunk,
                            size: viewModel.pieceSize,
                            isFlipped: viewModel.isFlipped,
                            mergedEdges: viewModel.mergedEdges(for: piece),
                            totalPieces: viewModel.activeTotalPieces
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
            }
            .onAppear {
                viewModel.configureCanvas(size: canvasGeo.size)
            }
            .onChange(of: canvasGeo.size) { _, newSize in
                viewModel.configureCanvas(size: newSize)
            }
        }
    }

    @ViewBuilder
    private func completedArtworkDisplay(in canvasSize: CGSize) -> some View {
        let boardW = max(120, viewModel.boardSize.width)
        let boardH = max(150, viewModel.boardSize.height)

        ZStack {
            if viewModel.isFlipped {
                ZStack {
                    RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                        .fill(BatonelaTheme.paper)
                    VStack(spacing: 14) {
                        Text(level.title(for: progressStore.language))
                            .font(BatonelaTypography.levelTitle)
                            .foregroundStyle(BatonelaTheme.ink)
                        Text(level.latinName)
                            .font(BatonelaTypography.label)
                            .italic()
                            .foregroundStyle(BatonelaTheme.inkSoft)
                        Rectangle()
                            .fill(BatonelaTheme.sage)
                            .frame(width: 28, height: 1.5)
                        Text(level.backText(for: progressStore.language))
                            .font(BatonelaTypography.botanicalCardText(size: 19))
                            .foregroundStyle(BatonelaTheme.ink)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                    .padding(20)
                }
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            } else if let fullArtwork {
                Image(uiImage: fullArtwork)
                    .resizable()
                    .scaledToFill()
                    .frame(width: boardW, height: boardH)
                    .clipShape(RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius))
            } else {
                // Fallback if artwork image wasn't found: render assembled slices
                RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                    .fill(BatonelaTheme.paperDeep)
                    .frame(width: boardW, height: boardH)
            }
        }
        .frame(width: boardW, height: boardH)
        .overlay(
            RoundedRectangle(cornerRadius: BatonelaTheme.cornerRadius)
                .strokeBorder(BatonelaTheme.sage, lineWidth: 1.5)
        )
        .rotation3DEffect(
            .degrees(viewModel.isFlipped ? 180 : 0),
            axis: (x: 0, y: 1, z: 0),
            perspective: 0.35
        )
        .position(x: canvasSize.width / 2, y: canvasSize.height / 2)
    }

    private var flipSecondaryButton: some View {
        Button {
            viewModel.toggleFlip(reduceMotion: reduceMotion)
        } label: {
            Text(progressStore.localized(viewModel.isFlipped ? "show_painting" : "flip_card"))
        }
        .buttonStyle(BatonelaSecondaryButtonStyle(height: 44))
    }

    private var completionPlaque: some View {
        VStack(spacing: 14) {
            BatonelaHairline(thickness: 0.75)

            VStack(spacing: 6) {
                Rectangle()
                    .fill(BatonelaTheme.sage)
                    .frame(width: 28, height: 1.5)

                Text(level.title(for: progressStore.language))
                    .font(BatonelaTypography.levelTitle)
                    .foregroundStyle(BatonelaTheme.ink)

                Text("\(level.latinName) · \(progressStore.localized("completed_period"))")
                    .font(BatonelaTypography.body)
                    .foregroundStyle(BatonelaTheme.inkSoft)
            }

            HStack(spacing: 12) {
                if level.allowsFlip {
                    flipSecondaryButton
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
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 22)
        .frame(maxWidth: .infinity)
        .background(BatonelaTheme.paper.opacity(0.92))
        .animation(.easeInOut(duration: 0.35), value: viewModel.isCompleted)
    }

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
        .background(BatonelaTheme.paper.opacity(0.85))
        .overlay(alignment: .leading) {
            Rectangle().fill(BatonelaTheme.hairline).frame(width: 0.75)
        }
    }
}
