import SpriteKit

/// Original early-2000s rock-game stage: lights, amps, crowd and a sad cat guitarist.
final class StageScene: SKScene {
    private var beat = 0.767
    private let world = SKNode()
    private let cat = SKNode()
    private let head = SKNode()
    private let arm = SKNode()
    private var beams: [SKShapeNode] = []
    private var crowd: [SKShapeNode] = []

    override func didMove(to view: SKView) { build() }
    override func didChangeSize(_ oldSize: CGSize) { if view != nil { build() } }

    func setBeat(_ seconds: Double) { beat = seconds; build() }

    private func shape(_ path: CGPath, _ color: UIColor, z: CGFloat, in parent: SKNode) -> SKShapeNode {
        let node = SKShapeNode(path: path)
        node.fillColor = color
        node.strokeColor = .clear
        node.zPosition = z
        parent.addChild(node)
        return node
    }

    private func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 4) -> CGPath {
        CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
    }

    private func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - w / 2, y: y - h / 2, width: w, height: h), transform: nil)
    }

    private func triangle(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: [a, b, c])
        p.closeSubpath()
        return p
    }

    private func loop(_ a: SKAction, _ b: SKAction) -> SKAction {
        a.timingMode = .easeInEaseOut
        b.timingMode = .easeInEaseOut
        return .repeatForever(.sequence([a, b]))
    }

    private func build() {
        for node in [world, cat, head, arm] { node.removeAllChildren(); node.removeAllActions() }
        removeAllChildren()
        beams = []; crowd = []
        backgroundColor = UIColor(red: 0.07, green: 0.03, blue: 0.12, alpha: 1)
        addChild(world)
        let w = size.width, h = size.height

        _ = shape(box(0, 0, w, h * 0.24, 0), UIColor(red: 0.25, green: 0.13, blue: 0.08, alpha: 1), z: 1, in: world)

        let colors: [UIColor] = [.systemPink, .systemTeal, .systemPurple, .systemOrange]
        for (i, color) in colors.enumerated() {
            let beam = shape(triangle(.zero, CGPoint(x: -55, y: -h), CGPoint(x: 55, y: -h)),
                             color.withAlphaComponent(0.28), z: 2, in: world)
            beam.position = CGPoint(x: w * (0.12 + 0.25 * CGFloat(i)), y: h + 10)
            let turn: CGFloat = i % 2 == 0 ? 0.35 : -0.35
            beam.zRotation = -turn
            beam.run(loop(.rotate(toAngle: turn, duration: beat * 4), .rotate(toAngle: -turn, duration: beat * 4)))
            beam.alpha = 0.6
            beams.append(beam)
        }

        for x in [w * 0.04, w * 0.46] {
            for level in 0..<2 {
                let y = h * 0.2 + CGFloat(level) * h * 0.17
                _ = shape(box(x, y, w * 0.12, h * 0.16), UIColor(white: 0.08, alpha: 1), z: 3, in: world)
                for dx in [w * 0.03, w * 0.09] {
                    let cone = shape(oval(0, 0, h * 0.08, h * 0.08), UIColor(white: 0.22, alpha: 1), z: 4, in: world)
                    cone.position = CGPoint(x: x + dx, y: y + h * 0.08)
                    cone.run(loop(.scale(to: 1.12, duration: 0.1), .scale(to: 1, duration: beat - 0.1)))
                }
            }
        }

        buildCat()
        cat.position = CGPoint(x: w * 0.28, y: h * 0.17)
        cat.setScale(h / 390)
        cat.zPosition = 5
        world.addChild(cat)

        var x: CGFloat = 0
        var i = 0
        while x < w + 40 {
            let person = shape(oval(0, 0, 38, 44), UIColor(white: 0.02, alpha: 1), z: 9, in: world)
            _ = shape(box(-25, -60, 50, 45, 18), UIColor(white: 0.02, alpha: 1), z: 0, in: person)
            person.position = CGPoint(x: x, y: h * 0.07 + CGFloat((i * 37) % 17))
            let wait = SKAction.wait(forDuration: Double((i * 7) % 5) * 0.06)
            let bob = loop(.moveBy(x: 0, y: 9, duration: beat / 2), .moveBy(x: 0, y: -9, duration: beat / 2))
            person.run(.sequence([wait, bob]))
            crowd.append(person)
            x += 46
            i += 1
        }
    }

    private func buildCat() {
        let fur = UIColor(red: 0.62, green: 0.62, blue: 0.68, alpha: 1)
        let dark = UIColor(white: 0.1, alpha: 1)

        let tailPath = CGMutablePath()
        tailPath.move(to: .zero)
        tailPath.addQuadCurve(to: CGPoint(x: -70, y: 75), control: CGPoint(x: -85, y: 0))
        let tail = SKShapeNode(path: tailPath)
        tail.strokeColor = fur
        tail.lineWidth = 14
        tail.lineCap = .round
        tail.position = CGPoint(x: -25, y: 35)
        cat.addChild(tail)
        tail.run(loop(.rotate(toAngle: 0.25, duration: beat * 2), .rotate(toAngle: -0.15, duration: beat * 2)))

        for x: CGFloat in [-34, 12] {
            _ = shape(box(x, -5, 22, 55, 9), dark, z: 1, in: cat)
        }
        _ = shape(box(-38, 40, 76, 80, 26), UIColor(red: 0.16, green: 0.16, blue: 0.24, alpha: 1), z: 2, in: cat)

        head.position = CGPoint(x: 0, y: 140)
        head.zPosition = 3
        cat.addChild(head)
        for side: CGFloat in [-1, 1] {
            _ = shape(triangle(CGPoint(x: side * 45, y: 8), CGPoint(x: side * 40, y: 58), CGPoint(x: side * 8, y: 34)), fur, z: 0, in: head)
        }
        _ = shape(oval(0, 0, 98, 84), fur, z: 1, in: head)
        for side: CGFloat in [-1, 1] {
            _ = shape(oval(side * 19, 2, 15, 19), dark, z: 2, in: head)
            _ = shape(oval(side * 16, 7, 5, 6), .white, z: 3, in: head)
            let brow = shape(box(-14, -2, 28, 4, 2), dark, z: 3, in: head)
            brow.position = CGPoint(x: side * 20, y: 19)
            brow.zRotation = -side * 0.3
        }
        _ = shape(triangle(CGPoint(x: -6, y: -13), CGPoint(x: 6, y: -13), CGPoint(x: 0, y: -20)), .systemPink, z: 2, in: head)
        let tear = shape(oval(0, 0, 7, 11), .systemTeal, z: 4, in: head)
        tear.position = CGPoint(x: 24, y: -12)
        tear.run(.repeatForever(.sequence([
            .moveBy(x: 0, y: -40, duration: beat * 3),
            .fadeOut(withDuration: 0.1),
            .moveBy(x: 0, y: 40, duration: 0),
            .fadeIn(withDuration: beat)
        ])))
        head.run(loop(.rotate(toAngle: 0.18, duration: beat), .rotate(toAngle: -0.18, duration: beat)))

        let guitar = SKNode()
        guitar.position = CGPoint(x: 0, y: 65)
        guitar.zRotation = 0.35
        guitar.zPosition = 4
        cat.addChild(guitar)
        _ = shape(box(10, -7, 100, 14), UIColor.brown, z: 0, in: guitar)
        _ = shape(box(105, -12, 26, 24), .systemRed, z: 0, in: guitar)
        _ = shape(oval(-8, 0, 68, 52), .systemRed, z: 1, in: guitar)
        _ = shape(box(-20, -10, 24, 20), .white, z: 2, in: guitar)

        arm.position = CGPoint(x: -28, y: 105)
        arm.zPosition = 6
        cat.addChild(arm)
        _ = shape(box(-8, -46, 16, 52, 8), fur, z: 0, in: arm)
        arm.run(loop(.rotate(toAngle: 0.5, duration: beat / 2), .rotate(toAngle: 0.1, duration: beat / 2)))

        cat.run(loop(.moveBy(x: 14, y: 0, duration: beat * 2), .moveBy(x: -14, y: 0, duration: beat * 2)))
    }

    /// Called on each correct note.
    func cheer() {
        for beam in beams {
            beam.removeAction(forKey: "flash")
            beam.alpha = 1
            beam.run(.fadeAlpha(to: 0.6, duration: 0.3), withKey: "flash")
        }
        cat.run(.sequence([.scaleY(to: cat.xScale * 1.07, duration: 0.07),
                           .scaleY(to: cat.xScale, duration: 0.15)]))
    }

    /// Called on each missed note.
    func wince() {
        for beam in beams {
            beam.removeAction(forKey: "flash")
            beam.alpha = 0.15
            beam.run(.fadeAlpha(to: 0.6, duration: 1.2), withKey: "flash")
        }
    }
}
