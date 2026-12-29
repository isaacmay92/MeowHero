import SpriteKit
import QuartzCore

/// Background layer: spotlights, amps, an emo gothic cat at the piano, and rising mist.
/// Every movement is worked out from the song clock each frame, so it stays in step
/// with the falling notes at any practice speed.
final class StageScene: SKScene {
    weak var game: GameEngine?

    private let beat = 0.767
    private var beams: [SKShapeNode] = []
    private var cones: [SKShapeNode] = []
    private var puffs: [SKSpriteNode] = []
    private let cat = SKNode()
    private let piano = SKNode()
    private let tail = SKShapeNode()
    private let head = SKNode()
    private var sleeves: [SKShapeNode] = []
    private var cuffs: [SKShapeNode] = []
    private var paws: [SKShapeNode] = []
    private var tears: [SKShapeNode] = []
    private var trails: [SKShapeNode] = []
    private var lastHit = -99.0
    private var lastMiss = -99.0

    private let fur = StageScene.rgb(158, 158, 173)
    private let coat = StageScene.rgb(12, 11, 15)
    private let silver = StageScene.rgb(200, 200, 212)

    override func didMove(to view: SKView) { build() }
    override func didChangeSize(_ oldSize: CGSize) { if view != nil { build() } }

    /// Called on each correct note.
    func cheer() { lastHit = CACurrentMediaTime() }
    /// Called on each missed note.
    func wince() { lastMiss = CACurrentMediaTime() }

    // MARK: - Helpers

