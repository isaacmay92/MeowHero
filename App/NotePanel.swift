import SwiftUI
import QuartzCore

/// Falling notes plus keyboard. Keys run from C2 (MIDI 36) to C6 (84).
struct NotePanel: View {
    @ObservedObject var game: GameEngine
    private let lookAhead = 3.0
    private let names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    private let blacks: Set<Int> = [1, 3, 6, 8, 10]

    var body: some View {
        TimelineView(.animation(paused: !game.running)) { timeline in
            Canvas { ctx, size in
                _ = timeline.date   // redraw every frame
                draw(&ctx, size)
            }
        }
        .background(Color.black.opacity(0.45))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func color(_ hand: String) -> Color {
        hand == "L" ? .blue : hand == "R" ? .orange : .gray
    }

    private func keyRect(_ midi: Int, width: CGFloat) -> (x: CGFloat, w: CGFloat) {
        let white = width / 29
        let before = (36..<midi).filter { !blacks.contains($0 % 12) }.count
        if blacks.contains(midi % 12) { return (CGFloat(before) * white - white * 0.3, white * 0.6) }
        return (CGFloat(before) * white, white)
    }

    /// A repeatable "random" number from 0 to 1, so each spark keeps its own path.
    private func noise(_ n: Int) -> CGFloat {
        let v = abs(sin(Double(n) * 12.9898) * 43758.5453)
        return CGFloat(v - v.rounded(.down))
    }

    private func drawBurst(_ ctx: inout GraphicsContext, _ burst: Burst, age: Double,
                           x: CGFloat, line: CGFloat, top: CGFloat, white: CGFloat) {
        let t = CGFloat(age)
        let fade = Double(1 - t)
        let height = (line - top) * (0.45 + 0.2 * t)
        let half = white * (1.2 + 2.3 * t)   // spreads outward as it ages
        let rect = CGRect(x: x - half, y: line - height, width: half * 2, height: height)

        // The bar: bright in the middle, fading upward.
        let stops: [Gradient.Stop] = burst.good
            ? [.init(color: .green.opacity(0), location: 0),
               .init(color: .green.opacity(0.7), location: 0.3),
               .init(color: Color(red: 0.85, green: 1, blue: 0.85), location: 0.5),
               .init(color: .green.opacity(0.7), location: 0.7),
               .init(color: .green.opacity(0), location: 1)]
            : [.init(color: .black.opacity(0), location: 0),
               .init(color: .black, location: 0.22),
               .init(color: .red, location: 0.4),
               .init(color: Color(red: 1, green: 0.92, blue: 0.8), location: 0.5),
               .init(color: .red, location: 0.6),
               .init(color: .black, location: 0.78),
               .init(color: .black.opacity(0), location: 1)]
        var bar = ctx
        bar.opacity = fade
        bar.clipToLayer { mask in
            mask.fill(Path(rect), with: .linearGradient(
                Gradient(colors: [.white.opacity(0), .white]),
                startPoint: CGPoint(x: x, y: rect.minY), endPoint: CGPoint(x: x, y: rect.maxY)))
        }
        bar.fill(Path(rect), with: .linearGradient(
            Gradient(stops: stops),
            startPoint: CGPoint(x: rect.minX, y: line), endPoint: CGPoint(x: rect.maxX, y: line)))

        var spark = ctx
        spark.blendMode = .plusLighter
        let seed = burst.midi * 97 + Int(burst.born.truncatingRemainder(dividingBy: 1000) * 10)
        for i in 0..<18 {
            let a = noise(seed + i * 3), b = noise(seed + i * 3 + 1), c = noise(seed + i * 3 + 2)
            if burst.good {
                // White sparkles drifting up around the bar and twinkling.
                let px = x + (a - 0.5) * white * 5 + sin(t * 8 + c * 6) * 3
                let py = line - b * height * 0.6 - t * height * (0.3 + 0.5 * c)
                let r = (1.5 + 3 * c) * (0.6 + 0.4 * abs(sin(t * 20 + a * 6)))
                var star = Path()
                star.move(to: CGPoint(x: px, y: py - r))
                for point in [CGPoint(x: px + r, y: py), CGPoint(x: px, y: py + r),
                              CGPoint(x: px - r, y: py), CGPoint(x: px, y: py - r)] {
                    star.addQuadCurve(to: point, control: CGPoint(x: px, y: py))
                }
                spark.fill(star, with: .color(.white.opacity(fade)))
            } else {
                // Yellow sparks thrown outward, then pulled down.
                let vx = (a - 0.5) * white * 12
                let vy = -(0.4 + b) * height * 1.3
                func position(_ s: CGFloat) -> CGPoint {
                    CGPoint(x: x + vx * s, y: line - 4 + vy * s + height * 1.5 * s * s)
                }
                var streak = Path()
                streak.move(to: position(max(0, t - 0.07)))
                streak.addLine(to: position(t))
                spark.stroke(streak, with: .color(.yellow.opacity(fade)), lineWidth: 1 + c * 1.5)
            }
        }
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize) {
        let time = game.songTime
        let header: CGFloat = 34
        let keys = size.height * 0.24
        let line = size.height - keys
        let perSecond = (line - header) / lookAhead
        var lit: [Int: Color] = [:]

        var falling = ctx
        falling.clip(to: Path(CGRect(x: 0, y: header, width: size.width, height: line - header)))
        for (i, note) in game.notes.enumerated() {
            if note.start <= time && time < note.start + note.dur { lit[note.midi] = color(note.hand) }
            let bottom = line - CGFloat(note.start - time) * perSecond
            let height = CGFloat(note.dur) * perSecond - 2
            if bottom < header || bottom - height > line { continue }
            let k = keyRect(note.midi, width: size.width)
            let box = CGRect(x: k.x, y: bottom - height, width: k.w, height: height)
            var fill = color(note.hand)
            if game.verdicts[i] == .hit { fill = .green }
            if game.verdicts[i] == .missed { fill = .red.opacity(0.5) }
            falling.fill(Path(roundedRect: box, cornerRadius: 3), with: .color(fill.opacity(0.85)))
            falling.draw(Text(names[note.midi % 12]).font(.system(size: 9, weight: .bold)),
                         at: CGPoint(x: box.midX, y: bottom - 7))
        }

        // White keys first, black keys on top.
        for black in [false, true] {
            for midi in 36...84 where blacks.contains(midi % 12) == black {
                let k = keyRect(midi, width: size.width)
                let rect = CGRect(x: k.x, y: line, width: k.w, height: black ? keys * 0.62 : keys)
                ctx.fill(Path(rect), with: .color(lit[midi] ?? (black ? .black.opacity(0.9) : .white.opacity(0.75))))
                ctx.stroke(Path(rect), with: .color(.black.opacity(0.6)), lineWidth: 0.5)
            }
        }
        ctx.fill(Path(CGRect(x: 0, y: line - 1, width: size.width, height: 2)), with: .color(.red))

        let clock = CACurrentMediaTime()
        for burst in game.bursts {
            let age = (clock - burst.born) / 0.7   // 0 = just happened, 1 = gone
            if age < 0 || age >= 1 { continue }
            let k = keyRect(burst.midi, width: size.width)
            drawBurst(&ctx, burst, age: age, x: k.x + k.w / 2, line: line, top: header,
                      white: size.width / 29)
        }

        // Header: what to play now and what comes next.
        var groups: [(start: Double, text: String)] = []
        for note in game.notes where note.hand != "B" && note.start + note.dur > time {
            let name = names[note.midi % 12]
            if let last = groups.last, abs(last.start - note.start) < 0.05 {
                groups[groups.count - 1].text = last.text + "+" + name
            } else {
                groups.append((note.start, name))
            }
            if groups.count > 5 { break }
        }
        let now = groups.first { $0.start <= time + 0.1 }
        let next = groups.filter { $0.start > time + 0.1 }.prefix(4).map { $0.text }
        let title = time < 0 ? "Ready \(Int(ceil(-time / game.speed)))" : "NOW \(now?.text ?? "-")"
        ctx.draw(Text(title).font(.system(size: 17, weight: .heavy)).foregroundColor(.yellow),
                 at: CGPoint(x: 10, y: header / 2), anchor: .leading)
        ctx.draw(Text("next  " + next.joined(separator: "  ")).font(.system(size: 13)).foregroundColor(.white),
                 at: CGPoint(x: size.width - 10, y: header / 2), anchor: .trailing)
    }
}
