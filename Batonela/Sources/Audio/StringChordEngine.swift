import AVFoundation
import Foundation

/// Real-time acoustic chamber string ensemble chord engine (`AVAudioEngine` + `AVAudioUnitSampler` + `AVAudioUnitEQ` + `AVAudioUnitReverb`).
/// Plays warm, natural broken chords (arpeggios) without bright synthetic harshness.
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
    private let warmthEQ = AVAudioUnitEQ(numberOfBands: 2)
    private let reverb = AVAudioUnitReverb()
    private var isConfigured = false
    private var activeTasks: [Task<Void, Never>] = []
    private var positiveStepIndex = 0

    // Warm mid-register cello/viola/violin voicings
    private let positiveRoots: [UInt8] = [53, 55, 57, 60, 62, 64, 65, 67] // F3..G4
    private let negativeRoots: [UInt8] = [48, 50, 52, 53] // C3..F3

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
            // Non-fatal
        }

        // Band 0: Gentle wooden cello warmth boost at 240 Hz
        let lowWarmth = warmthEQ.bands[0]
        lowWarmth.filterType = .parametric
        lowWarmth.frequency = 240
        lowWarmth.bandwidth = 1.1
        lowWarmth.gain = 2.5
        lowWarmth.bypass = false

        // Band 1: Smooth acoustic air rolloff above 2100 Hz so strings never sound harsh/synth-like
        let highDamp = warmthEQ.bands[1]
        highDamp.filterType = .lowPass
        highDamp.frequency = 2100
        highDamp.bypass = false

        reverb.loadFactoryPreset(.mediumHall)
        reverb.wetDryMix = 34

        engine.attach(sampler)
        engine.attach(warmthEQ)
        engine.attach(reverb)

        engine.connect(sampler, to: warmthEQ, format: nil)
        engine.connect(warmthEQ, to: reverb, format: nil)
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

    /// Plays a warm, uplifting Major / Maj7 chamber string broken chord on correct placement.
    func playPositiveArpeggio(progressRatio: Double) {
        guard isSoundEnabled else { return }
        ensureRunning()

        let clamped = max(0.0, min(1.0, progressRatio))
        let rootIdx = min(positiveRoots.count - 1, Int(clamped * Double(positiveRoots.count - 1)))
        let root = positiveRoots[rootIdx]

        let useMaj7 = (positiveStepIndex % 2 == 1) || clamped > 0.5
        positiveStepIndex += 1

        let intervals: [UInt8] = useMaj7 ? [0, 4, 7, 11, 12] : [0, 4, 7, 12]
        let notes = intervals.map { root + $0 }
        scheduleArpeggio(notes: notes, staggerMs: 80, holdMs: 980, velocity: 68)
    }

    /// Plays a dark, gentle Minor / Maj7b5 broken chord on wrong placement.
    func playNegativeArpeggio() {
        guard isSoundEnabled else { return }
        ensureRunning()

        let root = negativeRoots.randomElement() ?? 50
        let useMaj7b5 = Bool.random()
        let intervals: [UInt8] = useMaj7b5 ? [0, 4, 6, 11] : [0, 3, 7, 10]
        let notes = intervals.map { root + $0 }
        scheduleArpeggio(notes: notes, staggerMs: 95, holdMs: 860, velocity: 58)
    }

    /// Plays a 4-second warm acoustic string cadence upon completion.
    func playCompletionCadence() {
        guard isSoundEnabled else { return }
        ensureRunning()
        cancelScheduledTasks()

        let chords: [(notes: [UInt8], delayMs: UInt64, holdMs: UInt64, staggerMs: UInt64)] = [
            ([48, 57, 60, 64, 69], 0, 1400, 85),          // Fmaj7/C
            ([50, 59, 62, 67, 71], 1250, 1400, 85),       // G6/D
            ([48, 55, 60, 64, 67, 71], 2500, 2100, 90)    // Cmaj7 resolution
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
                    velocity: 74,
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
