import AVFoundation
import Foundation

/// Real-time Classical Orchestra String Ensemble chord engine (`AVAudioEngine` + `AVAudioUnitSampler` + `AVAudioUnitEQ` + `AVAudioUnitReverb`).
/// Tuned with expressive touch-sensitivity (crescendo velocity curves), tight press durations, and a single warm resolution chord on completion.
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
        lowWarmth.gain = 2.0
        lowWarmth.bypass = false

        // Band 1: Smooth acoustic air preservation up to 5200 Hz
        let highDamp = warmthEQ.bands[1]
        highDamp.filterType = .lowPass
        highDamp.frequency = 5200
        highDamp.bypass = false

        reverb.loadFactoryPreset(.mediumHall)
        reverb.wetDryMix = 24

        // ~30% softer overall output (-3.1 dB) for a gentle, unobtrusive chamber feel
        sampler.overallGain = -3.1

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

    /// Plays a crisp, uplifting Major / Maj7 broken chord with gentle fade-in velocity touch
    /// and a short, clean press duration (~380ms) on correct merge.
    func playPositiveArpeggio(progressRatio: Double) {
        guard isSoundEnabled else { return }
        ensureRunning()

        let clamped = max(0.0, min(1.0, progressRatio))
        let rootIdx = min(positiveRoots.count - 1, Int(clamped * Double(positiveRoots.count - 1)))
        let root = positiveRoots[rootIdx]

        let useMaj7 = (positiveStepIndex % 2 == 1) || clamped > 0.45
        positiveStepIndex += 1

        let intervals: [UInt8] = useMaj7 ? [0, 4, 7, 11] : [0, 4, 7, 12]
        let notes = intervals.map { root + $0 }
        // Expressive touch-sensitive crescendo across the broken chord
        let velocities: [UInt8] = [50, 62, 74, 84]
        scheduleArpeggio(notes: notes, velocities: velocities, staggerMs: 45, holdMs: 880)
    }

    /// Plays a brief, delicate Minor / Maj7b5 broken chord on wrong placement.
    func playNegativeArpeggio() {
        guard isSoundEnabled else { return }
        ensureRunning()

        let root = negativeRoots.randomElement() ?? 50
        let useMaj7b5 = Bool.random()
        let intervals: [UInt8] = useMaj7b5 ? [0, 4, 6, 11] : [0, 3, 7, 10]
        let notes = intervals.map { root + $0 }
        let velocities: [UInt8] = [42, 50, 56, 48]
        scheduleArpeggio(notes: notes, velocities: velocities, staggerMs: 55, holdMs: 820)
    }

    /// Plays a single warm, luminous resolution chord (Fmaj9) with soft fade-in touch upon level completion.
    func playCompletionCadence() {
        guard isSoundEnabled else { return }
        ensureRunning()

        // Single warm Cmaj9 / Fmaj9-style symphonic chord
        let notes: [UInt8] = [48, 55, 60, 64, 67, 71]
        let velocities: [UInt8] = [52, 60, 68, 76, 82, 88]
        scheduleArpeggio(notes: notes, velocities: velocities, staggerMs: 52, holdMs: 1350)
    }

    private func scheduleArpeggio(
        notes: [UInt8],
        velocities: [UInt8],
        staggerMs: UInt64,
        holdMs: UInt64
    ) {
        cancelScheduledTasks()

        for (idx, note) in notes.enumerated() {
            let startDelay = UInt64(idx) * staggerMs
            let vel = idx < velocities.count ? velocities[idx] : (velocities.last ?? 80)
            let task = Task { @MainActor in
                if startDelay > 0 {
                    try? await Task.sleep(nanoseconds: startDelay * 1_000_000)
                }
                guard !Task.isCancelled, self.isSoundEnabled else { return }
                self.sampler.startNote(note, withVelocity: vel, onChannel: 0)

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
