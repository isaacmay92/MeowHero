import SwiftUI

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
