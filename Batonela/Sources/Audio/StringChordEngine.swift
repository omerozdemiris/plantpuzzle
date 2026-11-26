import AVFoundation
import Foundation

/// Real-time string ensemble chord engine powered by `AVAudioEngine` + `AVAudioUnitSampler`.
/// Plays broken chords (arpeggios) to communicate move correctness without visual toasts or haptics.
@MainActor
final class StringChordEngine: ObservableObject {
    @Published var isSoundEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(isSoundEnabled, forKey: "batonela.soundEnabled")
            if !isSoundEnabled {
                stopAllNotes()
            }
        }
    }

    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private let reverb = AVAudioUnitReverb()
    private var isConfigured = false
    private var activeTasks: [Task<Void, Never>] = []
    private var positiveStepIndex = 0

    // Harmonic root palette (warm F major / Lydian / C major centers)
    private let positiveRoots: [UInt8] = [60, 62, 64, 65, 67, 69, 71, 72] // C4..C5
    private let negativeRoots: [UInt8] = [50, 52, 53, 55] // D3, E3, F3, G3

    init() {
        if UserDefaults.standard.object(forKey: "batonela.soundEnabled") != nil {
            self.isSoundEnabled = UserDefaults.standard.bool(forKey: "batonela.soundEnabled")
        }
        configureEngine()
    }

    private func configureEngine() {
        guard !isConfigured else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Non-fatal in simulator or restricted environments
        }

        reverb.loadFactoryPreset(.mediumHall)
        reverb.wetDryMix = 28

        engine.attach(sampler)
        engine.attach(reverb)

        engine.connect(sampler, to: reverb, format: nil)
        engine.connect(reverb, to: engine.mainMixerNode, format: nil)

        if let sf2URL = Bundle.main.url(forResource: "BatonelaStrings", withExtension: "sf2") {
            do {
                try sampler.loadSoundBankInstrument(
                    at: sf2URL,
                    program: 0,
                    bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                    bankLSB: 0
                )
            } catch {
                print("Failed to load BatonelaStrings.sf2: \(error)")
            }
        }

        do {
            try engine.start()
            isConfigured = true
        } catch {
            print("Failed to start AVAudioEngine: \(error)")
        }
    }

    /// Plays a bright, uplifting broken chord (Major or Maj7) when pieces snap together correctly.
    func playPositiveArpeggio(progressRatio: Double) {
        guard isSoundEnabled else { return }
        ensureRunning()

        let clamped = max(0.0, min(1.0, progressRatio))
        let rootIdx = min(positiveRoots.count - 1, Int(clamped * Double(positiveRoots.count - 1)))
        let root = positiveRoots[rootIdx]

        // Alternate Major and Maj7 for rich, hype-building harmonic lift
        let useMaj7 = (positiveStepIndex % 2 == 1) || clamped > 0.5
        positiveStepIndex += 1

        let intervals: [UInt8] = useMaj7 ? [0, 4, 7, 11, 12] : [0, 4, 7, 12]
        let notes = intervals.map { root + $0 }
        scheduleArpeggio(notes: notes, staggerMs: 65, holdMs: 850, velocity: 78)
    }

    /// Plays a dark, tense broken chord (Minor or Maj7b5) when an incompatible placement is attempted.
    func playNegativeArpeggio() {
        guard isSoundEnabled else { return }
        ensureRunning()

        let root = negativeRoots.randomElement() ?? 53
        let useMaj7b5 = Bool.random()
        // Minor: [0, 3, 7, 12], Maj7b5: [0, 4, 6, 11] (half-diminished/Lydian dark tension)
        let intervals: [UInt8] = useMaj7b5 ? [0, 4, 6, 11] : [0, 3, 7, 10]
        let notes = intervals.map { root + $0 }
        scheduleArpeggio(notes: notes, staggerMs: 85, holdMs: 750, velocity: 64)
    }

    /// Plays a 4-second lush string cadence when the entire flower puzzle is completed.
    func playCompletionCadence() {
        guard isSoundEnabled else { return }
        ensureRunning()
        cancelScheduledTasks()

        // 3.8–4.2 second progression: Fmaj7 -> G6 -> Cmaj9
        let chords: [(notes: [UInt8], delayMs: UInt64, holdMs: UInt64, staggerMs: UInt64)] = [
            ([53, 60, 64, 69, 72], 0, 1250, 70),        // Fmaj7
            ([55, 62, 64, 67, 71], 1150, 1250, 70),     // G6
            ([48, 55, 60, 64, 67, 71, 74], 2300, 1850, 75) // Cmaj9 resolution
        ]

        for chord in chords {
            let task = Task { @MainActor in
                if chord.delayMs > 0 {
                    try? await Task.sleep(nanoseconds: chord.delayMs * 1_000_000)
                }
                guard !Task.isCancelled, self.isSoundEnabled else { return }
                self.scheduleArpeggio(
                    notes: chord.notes,
                    staggerMs: chord.staggerMs,
                    holdMs: chord.holdMs,
                    velocity: 84,
                    clearExisting: false
                )
            }
            activeTasks.append(task)
        }
    }

    private func scheduleArpeggio(
        notes: [UInt8],
        staggerMs: UInt64,
        holdMs: UInt64,
        velocity: UInt8,
        clearExisting: Bool = true
    ) {
        if clearExisting {
            cancelScheduledTasks()
        }

        for (idx, note) in notes.enumerated() {
            let startDelay = UInt64(idx) * staggerMs
            let task = Task { @MainActor in
                if startDelay > 0 {
                    try? await Task.sleep(nanoseconds: startDelay * 1_000_000)
                }
                guard !Task.isCancelled, self.isSoundEnabled else { return }
                self.sampler.startNote(note, withVelocity: velocity, onChannel: 0)

                try? await Task.sleep(nanoseconds: holdMs * 1_000_000)
                self.sampler.stopNote(note, onChannel: 0)
            }
            activeTasks.append(task)
        }
    }

    private func ensureRunning() {
        if !isConfigured {
            configureEngine()
        } else if !engine.isRunning {
            try? engine.start()
        }
    }

    private func cancelScheduledTasks() {
        activeTasks.forEach { $0.cancel() }
        activeTasks.removeAll()
    }

    func stopAllNotes() {
        cancelScheduledTasks()
        for note: UInt8 in 36...96 {
            sampler.stopNote(note, onChannel: 0)
        }
    }
}
