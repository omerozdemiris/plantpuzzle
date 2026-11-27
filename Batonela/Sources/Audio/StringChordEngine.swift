import AVFoundation
import Foundation

/// Real-time acoustic chamber string ensemble chord engine (`AVAudioEngine` + `AVAudioUnitSampler` + `AVAudioUnitEQ` + `AVAudioUnitReverb`).
/// Plays warm, natural broken chords (arpeggios) for positive/negative/completion feedback.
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
    private var isInstrumentLoaded = false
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
        lowWarmth.gain = 3.0
        lowWarmth.bypass = false

        // Band 1: Gentle acoustic air preservation up to 5500 Hz for natural classical strings
        let highDamp = warmthEQ.bands[1]
        highDamp.filterType = .lowPass
        highDamp.frequency = 5500
        highDamp.bypass = false

        reverb.loadFactoryPreset(.mediumHall)
        reverb.wetDryMix = 26

        sampler.overallGain = 0.0

        engine.attach(sampler)
        engine.attach(warmthEQ)
        engine.attach(reverb)

        let stereoFormat = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)
        engine.connect(sampler, to: warmthEQ, format: stereoFormat)
        engine.connect(warmthEQ, to: reverb, format: stereoFormat)
        engine.connect(reverb, to: engine.mainMixerNode, format: stereoFormat)

        engine.prepare()

        do {
            try engine.start()
            isConfigured = true
        } catch {
            print("Failed to start AVAudioEngine: \(error)")
        }

        loadSoundFontIfNeeded()
    }

    private func loadSoundFontIfNeeded() {
        guard !isInstrumentLoaded else { return }
        if let sf2URL = Bundle.main.url(forResource: "BatonelaStrings", withExtension: "sf2") {
            do {
                try sampler.loadSoundBankInstrument(
                    at: sf2URL,
                    program: 0,
                    bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                    bankLSB: 0
                )
                isInstrumentLoaded = true
            } catch {
                print("Failed to load BatonelaStrings.sf2: \(error)")
            }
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
        scheduleArpeggio(notes: notes, staggerMs: 75, holdMs: 980, velocity: 108)
    }

    /// Plays a dark, gentle Minor / Maj7b5 broken chord on wrong placement.
    func playNegativeArpeggio() {
        guard isSoundEnabled else { return }
        ensureRunning()

        let root = negativeRoots.randomElement() ?? 50
        let useMaj7b5 = Bool.random()
        let intervals: [UInt8] = useMaj7b5 ? [0, 4, 6, 11] : [0, 3, 7, 10]
        let notes = intervals.map { root + $0 }
        scheduleArpeggio(notes: notes, staggerMs: 90, holdMs: 880, velocity: 98)
    }

    /// Plays a 4-second warm acoustic string cadence upon completion.
    func playCompletionCadence() {
        guard isSoundEnabled else { return }
        ensureRunning()
        cancelScheduledTasks()

        let chords: [(notes: [UInt8], delayMs: UInt64, holdMs: UInt64, staggerMs: UInt64)] = [
            ([48, 57, 60, 64, 69], 0, 1400, 80),          // Fmaj7/C
            ([50, 59, 62, 67, 71], 1250, 1400, 80),       // G6/D
            ([48, 55, 60, 64, 67, 71], 2500, 2100, 85)    // Cmaj7 resolution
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
                    velocity: 112,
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
        } else {
            do {
                try AVAudioSession.sharedInstance().setActive(true)
            } catch {}
            if !engine.isRunning {
                try? engine.start()
            }
            loadSoundFontIfNeeded()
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
