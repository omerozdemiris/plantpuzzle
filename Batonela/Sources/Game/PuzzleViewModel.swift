import CoreGraphics
import Foundation
import SwiftUI

struct PuzzlePiece: Identifiable {
    let id: Int
    let targetRow: Int
    let targetCol: Int
    var groupID: UUID
    var position: CGPoint // Center point in canvas coordinates
    var zIndex: Double
}

@MainActor
final class PuzzleViewModel: ObservableObject {
    let level: FlowerLevel
    private let audioEngine: StringChordEngine

    @Published var pieces: [PuzzlePiece] = []
    @Published var isFlipped: Bool = false
    @Published var isCompleted: Bool = false
    @Published var showShimmer: Bool = false
    @Published var movesCount: Int = 0
    @Published var hadMistake: Bool = false
    @Published var usedBackSide: Bool = false

    @Published private(set) var canvasSize: CGSize = .zero
    @Published private(set) var boardSize: CGSize = .zero
    @Published private(set) var pieceSize: CGSize = .zero

    private var dragStartPositions: [Int: CGPoint] = [:]
    private var topZIndex: Double = 10
    private var hasInitializedLayout = false

    init(level: FlowerLevel, audioEngine: StringChordEngine) {
        self.level = level
        self.audioEngine = audioEngine
    }

    var mergedGroupCount: Int {
        Set(pieces.map(\.groupID)).count
    }

    var progressRatio: Double {
        let total = level.totalPieces
        guard total > 1 else { return 1.0 }
        let merged = total - mergedGroupCount
        return Double(merged) / Double(total - 1)
    }

    func configureCanvas(size: CGSize) {
        guard size.width > 50, size.height > 50 else { return }
        let sizeChanged = abs(canvasSize.width - size.width) > 2 || abs(canvasSize.height - size.height) > 2
        guard !hasInitializedLayout || sizeChanged else { return }

        let oldCanvas = canvasSize
        canvasSize = size

        // Fit 4:5 card comfortably inside canvas with room for dragging
        let maxW = size.width * 0.78
        let maxH = size.height * 0.80
        let targetAspect: CGFloat = 4.0 / 5.0

        let boardW: CGFloat
        let boardH: CGFloat
        if maxW / maxH > targetAspect {
            boardH = maxH
            boardW = boardH * targetAspect
        } else {
            boardW = maxW
            boardH = boardW / targetAspect
        }

        boardSize = CGSize(width: boardW, height: boardH)
        pieceSize = CGSize(
            width: boardW / CGFloat(level.cols),
            height: boardH / CGFloat(level.rows)
        )

        if !hasInitializedLayout {
            hasInitializedLayout = true
            setupShuffledPieces()
        } else if oldCanvas.width > 0, oldCanvas.height > 0 {
            // Re-center / scale existing piece positions on orientation change
            let scaleX = size.width / oldCanvas.width
            let scaleY = size.height / oldCanvas.height
            let scale = min(scaleX, scaleY)
            let oldCenter = CGPoint(x: oldCanvas.width / 2, y: oldCanvas.height / 2)
            let newCenter = CGPoint(x: size.width / 2, y: size.height / 2)

            for i in pieces.indices {
                let dx = (pieces[i].position.x - oldCenter.x) * scale
                let dy = (pieces[i].position.y - oldCenter.y) * scale
                pieces[i].position = CGPoint(x: newCenter.x + dx, y: newCenter.y + dy)
            }
        }
    }

    func resetPuzzle() {
        isCompleted = false
        showShimmer = false
        isFlipped = false
        movesCount = 0
        hadMistake = false
        usedBackSide = false
        topZIndex = 10
        dragStartPositions.removeAll()
        setupShuffledPieces()
    }

