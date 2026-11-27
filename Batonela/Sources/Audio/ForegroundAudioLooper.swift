import AVFoundation
import Foundation

/// Plays the garden/nature birdsong `.wav` file (`foreground.wav`) in an infinite loop,
/// applying smooth fade-in at entry and fade-out at exit of every cycle via dual crossfaded players.
@MainActor
final class ForegroundAudioLooper: ObservableObject {
    @Published var isForegroundEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(isForegroundEnabled, forKey: storageKey)
            if isForegroundEnabled {
                startLooping()
            } else {
                stopLooping()
            }
        }
    }

    private let storageKey = "batonela.foregroundSoundsEnabled"
    private let targetVolume: Float = 0.34
    private var playerA: AVAudioPlayer?
    private var playerB: AVAudioPlayer?
    private var activeIsA: Bool = true
    private var loopTask: Task<Void, Never>?
    private var audioURL: URL?

    init() {
        if UserDefaults.standard.object(forKey: storageKey) != nil {
            self.isForegroundEnabled = UserDefaults.standard.bool(forKey: storageKey)
        }
        self.audioURL = Self.locateForegroundWAV()
        if isForegroundEnabled {
            startLooping()
        }
    }

    private static func locateForegroundWAV() -> URL? {
        if let explicit = Bundle.main.url(forResource: "foreground", withExtension: "wav") {
            return explicit
        }
        if let anyWav = Bundle.main.urls(forResourcesWithExtension: "wav", subdirectory: nil)?.first {
            return anyWav
        }
        return nil
    }

    func startLooping() {
        guard isForegroundEnabled else { return }
        if audioURL == nil {
            audioURL = Self.locateForegroundWAV()
        }
        guard let url = audioURL else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            if playerA == nil {
                playerA = try AVAudioPlayer(contentsOf: url)
                playerA?.prepareToPlay()
            }
            if playerB == nil {
                playerB = try AVAudioPlayer(contentsOf: url)
                playerB?.prepareToPlay()
            }
        } catch {
            return
        }

        guard let first = playerA, first.duration > 0.5 else { return }
        loopTask?.cancel()

        activeIsA = true
        let duration = first.duration
        let fadeDuration = min(2.4, max(0.5, duration * 0.22))

        first.currentTime = 0
        first.volume = 0
        first.play()
        first.setVolume(targetVolume, fadeDuration: fadeDuration)

        scheduleCrossfadeCycle(duration: duration, fadeDuration: fadeDuration)
    }

    private func scheduleCrossfadeCycle(duration: TimeInterval, fadeDuration: TimeInterval) {
        let waitBeforeCrossfade = max(0.25, duration - fadeDuration)

        loopTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(waitBeforeCrossfade * 1_000_000_000))
                guard let self, !Task.isCancelled, self.isForegroundEnabled else { return }

                let outgoing = self.activeIsA ? self.playerA : self.playerB
                let incoming = self.activeIsA ? self.playerB : self.playerA
                self.activeIsA.toggle()

                // Fade out outgoing track at its tail
                outgoing?.setVolume(0, fadeDuration: fadeDuration)

                // Start incoming track from 0 with smooth fade-in
                if let incoming {
                    incoming.currentTime = 0
                    incoming.volume = 0
                    incoming.play()
                    incoming.setVolume(self.targetVolume, fadeDuration: fadeDuration)
                }
            }
        }
    }

    func stopLooping() {
        loopTask?.cancel()
        loopTask = nil

        let fadeOut: TimeInterval = 0.35
        playerA?.setVolume(0, fadeDuration: fadeOut)
        playerB?.setVolume(0, fadeDuration: fadeOut)

        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 380_000_000)
            guard let self, !self.isForegroundEnabled else { return }
            self.playerA?.stop()
            self.playerB?.stop()
        }
    }
}
