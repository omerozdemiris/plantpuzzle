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
    @Published var movesCount: Int = 0
    @Published var hadMistake: Bool = false
    @Published var usedBackSide: Bool = false

    @Published private(set) var canvasSize: CGSize = .zero
    @Published private(set) var boardSize: CGSize = .zero
    @Published private(set) var pieceSize: CGSize = .zero

    private let edgeInset: CGFloat = 16 // design.md §8: at least 16pt from canvas edges
    private var dragStartPositions: [Int: CGPoint] = [:]
    private var topZIndex: Double = 10
    private var hasInitializedLayout = false

    init(level: FlowerLevel, audioEngine: StringChordEngine) {
        self.level = level
        self.audioEngine = audioEngine
    }

    var mergedGroupCount: Int {
        guard !pieces.isEmpty else { return level.totalPieces }
        return Set(pieces.map(\.groupID)).count
    }

    /// Progress shown in top-right as e.g. "4 / 9" (`1 / N` at start -> `N / N` when unified)
    var settledPiecesCount: Int {
        max(1, level.totalPieces - mergedGroupCount + 1)
    }

    var progressRatio: Double {
        let total = level.totalPieces
        guard total > 1 else { return 1.0 }
        let merged = total - mergedGroupCount
        return Double(merged) / Double(total - 1)
    }

    /// Returns which edges of `piece` are already merged with an orthogonal neighbor in the same group,
    /// so shared `hairline` borders disappear immediately upon merging (`design.md` §8).
    func mergedEdges(for piece: PuzzlePiece) -> Edge.Set {
        if isCompleted { return .all }
        var set: Edge.Set = []
        for other in pieces where other.groupID == piece.groupID && other.id != piece.id {
            let dr = other.targetRow - piece.targetRow
            let dc = other.targetCol - piece.targetCol
            if dr == -1 && dc == 0 { set.insert(.top) }
            if dr == 1 && dc == 0 { set.insert(.bottom) }
            if dr == 0 && dc == -1 { set.insert(.leading) }
            if dr == 0 && dc == 1 { set.insert(.trailing) }
        }
        return set
    }

    func configureCanvas(size: CGSize) {
        guard size.width > 60, size.height > 60 else { return }
        let sizeChanged = abs(canvasSize.width - size.width) > 2 || abs(canvasSize.height - size.height) > 2
        guard !hasInitializedLayout || sizeChanged else { return }

        let oldCanvas = canvasSize
        canvasSize = size

        let availableW = max(80, size.width - edgeInset * 2)
        let availableH = max(80, size.height - edgeInset * 2)
        let maxW = availableW * 0.82
        let maxH = availableH * 0.84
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
            let scaleX = size.width / oldCanvas.width
            let scaleY = size.height / oldCanvas.height
            let scale = min(scaleX, scaleY)
            let oldCenter = CGPoint(x: oldCanvas.width / 2, y: oldCanvas.height / 2)
            let newCenter = CGPoint(x: size.width / 2, y: size.height / 2)

            for i in pieces.indices {
                let dx = (pieces[i].position.x - oldCenter.x) * scale
                let dy = (pieces[i].position.y - oldCenter.y) * scale
                pieces[i].position = clampToCanvas(CGPoint(x: newCenter.x + dx, y: newCenter.y + dy))
            }
        }
    }

    func resetPuzzle() {
        isCompleted = false
        isFlipped = false
        movesCount = 0
        hadMistake = false
        usedBackSide = false
        topZIndex = 10
        dragStartPositions.removeAll()
        setupShuffledPieces()
    }

    func toggleFlip(reduceMotion: Bool) {
        guard level.allowsFlip else { return }
        if reduceMotion {
            isFlipped.toggle()
        } else {
            withAnimation(.easeInOut(duration: 0.45)) {
                isFlipped.toggle()
            }
        }
        if isFlipped {
            usedBackSide = true
        }
    }

    private func setupShuffledPieces() {
        let total = level.totalPieces
        var indices = Array(0..<total)

        repeat {
            indices.shuffle()
        } while indices == Array(0..<total) && total > 1

        let centerX = canvasSize.width / 2
        let centerY = canvasSize.height / 2
        let gap: CGFloat = min(8, max(3, 18 / CGFloat(max(level.rows, level.cols))))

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

            let rawPos = CGPoint(
                x: originX + CGFloat(slotCol) * (pieceSize.width + gap),
                y: originY + CGFloat(slotRow) * (pieceSize.height + gap)
            )

            newPieces.append(
                PuzzlePiece(
                    id: pieceID,
                    targetRow: targetRow,
                    targetCol: targetCol,
                    groupID: UUID(),
                    position: clampToCanvas(rawPos),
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

        // Compute clamped group delta so merged pieces stay strictly aligned AND >= 16pt from canvas edges
        var dx = translation.width
        var dy = translation.height
        let minXAllowed = edgeInset + pieceSize.width / 2
        let maxXAllowed = canvasSize.width - edgeInset - pieceSize.width / 2
        let minYAllowed = edgeInset + pieceSize.height / 2
        let maxYAllowed = canvasSize.height - edgeInset - pieceSize.height / 2

        for piece in pieces where piece.groupID == dragged.groupID {
            guard let start = dragStartPositions[piece.id] else { continue }
            if start.x + dx < minXAllowed { dx = minXAllowed - start.x }
            if start.x + dx > maxXAllowed { dx = maxXAllowed - start.x }
            if start.y + dy < minYAllowed { dy = minYAllowed - start.y }
            if start.y + dy > maxYAllowed { dy = maxYAllowed - start.y }
        }

        for i in pieces.indices where pieces[i].groupID == dragged.groupID {
            if let start = dragStartPositions[pieces[i].id] {
                pieces[i].position = CGPoint(x: start.x + dx, y: start.y + dy)
            }
        }
    }

    func endDrag(pieceID: Int, reduceMotion: Bool) {
        defer { dragStartPositions.removeAll() }
        guard !isCompleted else { return }
        guard let dragged = pieces.first(where: { $0.id == pieceID }) else { return }

        var currentGroupID = dragged.groupID
        let snapTolerance = min(pieceSize.width, pieceSize.height) * 0.42
        var didMergeAny = false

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

                        let applyMerge = {
                            for i in self.pieces.indices where self.pieces[i].groupID == currentGroupID {
                                self.pieces[i].position.x += offsetX
                                self.pieces[i].position.y += offsetY
                                self.pieces[i].groupID = targetGroupID
                            }
                        }

                        if reduceMotion {
                            applyMerge()
                        } else {
                            withAnimation(.easeInOut(duration: 0.22)) {
                                applyMerge()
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
                completePuzzle(reduceMotion: reduceMotion)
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

    private func completePuzzle(reduceMotion: Bool) {
        isCompleted = true
        let centerX = canvasSize.width / 2
        let centerY = canvasSize.height / 2
        let originX = centerX - boardSize.width / 2 + pieceSize.width / 2
        let originY = centerY - boardSize.height / 2 + pieceSize.height / 2

        let centerBoard = {
            for i in self.pieces.indices {
                let p = self.pieces[i]
                self.pieces[i].position = CGPoint(
                    x: originX + CGFloat(p.targetCol) * self.pieceSize.width,
                    y: originY + CGFloat(p.targetRow) * self.pieceSize.height
                )
            }
        }

        if reduceMotion {
            centerBoard()
        } else {
            withAnimation(.easeInOut(duration: 0.45)) {
                centerBoard()
            }
        }

        audioEngine.playCompletionCadence()
    }

    private func clampToCanvas(_ point: CGPoint) -> CGPoint {
        let minX = edgeInset + pieceSize.width / 2
        let maxX = max(minX, canvasSize.width - edgeInset - pieceSize.width / 2)
        let minY = edgeInset + pieceSize.height / 2
        let maxY = max(minY, canvasSize.height - edgeInset - pieceSize.height / 2)
        return CGPoint(
            x: min(max(point.x, minX), maxX),
            y: min(max(point.y, minY), maxY)
        )
    }
}
