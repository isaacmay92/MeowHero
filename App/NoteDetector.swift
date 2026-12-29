import AVFoundation
import QuartzCore

struct Peak {
    let frequency: Double
    let magnitude: Double
}

/// Turns microphone audio into a list of spectral peaks about 47 times a second.
/// The game only asks "is the note I expect sounding?", which copes with chords
/// far better than trying to name every note from scratch.
final class NoteDetector {
    private let engine = AVAudioEngine()
    private let queue = DispatchQueue(label: "note.detector")
    private let size = 8192
    private let hop = 1024
    private var buffer: [Float] = []
    private var sinceLast = 0
    private var sampleRate = 48000.0
    var floor = 0.0015
    /// Called on the main thread.
    var onPeaks: (([Peak]) -> Void)?

    func start() throws {
        let session = AVAudioSession.sharedInstance()
        // Play the backing track while listening. Bluetooth headphones are output only,
        // so the phone's own microphone keeps listening to the keyboard.
        try session.setCategory(.playAndRecord, mode: .measurement,
                                options: [.defaultToSpeaker, .allowBluetoothA2DP])
        try session.setActive(true)
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        sampleRate = format.sampleRate
        queue.sync { buffer = []; sinceLast = 0 }
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] pcm, _ in
            guard let self = self, let data = pcm.floatChannelData?[0] else { return }
            let samples = Array(UnsafeBufferPointer(start: data, count: Int(pcm.frameLength)))
            self.queue.async { self.consume(samples) }
        }
        engine.prepare()
        try engine.start()
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    private func consume(_ samples: [Float]) {
        for sample in samples {
            buffer.append(sample)
            sinceLast += 1
            if sinceLast >= hop && buffer.count >= size {
                sinceLast = 0
                buffer.removeFirst(buffer.count - size)
                let found = peaks(buffer)
                DispatchQueue.main.async { self.onPeaks?(found) }
            }
        }
    }

    private func peaks(_ frame: [Float]) -> [Peak] {
        var re = [Double](repeating: 0, count: size)
        var im = [Double](repeating: 0, count: size)
        for i in 0..<size {
            let window = 0.5 - 0.5 * cos(2 * Double.pi * Double(i) / Double(size - 1))
            re[i] = Double(frame[i]) * window
        }
        fft(&re, &im)
        let limit = Int(5000 * Double(size) / sampleRate)
        var mag = [Double](repeating: 0, count: limit)
        for i in 0..<limit { mag[i] = (re[i] * re[i] + im[i] * im[i]).squareRoot() * 4 / Double(size) }
        let threshold = max(mag.sorted()[limit / 2] * 8, floor)
        var result: [Peak] = []
        for i in 1..<(limit - 1) where mag[i] > threshold && mag[i] > mag[i - 1] && mag[i] >= mag[i + 1] {
            let a = log(mag[i - 1] + 1e-12), b = log(mag[i] + 1e-12), c = log(mag[i + 1] + 1e-12)
            let shift = 0.5 * (a - c) / (a - 2 * b + c)
            result.append(Peak(frequency: (Double(i) + shift) * sampleRate / Double(size), magnitude: mag[i]))
        }
        return result
    }

    /// In-place radix-2 FFT.
    private func fft(_ re: inout [Double], _ im: inout [Double]) {
        let n = re.count
        var j = 0
        for i in 1..<n {
            var bit = n >> 1
            while j & bit != 0 { j ^= bit; bit >>= 1 }
            j |= bit
            if i < j { re.swapAt(i, j); im.swapAt(i, j) }
        }
        var length = 2
        while length <= n {
            let angle = -2 * Double.pi / Double(length)
            let stepRe = cos(angle), stepIm = sin(angle)
            for start in stride(from: 0, to: n, by: length) {
                var wr = 1.0, wi = 0.0
                for k in 0..<(length / 2) {
                    let a = start + k, b = a + length / 2
                    let tr = re[b] * wr - im[b] * wi
                    let ti = re[b] * wi + im[b] * wr
                    re[b] = re[a] - tr; im[b] = im[a] - ti
                    re[a] += tr; im[a] += ti
                    (wr, wi) = (wr * stepRe - wi * stepIm, wr * stepIm + wi * stepRe)
                }
            }
            length *= 2
        }
    }

    /// How strongly a MIDI note is present: its first three harmonics, within 25 cents.
    static func strength(of midi: Int, in peaks: [Peak]) -> Double {
        let base = 440 * pow(2, Double(midi - 69) / 12)
        let loudest = peaks.map { $0.magnitude }.max() ?? 0
        var total = 0.0
        var heard = [false, false, false, false]
        for h in 1...3 {
            var best = 0.0
            for p in peaks where p.magnitude > 0.15 * loudest {
                if abs(1200 * log2(p.frequency / (base * Double(h)))) < 25 { best = max(best, p.magnitude) }
            }
            if best > 0 { heard[h] = true; total += best }
        }
        // Small phone mics barely pick up low fundamentals, so allow harmonics 2 + 3 there.
        let ok = (heard[1] && (midi >= 55 || heard[2] || heard[3])) || (midi < 48 && heard[2] && heard[3])
        return ok ? total : 0
    }
}