    private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
        UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1)
    }

    private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    private func polygon(_ points: [CGPoint]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: points)
        path.closeSubpath()
        return path
    }

    private func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> CGPath {
        let radius = min(r, w / 2, h / 2)
        return CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h),
                      cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    private func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), transform: nil)
    }

    @discardableResult
    private func add(_ path: CGPath, _ color: UIColor, _ z: CGFloat, to parent: SKNode) -> SKShapeNode {
        let node = SKShapeNode(path: path)
        node.fillColor = color
        node.strokeColor = .clear
        node.zPosition = z
        parent.addChild(node)
        return node
    }

    private func stroke(_ node: SKShapeNode, _ color: UIColor, _ width: CGFloat, _ z: CGFloat, to parent: SKNode) {
        node.strokeColor = color
        node.lineWidth = width
        node.lineCap = .round
        node.zPosition = z
        parent.addChild(node)
    }

    /// Smooth back-and-forth between a and b, taking `period` seconds each way.
    private func ease(_ a: CGFloat, _ b: CGFloat, _ period: Double, _ t: Double) -> CGFloat {
        a + (b - a) * CGFloat(0.5 - 0.5 * cos(Double.pi * t / period))
    }

    private func wrap(_ value: Double, _ length: Double) -> Double {
        let r = value.truncatingRemainder(dividingBy: length)
        return r < 0 ? r + length : r
    }

    /// A repeatable "random" number from 0 to 1.
    private func noise(_ n: Int) -> Double { wrap(sin(Double(n) * 12.9898) * 43758.5453, 1) }

    // MARK: - Scene

    private func build() {
        removeAllChildren()
        for node in [cat, piano, head] { node.removeAllChildren() }
        tail.removeFromParent()
        beams = []; cones = []; puffs = []; sleeves = []; cuffs = []; paws = []; tears = []; trails = []
        backgroundColor = StageScene.rgb(18, 8, 31)
        let w = size.width, h = size.height, unit = h / 390

        add(box(0, 0, w, h * 0.24), StageScene.rgb(64, 33, 20), 1, to: self)

        let colors = [StageScene.rgb(255, 45, 85), StageScene.rgb(90, 200, 250),
                      StageScene.rgb(175, 82, 222), StageScene.rgb(255, 149, 0)]
        for (i, color) in colors.enumerated() {
            let beam = add(polygon([.zero, pt(-66, -h * 1.2), pt(66, -h * 1.2)]), color, 2, to: self)
            beam.position = pt(w * (0.12 + 0.25 * CGFloat(i)), h + 10)
            beams.append(beam)
        }

        for x in [w * 0.04, w * 0.46] {
            for level in 0..<2 {
                let y = h * 0.2 + CGFloat(level) * h * 0.17
                add(box(x, y, w * 0.12, h * 0.16, 4), StageScene.rgb(20, 20, 20), 3, to: self)
                for dx in [w * 0.03, w * 0.09] {
                    let cone = add(oval(0, 0, h * 0.08, h * 0.08), StageScene.rgb(56, 56, 56), 4, to: self)
                    cone.position = pt(x + dx, y + h * 0.08)
                    cones.append(cone)
                }
            }
        }

        buildCat()
        cat.setScale(unit)
        cat.zPosition = 10
        addChild(cat)
        buildPiano()
        piano.setScale(unit)
        piano.zPosition = 30
        addChild(piano)

        let mist = SKTexture(imageNamed: "puff")
        for _ in 0..<90 {
            let puff = SKSpriteNode(texture: mist)
            puff.zPosition = 60
            addChild(puff)
            puffs.append(puff)
        }
    }

    private func buildCat() {
        let curve = CGMutablePath()
        curve.move(to: .zero)
        curve.addQuadCurve(to: pt(-70, 75), control: pt(-85, 0))
        tail.path = curve
        tail.position = pt(-25, 35)
        stroke(tail, fur, 14, 0, to: cat)

        for x: CGFloat in [-34, 12] { add(box(x, -5, 22, 55, 9), StageScene.rgb(26, 26, 26), 1, to: cat) }

        // Fitted gothic jacket with silver lacing.
        add(polygon([pt(-34, 40), pt(34, 40), pt(27, 76), pt(36, 108), pt(30, 122),
                     pt(-30, 122), pt(-36, 108), pt(-27, 76)]), coat, 2, to: cat)
        let trim = StageScene.rgb(70, 66, 84)
        for s: CGFloat in [-1, 1] {
            add(polygon([pt(s * 8, 110), pt(s * 30, 138), pt(s * 26, 112)]), coat, 3, to: cat)
            add(polygon([pt(s * 34, 40), pt(s * 27, 76), pt(s * 36, 108), pt(s * 33, 108),
                         pt(s * 24, 76), pt(s * 31, 40)]), trim, 3, to: cat)
        }
        for y: CGFloat in [80, 89, 98, 107] {
            add(polygon([pt(-9, y), pt(9, y + 7), pt(9, y + 9), pt(-9, y + 2)]), silver, 4, to: cat)
            add(polygon([pt(9, y), pt(-9, y + 7), pt(-9, y + 9), pt(9, y + 2)]), silver, 4, to: cat)
        }
        add(box(-23, 113, 46, 7, 2), coat, 4, to: cat)
        add(oval(0, 110, 9, 11), silver, 5, to: cat)

        // Head art (face, fringe, ears) is a picture; tears are drawn live on top.
        head.position = pt(0, 140)
        head.zPosition = 6
        cat.addChild(head)
        let face = SKSpriteNode(imageNamed: "head")
        face.size = CGSize(width: 150, height: 150)
        face.anchorPoint = CGPoint(x: 0.5, y: 1 - 340.0 / 600.0)
        head.addChild(face)
        for _ in 0..<2 {
            let trail = SKShapeNode()
            stroke(trail, StageScene.rgb(200, 232, 255), 2, 1, to: head)
            trails.append(trail)
            let drop = add(tearShape(), StageScene.rgb(120, 195, 245), 2, to: head)
            add(oval(-1.6, 0.5, 2.5, 3.6), .white, 1, to: drop)
            tears.append(drop)
        }
    }

    private func tearShape() -> CGPath {
        let r: CGFloat = 4.5
        let p = CGMutablePath()
        p.move(to: pt(0, r * 2))
        p.addQuadCurve(to: pt(r, 0), control: pt(r * 0.3, r))
        p.addQuadCurve(to: pt(0, -r), control: pt(r, -r))
        p.addQuadCurve(to: pt(-r, 0), control: pt(-r, -r))
        p.addQuadCurve(to: pt(0, r * 2), control: pt(-r * 0.3, r))
        return p
    }

    private func buildPiano() {
        let wood = StageScene.rgb(92, 40, 28)
        for x: CGFloat in [-92, 80] { add(box(x, -5, 12, 70, 3), wood, 0, to: piano) }
        add(box(-100, 30, 200, 44, 6), wood, 1, to: piano)
        add(box(-100, 70, 200, 6, 3), StageScene.rgb(130, 62, 40), 2, to: piano)
        add(box(-92, 54, 184, 18, 2), .white, 3, to: piano)
        for k in 1..<16 {
            let x = -92 + CGFloat(k) * 11.5
            add(box(x - 0.5, 54, 1, 18), coat, 4, to: piano)
            if [0, 1, 3, 4, 5].contains((k - 1) % 7) { add(box(x - 3.5, 62, 7, 10, 1), coat, 5, to: piano) }
        }
        // Arms and paws sit on top of the keys.
        for _ in 0..<2 {
            let sleeve = SKShapeNode()
            stroke(sleeve, coat, 17, 6, to: piano)
            sleeves.append(sleeve)
            let cuff = SKShapeNode()
            stroke(cuff, silver, 18, 7, to: piano)
            cuff.lineCap = .butt
            cuffs.append(cuff)
            paws.append(add(oval(0, 0, 21, 14), fur, 8, to: piano))
        }
    }

    // MARK: - Animation

    override func update(_ currentTime: TimeInterval) {
        guard !beams.isEmpty else { return }
        let playing = game?.running ?? false
        // Song time while playing (0 = first note); a free-running clock in the menu.
        let t = playing ? game!.songTime : currentTime
        let w = size.width, h = size.height, unit = h / 390
        let now = CACurrentMediaTime()

        let sinceHit = now - lastHit
        let flash = CGFloat(max(0, 1 - sinceHit / 0.3))
        let dim = CGFloat(max(0, 1 - (now - lastMiss) / 1.2))
        let bounce = CGFloat(sinceHit < 0.07 ? sinceHit / 0.07 : max(0, 1 - (sinceHit - 0.07) / 0.15))

        for (i, beam) in beams.enumerated() {
            let turn: CGFloat = i % 2 == 0 ? 0.35 : -0.35
            beam.zRotation = ease(-turn, turn, beat * 4, t)
            beam.alpha = 0.28 * max(0.05, min(1, 0.6 + 0.4 * flash - 0.45 * dim))
        }

        let tb = wrap(t, beat)
        let thump = tb < 0.1 ? tb / 0.1 : 1 - (tb - 0.1) / (beat - 0.1)
        for cone in cones { cone.setScale(1 + 0.12 * CGFloat(thump)) }

        let catX = w * 0.28 + ease(0, 14, beat * 2, t) * unit
        let catY = h * 0.17
        cat.position = pt(catX, catY)
        cat.yScale = unit * (1 + 0.07 * bounce)
        piano.position = pt(w * 0.28, catY)
        tail.zRotation = ease(0.25, -0.15, beat * 2, t)
        head.zRotation = ease(0.18, -0.18, beat, t)

        animatePaws(t, playing: playing, sway: catX - w * 0.28, unit: unit)
        animateTears(t)
        animateMist(currentTime, w: w, unit: unit)
    }

    /// The left paw presses on left-hand notes and the right paw on right-hand notes.
    private func animatePaws(_ t: Double, playing: Bool, sway: CGFloat, unit: CGFloat) {
        for (i, hand) in ["L", "R"].enumerated() {
            let side: CGFloat = i == 0 ? -1 : 1
            var since = 99.0
            if playing {
                if let note = game?.notes.last(where: { $0.hand == hand && $0.start <= t }) { since = t - note.start }
            } else {
                since = wrap(t + Double(i) * beat / 2, beat)
            }
            let press = CGFloat(max(0, 1 - since / 0.25))
            let shift = sway / unit
            let shoulder = pt(side * 32 + shift, 100)
            let paw = pt(side * (34 + ease(0, 16, beat * 2, t)) + shift * 0.5, 75 - 9 * press)
            func along(_ f: CGFloat) -> CGPoint {
                pt(shoulder.x + (paw.x - shoulder.x) * f, shoulder.y + (paw.y - shoulder.y) * f)
            }
            let arm = CGMutablePath()
            arm.move(to: shoulder)
            arm.addLine(to: along(0.86))
            sleeves[i].path = arm
            let band = CGMutablePath()
            band.move(to: along(0.78))
            band.addLine(to: along(0.86))
            cuffs[i].path = band
            paws[i].position = paw
        }
    }

    /// Each tear wells up, rolls down the cheek and drips off the chin, once per bar.
    private func animateTears(_ t: Double) {
        for i in 0..<tears.count {
            let side: CGFloat = i == 0 ? 1 : -1
            let u = CGFloat(wrap(t / (beat * 4) + Double(i) * 0.5, 1))
            let p0 = pt(side * 11, -4), p1 = pt(side * 30, -16), p2 = pt(side * 22, -35)
            func cheek(_ k: CGFloat) -> CGPoint {
                let m = 1 - k
                return pt(m * m * p0.x + 2 * m * k * p1.x + k * k * p2.x,
                          m * m * p0.y + 2 * m * k * p1.y + k * k * p2.y)
            }
            var position = p0
            var reach: CGFloat = 0
            var scale: CGFloat = 1
            var trailAlpha: CGFloat = 0.7
            if u < 0.2 {
                scale = 0.33 + 0.67 * u / 0.2
            } else if u < 0.75 {
                reach = pow((u - 0.2) / 0.55, 1.5)
                position = cheek(reach)
            } else {
                let fall = (u - 0.75) / 0.25
                reach = 1
                position = pt(p2.x, p2.y - 30 * fall * fall)
                trailAlpha = 0.7 * (1 - fall)
            }
            let path = CGMutablePath()
            path.move(to: p0)
            if reach > 0 {
                for step in 1...20 { path.addLine(to: cheek(reach * CGFloat(step) / 20)) }
            }
            trails[i].path = path
            trails[i].alpha = trailAlpha
            tears[i].position = position
            tears[i].setScale(scale)
            tears[i].alpha = u < 0.9 ? 1 : (1 - u) / 0.1
        }
    }

    private func animateMist(_ time: Double, w: CGFloat, unit: CGFloat) {
        for (k, puff) in puffs.enumerated() {
            let x0 = -40 + noise(k * 3 + 1) * (Double(w) + 80)
            let life = 5 + 4 * noise(k * 3 + 2)
            let u = wrap(time / life + noise(k * 3 + 3), 1)
            let radius = CGFloat(22 + 26 * noise(k * 3 + 4)) * CGFloat(0.7 + 0.8 * u) * unit
            puff.position = pt(CGFloat(x0 + 18 * sin(u * 5 + Double(k))), CGFloat(-15 + u * 125) * unit)
            // The soft ellipse fills about 70% of the picture's width.
            puff.size = CGSize(width: radius * 2.9, height: radius * 1.45)
            puff.alpha = CGFloat(0.24 * sin(Double.pi * u) * (1 - 0.5 * u))
        }
    }
}
