import AVFoundation
import QuartzCore
import UIKit

struct Note: Decodable {
    let midi: Int
    let hand: String   // L, R or B (bonus)
    let start: Double
    let dur: Double
}

enum Verdict { case pending, hit, missed }

/// A short effect above a key: green for a hit, red and black for a miss.
struct Burst {
    let midi: Int
    let good: Bool
    let born: Double
}

final class GameEngine: ObservableObject {
    let notes: [Note]
    @Published private(set) var verdicts: [Verdict]
    @Published private(set) var score = 0
    @Published private(set) var streak = 0
    @Published private(set) var hits = 0
    @Published private(set) var judged = 0
    @Published private(set) var running = false
    @Published private(set) var micDenied = false
    @Published var speed = 1.0
    @Published var sensitivity = 0.5
    @Published var backingOn = true
    // Muting only turns the volume down; the track keeps running, so it stays in sync.
    @Published var muted = false {
        didSet { backing?.volume = muted ? 0 : backingVolume }
    }

    private(set) var bursts: [Burst] = []   // read by the note panel every frame
    var onHit: (() -> Void)?
    var onMiss: (() -> Void)?

    private let detector = NoteDetector()
    private var backing: AVAudioPlayer?
    private let backingVolume: Float = 0.55
    private var startedAt = 0.0
    private var history: [Int: [Double]] = [:]
    private let leadIn = 4.0

    init() {
        let url = Bundle.main.url(forResource: "chart", withExtension: "json")!
        let loaded = try! JSONDecoder().decode([Note].self, from: Data(contentsOf: url))
        notes = loaded.sorted { $0.start < $1.start }
        verdicts = Array(repeating: .pending, count: loaded.count)
        detector.onPeaks = { [weak self] in self?.listen($0) }
    }

    /// Position in the song, in full-speed seconds. Negative during the count-in.
    var songTime: Double {
        running ? (CACurrentMediaTime() - startedAt) * speed - leadIn : -leadIn
    }

    func start() {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async { self.begin(granted) }
        }
    }

    private func begin(_ granted: Bool) {
        micDenied = !granted
        guard granted else { return }
        verdicts = Array(repeating: .pending, count: notes.count)
        score = 0; streak = 0; hits = 0; judged = 0
        history = [:]
        bursts = []
        // Slider: 0 = needs loud playing, 1 = picks up very quiet playing.
        detector.floor = 0.008 * pow(0.03, sensitivity)
        do { try detector.start() } catch { return }
        // Start the track exactly when the count-in ends, at the chosen practice speed.
        var delay = 0.0
        if backingOn, let url = Bundle.main.url(forResource: "backing", withExtension: "m4a"),
           let player = try? AVAudioPlayer(contentsOf: url) {
            player.enableRate = true
            player.rate = Float(speed)
            player.volume = muted ? 0 : backingVolume
            player.prepareToPlay()
            player.play(atTime: player.deviceCurrentTime + leadIn / speed)
            backing = player
            // Headphones (Bluetooth especially) play late, so hold the notes back to match.
            delay = AVAudioSession.sharedInstance().outputLatency
        }
        startedAt = CACurrentMediaTime() + delay
        running = true
        UIApplication.shared.isIdleTimerDisabled = true
    }

    func stop() {
        backing?.stop()
        backing = nil
        detector.stop()
        running = false
        bursts = []
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func listen(_ peaks: [Peak]) {
        guard running else { return }
        let now = songTime
        var heard: [Int: Double] = [:]
        var rose: Set<Int> = []
        for midi in Set(notes.map { $0.midi }) {
            let s = NoteDetector.strength(of: midi, in: peaks)
            let past = history[midi] ?? []
            // A new key press shows up as a jump, so a held note cannot score twice.
            if s > 0 && s > 1.6 * (past.min() ?? 0) { rose.insert(midi) }
            heard[midi] = s
            history[midi] = Array((past + [s]).suffix(10))
        }
        let clock = CACurrentMediaTime()
        bursts.removeAll { clock - $0.born > 1 }
        var used: Set<Int> = []
        for i in notes.indices where verdicts[i] == .pending {
            let note = notes[i]
            let late = (now - note.start) / speed   // real seconds
            if late < -0.2 { break }
            if late > 0.45 {
                verdicts[i] = .missed
                if note.hand != "B" {
                    judged += 1; streak = 0
                    bursts.append(Burst(midi: note.midi, good: false, born: clock))
                    onMiss?()
                }
            } else if rose.contains(note.midi) && !used.contains(note.midi) {
                used.insert(note.midi)
                verdicts[i] = .hit
                streak += 1
                score += (note.hand == "B" ? 25 : 50) * min(4, 1 + streak / 10)
                if note.hand != "B" { hits += 1; judged += 1 }
                bursts.append(Burst(midi: note.midi, good: true, born: clock))
                onHit?()
            }
        }
        if let last = notes.map({ $0.start + $0.dur }).max(), now > last + 1.5 { stop() }
    }
}