    func toggleFlip() {
        guard level.allowsFlip else { return }
        withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
            isFlipped.toggle()
        }
        if isFlipped {
            usedBackSide = true
        }
    }

    private func setupShuffledPieces() {
        let total = level.totalPieces
        var indices = Array(0..<total)

        // Ensure shuffled order is never already solved
        repeat {
            indices.shuffle()
        } while indices == Array(0..<total) && total > 1

        let centerX = canvasSize.width / 2
        let centerY = canvasSize.height / 2
        let gap: CGFloat = min(10, max(4, 24 / CGFloat(max(level.rows, level.cols))))

        let gridW = boardSize.width + gap * CGFloat(max(0, level.cols - 1))
        let gridH = boardSize.height + gap * CGFloat(max(0, level.rows - 1))
        let originX = centerX - gridW / 2 + pieceSize.width / 2
        let originY = centerY - gridH / 2 + pieceSize.height / 2

        var newPieces: [PuzzlePiece] = []
        for slotIdx in 0..<total {
            let pieceID = indices[slotIdx]
            let targetRow = pieceID / level.cols
            let targetCol = pieceID % level.cols

            let slotRow = slotIdx / level.cols
            let slotCol = slotIdx % level.cols

            let x = originX + CGFloat(slotCol) * (pieceSize.width + gap)
            let y = originY + CGFloat(slotRow) * (pieceSize.height + gap)

            newPieces.append(
                PuzzlePiece(
                    id: pieceID,
                    targetRow: targetRow,
                    targetCol: targetCol,
                    groupID: UUID(),
                    position: CGPoint(x: x, y: y),
                    zIndex: Double(slotIdx)
                )
            )
        }
        pieces = newPieces
    }

    func beginDrag(pieceID: Int) {
        guard !isCompleted else { return }
        guard let dragged = pieces.first(where: { $0.id == pieceID }) else { return }

        if dragStartPositions.isEmpty {
            topZIndex += 1
            for i in pieces.indices where pieces[i].groupID == dragged.groupID {
                dragStartPositions[pieces[i].id] = pieces[i].position
                pieces[i].zIndex = topZIndex
            }
        }
    }

    func updateDrag(pieceID: Int, translation: CGSize) {
        guard !isCompleted else { return }
        if dragStartPositions.isEmpty {
            beginDrag(pieceID: pieceID)
        }
        guard let dragged = pieces.first(where: { $0.id == pieceID }) else { return }

        for i in pieces.indices where pieces[i].groupID == dragged.groupID {
            if let start = dragStartPositions[pieces[i].id] {
                let rawX = start.x + translation.width
                let rawY = start.y + translation.height
                let clampedX = min(max(rawX, pieceSize.width * 0.4), canvasSize.width - pieceSize.width * 0.4)
                let clampedY = min(max(rawY, pieceSize.height * 0.4), canvasSize.height - pieceSize.height * 0.4)
                pieces[i].position = CGPoint(x: clampedX, y: clampedY)
            }
        }
    }

    func endDrag(pieceID: Int) {
        defer { dragStartPositions.removeAll() }
        guard !isCompleted else { return }
        guard let dragged = pieces.first(where: { $0.id == pieceID }) else { return }

        let draggedGroupID = dragged.groupID
        let snapTolerance = min(pieceSize.width, pieceSize.height) * 0.42

        var didMergeAny = false
        var currentGroupID = draggedGroupID

        // Iteratively check if the dragged group snaps to any orthogonal neighbor group
        var mergedInPass = true
        while mergedInPass {
            mergedInPass = false
            let groupPieces = pieces.filter { $0.groupID == currentGroupID }
            let otherPieces = pieces.filter { $0.groupID != currentGroupID }

            outer: for a in groupPieces {
                for b in otherPieces {
                    let dr = a.targetRow - b.targetRow
                    let dc = a.targetCol - b.targetCol
                    guard abs(dr) + abs(dc) == 1 else { continue }

                    let expectedX = b.position.x + CGFloat(dc) * pieceSize.width
                    let expectedY = b.position.y + CGFloat(dr) * pieceSize.height
                    let dist = hypot(a.position.x - expectedX, a.position.y - expectedY)

                    if dist <= snapTolerance {
                        let offsetX = expectedX - a.position.x
                        let offsetY = expectedY - a.position.y
                        let targetGroupID = b.groupID

                        withAnimation(.spring(response: 0.24, dampingFraction: 0.85)) {
                            for i in pieces.indices where pieces[i].groupID == currentGroupID {
                                pieces[i].position.x += offsetX
                                pieces[i].position.y += offsetY
                                pieces[i].groupID = targetGroupID
                            }
                        }
                        currentGroupID = targetGroupID
                        didMergeAny = true
                        mergedInPass = true
                        break outer
                    }
                }
            }
        }

        movesCount += 1

        if didMergeAny {
            if mergedGroupCount == 1 {
                completePuzzle()
            } else {
                audioEngine.playPositiveArpeggio(progressRatio: progressRatio)
            }
        } else if isNearIncompatiblePiece(draggedGroupID: currentGroupID) {
            hadMistake = true
            audioEngine.playNegativeArpeggio()
        }
    }

    private func isNearIncompatiblePiece(draggedGroupID: UUID) -> Bool {
        let groupPieces = pieces.filter { $0.groupID == draggedGroupID }
        let otherPieces = pieces.filter { $0.groupID != draggedGroupID }
        let nearThreshold = min(pieceSize.width, pieceSize.height) * 0.65

        for a in groupPieces {
            for b in otherPieces {
                let dist = hypot(a.position.x - b.position.x, a.position.y - b.position.y)
                if dist < nearThreshold {
                    return true
                }
            }
        }
        return false
    }

    private func completePuzzle() {
        isCompleted = true
        let centerX = canvasSize.width / 2
        let centerY = canvasSize.height / 2
        let originX = centerX - boardSize.width / 2 + pieceSize.width / 2
        let originY = centerY - boardSize.height / 2 + pieceSize.height / 2

        withAnimation(.spring(response: 0.55, dampingFraction: 0.84)) {
            for i in pieces.indices {
                let p = pieces[i]
                pieces[i].position = CGPoint(
                    x: originX + CGFloat(p.targetCol) * pieceSize.width,
                    y: originY + CGFloat(p.targetRow) * pieceSize.height
                )
            }
        }

        audioEngine.playCompletionCadence()

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 250_000_000)
            withAnimation(.easeInOut(duration: 0.6)) {
                showShimmer = true
            }
        }
    }
}
