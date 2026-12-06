import AVFoundation
import AudioToolbox
import Combine

enum EQPreset: String, CaseIterable, Identifiable {
    case flat = "Normal"
    case bass = "Bass"
    case extra = "Extra Bass"
    case rock = "Rock"
    case pop = "Pop"
    case vocal = "Voces"

    var id: String { rawValue }

    var bands: [Double] {
        switch self {
        case .flat:  return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
        case .bass:  return [5, 4, 3, 1, 0, 0, 0, 0, 0, 0]
        case .extra: return [8, 7, 5, 2, 0, -1, 0, 0, 1, 1]
        case .rock:  return [4, 3, 2, -1, -2, -1, 2, 3, 4, 4]
        case .pop:   return [-1, 2, 4, 4, 2, 0, -1, -1, 0, 0]
        case .vocal: return [-3, -2, -1, 1, 3, 4, 3, 1, 0, -1]
        }
    }

    var bass: Double {
        switch self {
        case .flat: return 0
        case .bass: return 0.6
        case .extra: return 0.9
        case .rock: return 0.4
        case .pop: return 0.4
        case .vocal: return 0.1
        }
    }

    var sub: Double {
        switch self {
        case .flat: return 0
        case .bass: return 0.4
        case .extra: return 0.8
        case .rock: return 0.2
        case .pop: return 0.2
        case .vocal: return 0
        }
    }
}

final class BassEQEngine: ObservableObject {
    static let freqs: [Float] = [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    static let labels = ["32", "64", "125", "250", "500", "1K", "2K", "4K", "8K", "16K"]

    @Published var bands: [Double] = Array(repeating: 0, count: 10) { didSet { applyEQ() } }
    @Published var bass: Double = 0.6 { didSet { applyEQ() } }      // 0...1 -> 0...+18 dB (low shelf 90 Hz)
    @Published var sub: Double = 0.4 { didSet { applyEQ() } }       // 0...1 -> 0...+12 dB (peak 40 Hz)
    @Published var volume: Double = 0.8 { didSet { engine.mainMixerNode.outputVolume = Float(volume) } }
    @Published var eqEnabled = true { didSet { applyEQ() } }
    @Published var preset: EQPreset = .bass
    @Published var isPlaying = false
    @Published var fileName = "Carga un archivo de audio"
    @Published var errorMessage: String?

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let eq = AVAudioUnitEQ(numberOfBands: 12)
    private let limiter: AVAudioUnitEffect = {
        let d = AudioComponentDescription(componentType: kAudioUnitType_Effect,
                                          componentSubType: kAudioUnitSubType_PeakLimiter,
                                          componentManufacturer: kAudioUnitManufacturer_Apple,
                                          componentFlags: 0,
                                          componentFlagsMask: 0)
        return AVAudioUnitEffect(audioComponentDescription: d)
    }()

    private var file: AVAudioFile?
    private var token = 0
    private var finished = false

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        engine.attach(player)
        engine.attach(eq)
        engine.attach(limiter)
        engine.mainMixerNode.outputVolume = Float(volume)
        apply(.bass)
    }

    func apply(_ p: EQPreset) {
        preset = p
        bands = p.bands
        bass = p.bass
        sub = p.sub
    }

    private func applyEQ() {
        for i in 0..<10 {
            let b = eq.bands[i]
            b.filterType = .parametric
            b.frequency = Self.freqs[i]
            b.bandwidth = 1.0
            b.gain = eqEnabled ? Float(bands[i]) : 0
            b.bypass = false
        }
        let shelf = eq.bands[10]
        shelf.filterType = .lowShelf
        shelf.frequency = 90
        shelf.gain = eqEnabled ? Float(bass * 18) : 0
        shelf.bypass = false

        let s = eq.bands[11]
        s.filterType = .parametric
        s.frequency = 40
        s.bandwidth = 0.8
        s.gain = eqEnabled ? Float(sub * 12) : 0
        s.bypass = false

        // Preamp reduction so strong bass does not clip (a limiter also protects the output)
        let boost = Float(bass * 18) * 0.35 + Float(sub * 12) * 0.25
        eq.globalGain = eqEnabled ? -min(boost, 12) : 0
    }

    func load(url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }

        do {
            let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(url.lastPathComponent)
            try? FileManager.default.removeItem(at: tmp)
            try FileManager.default.copyItem(at: url, to: tmp)
            let f = try AVAudioFile(forReading: tmp)

            token += 1
            player.stop()
            engine.stop()
            file = f

            let fmt = f.processingFormat
            engine.connect(player, to: eq, format: fmt)
            engine.connect(eq, to: limiter, format: fmt)
            engine.connect(limiter, to: engine.mainMixerNode, format: fmt)
            try engine.start()

            applyEQ()
            schedule()
            player.play()
            isPlaying = true
            finished = false
            fileName = url.deletingPathExtension().lastPathComponent
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func schedule() {
        guard let f = file else { return }
        f.framePosition = 0
        token += 1
        let t = token
        player.scheduleFile(f, at: nil, completionCallbackType: .dataPlayedBack) { [weak self] _ in
            DispatchQueue.main.async {
                guard let self = self, self.token == t else { return }
                self.isPlaying = false
                self.finished = true
            }
        }
    }

    func toggle() {
        guard file != nil else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            if finished {
                finished = false
                schedule()
            }
            if !engine.isRunning { try? engine.start() }
            player.play()
            isPlaying = true
        }
    }
}
