import SwiftUI

struct PuzzleGameView: View {
    @EnvironmentObject private var progressStore: ProgressStore
    @EnvironmentObject private var audioEngine: StringChordEngine
    @EnvironmentObject private var gameCenter: GameCenterService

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
            ZStack {
                BatonelaTheme.paperBackground.ignoresSafeArea()

                if isLandscape {
                    HStack(spacing: 0) {
                        landscapeSidebar
                            .frame(width: geo.size.width > 800 ? 250 : 195)
                        puzzleCanvas
                    }
                } else {
                    VStack(spacing: 0) {
                        portraitHeader
                        puzzleCanvas
                        if viewModel.isCompleted {
                            completionFooter
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                }
            }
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

    private var portraitHeader: some View {
        HStack(spacing: 12) {
            Button(action: onDismiss) {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .foregroundStyle(BatonelaTheme.forestInk)
                    .frame(width: 38, height: 38)
                    .background(BatonelaTheme.cardPaper, in: Circle())
                    .overlay(Circle().stroke(BatonelaTheme.softBorder, lineWidth: 1))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(level.title(for: progressStore.language))
                    .font(.system(.headline, design: .serif))
                    .foregroundStyle(BatonelaTheme.forestInk)
                    .lineLimit(1)
                Text(level.latinName)
                    .font(.caption.italic())
                    .foregroundStyle(BatonelaTheme.mutedSage)
                    .lineLimit(1)
            }

            Spacer()

            flipButton
            soundButton
            resetButton
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var landscapeSidebar: some View {
        VStack(alignment: .leading, spacing: 16) {
            Button(action: onDismiss) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                    Text(progressStore.localized("back_to_collections"))
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(BatonelaTheme.forestInk)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(level.title(for: progressStore.language))
                    .font(.system(.title3, design: .serif).bold())
                    .foregroundStyle(BatonelaTheme.forestInk)
                Text(level.latinName)
                    .font(.caption.italic())
                    .foregroundStyle(BatonelaTheme.mutedSage)
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                flipButtonLabeled
                soundButtonLabeled
                resetButtonLabeled
            }

            Spacer()

            if viewModel.isCompleted {
                VStack(alignment: .leading, spacing: 10) {
                    Text(progressStore.localized("completed_badge"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(BatonelaTheme.mutedSage)

                    if let next = FlowerCatalog.nextLevel(after: level) {
                        Button {
                            onSelectNextLevel(next)
                        } label: {
                            Label(progressStore.localized("next_level"), systemImage: "arrow.right")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(BatonelaTheme.mutedSage)
                    }
                }
            }
        }
        .padding(18)
        .frame(maxHeight: .infinity)
        .background(BatonelaTheme.cardPaper.opacity(0.85))
        .overlay(alignment: .trailing) {
            Rectangle().fill(BatonelaTheme.softBorder).frame(width: 1)
        }
    }

    private var puzzleCanvas: some View {
        GeometryReader { canvasGeo in
            ZStack {
                // Subtle framed guide on the paper
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(
                        BatonelaTheme.softBorder.opacity(viewModel.isCompleted ? 0 : 0.55),
                        style: StrokeStyle(lineWidth: 1, dash: [6, 6])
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
                        isMergedWithAll: viewModel.isCompleted,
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
                                viewModel.endDrag(pieceID: piece.id)
                            }
                    )
                }

                if viewModel.showShimmer {
                    ShimmerOverlayView(size: viewModel.boardSize)
                        .position(x: canvasGeo.size.width / 2, y: canvasGeo.size.height / 2)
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

    private var completionFooter: some View {
        HStack(spacing: 12) {
            Button {
                didReportCompletion = false
                viewModel.resetPuzzle()
            } label: {
                Label(progressStore.localized("play_again"), systemImage: "arrow.counterclockwise")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
            .tint(BatonelaTheme.forestInk)

            if let next = FlowerCatalog.nextLevel(after: level) {
                Button {
                    onSelectNextLevel(next)
                } label: {
                    Label(progressStore.localized("next_level"), systemImage: "arrow.right")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(BatonelaTheme.mutedSage)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }

    // MARK: - Controls

    @ViewBuilder
    private var flipButton: some View {
        if level.allowsFlip {
            Button {
                viewModel.toggleFlip()
            } label: {
                Image(systemName: viewModel.isFlipped ? "photo" : "text.aligncenter")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(BatonelaTheme.forestInk)
                    .frame(width: 38, height: 38)
                    .background(BatonelaTheme.cardPaper, in: Circle())
                    .overlay(Circle().stroke(BatonelaTheme.softBorder, lineWidth: 1))
            }
            .accessibilityLabel(progressStore.localized("flip_card"))
        } else {
            Image(systemName: "lock")
                .font(.caption)
                .foregroundStyle(BatonelaTheme.mutedSage.opacity(0.6))
                .frame(width: 32, height: 32)
        }
    }

    private var soundButton: some View {
        Button {
            audioEngine.isSoundEnabled.toggle()
        } label: {
            Image(systemName: audioEngine.isSoundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                .font(.subheadline)
                .foregroundStyle(BatonelaTheme.forestInk)
                .frame(width: 38, height: 38)
                .background(BatonelaTheme.cardPaper, in: Circle())
                .overlay(Circle().stroke(BatonelaTheme.softBorder, lineWidth: 1))
        }
    }

    private var resetButton: some View {
        Button {
            didReportCompletion = false
            viewModel.resetPuzzle()
        } label: {
            Image(systemName: "arrow.counterclockwise")
                .font(.subheadline)
                .foregroundStyle(BatonelaTheme.forestInk)
                .frame(width: 38, height: 38)
                .background(BatonelaTheme.cardPaper, in: Circle())
                .overlay(Circle().stroke(BatonelaTheme.softBorder, lineWidth: 1))
        }
    }

    @ViewBuilder
    private var flipButtonLabeled: some View {
        if level.allowsFlip {
            Button {
                viewModel.toggleFlip()
            } label: {
                Label(
                    progressStore.localized("flip_card"),
                    systemImage: viewModel.isFlipped ? "photo" : "text.aligncenter"
                )
                .font(.subheadline)
                .foregroundStyle(BatonelaTheme.forestInk)
            }
        } else {
            Label(progressStore.localized("flip_locked_hint"), systemImage: "lock")
                .font(.caption)
                .foregroundStyle(BatonelaTheme.mutedSage.opacity(0.75))
        }
    }

    private var soundButtonLabeled: some View {
        Button {
            audioEngine.isSoundEnabled.toggle()
        } label: {
            Label(
                progressStore.localized(audioEngine.isSoundEnabled ? "sound_on" : "sound_off"),
                systemImage: audioEngine.isSoundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill"
            )
            .font(.subheadline)
            .foregroundStyle(BatonelaTheme.forestInk)
        }
    }

    private var resetButtonLabeled: some View {
        Button {
            didReportCompletion = false
            viewModel.resetPuzzle()
        } label: {
            Label(progressStore.localized("play_again"), systemImage: "arrow.counterclockwise")
                .font(.subheadline)
                .foregroundStyle(BatonelaTheme.forestInk)
        }
    }
}
