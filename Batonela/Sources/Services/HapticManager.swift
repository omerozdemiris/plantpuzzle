import Foundation
import UIKit

/// Controls tactile feedback during puzzle piece drag-and-drop interactions.
@MainActor
final class HapticManager: ObservableObject {
    @Published var isHapticsEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(isHapticsEnabled, forKey: storageKey)
        }
    }

    private let storageKey = "batonela.hapticsEnabled"
    private let pickupGenerator = UIImpactFeedbackGenerator(style: .soft)
    private let dropLightGenerator = UIImpactFeedbackGenerator(style: .light)
    private let mergeGenerator = UIImpactFeedbackGenerator(style: .medium)

    init() {
        if UserDefaults.standard.object(forKey: storageKey) != nil {
            self.isHapticsEnabled = UserDefaults.standard.bool(forKey: storageKey)
        }
    }

    func prepare() {
        guard isHapticsEnabled else { return }
        pickupGenerator.prepare()
        dropLightGenerator.prepare()
    }

    func piecePickedUp() {
        guard isHapticsEnabled else { return }
        pickupGenerator.impactOccurred(intensity: 0.65)
    }

    func pieceDropped(didMerge: Bool) {
        guard isHapticsEnabled else { return }
        if didMerge {
            mergeGenerator.impactOccurred(intensity: 0.85)
        } else {
            dropLightGenerator.impactOccurred(intensity: 0.50)
        }
    }
}
