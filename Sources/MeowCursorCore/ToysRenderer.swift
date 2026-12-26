import Foundation
import CoreGraphics

/// Flat sticker toys with the cat's white edge. Coordinates assume top-left origin (+Y down).
public enum ToysRenderer {
    private static let ink = CGColor(red: 43/255, green: 29/255, blue: 22/255, alpha: 1)

    private static func rgb(_ hex: Int, alpha: CGFloat = 1) -> CGColor {
        CGColor(red: CGFloat((hex >> 16) & 255) / 255, green: CGFloat((hex >> 8) & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alpha)
    }

    private static func strokePath(_ ctx: CGContext, _ path: CGPath, color: CGColor, width: CGFloat) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setStrokeColor(color)
        ctx.setLineWidth(max(1, width))
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func fillPath(_ ctx: CGContext, _ path: CGPath, hex: Int) {
        ctx.saveGState()
        ctx.addPath(path)
        ctx.setFillColor(rgb(hex))
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func edge(_ ctx: CGContext, _ path: CGPath, u: CGFloat) {
        strokePath(ctx, path, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1), width: 0.062 * u)
    }

    private static func shadow(_ ctx: CGContext, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat) {
        ctx.saveGState()
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 17.0 / 255.0))
        for i in 0..<4 {
            let k = 1 + CGFloat(i) * 0.09
            ctx.fillEllipse(in: CGRect(x: x - w * k / 2, y: y - h * k / 2, width: w * k, height: h * k))
        }
        ctx.restoreGState()
    }

    private static func ellipsePath(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2), transform: nil)
    }

    private static func polyPath(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        guard let first = pts.first else { return p }
        p.move(to: CGPoint(x: first.0, y: first.1))
        for pt in pts.dropFirst() { p.addLine(to: CGPoint(x: pt.0, y: pt.1)) }
        p.closeSubpath()
        return p
    }

    /// front: the half that covers the cat (box walls); false: everything behind her.
    public static func draw(_ ctx: CGContext, toy: ToyKind, x: CGFloat, y: CGFloat, u: CGFloat, turn: Double, front: Bool, left: Bool = false) {
        ctx.setShouldAntialias(true)
        if toy == .box { drawBox(ctx, x: x, y: y, u: u, front: front); return }
        if toy == .cushion { if !front { drawCushion(ctx, x: x, y: y, u: u) }; return }
        if front { return }
        switch toy {
        case .yarn: drawYarn(ctx, x: x, y: y, u: u, turn: turn)
        case .mouse: drawMouse(ctx, x: x, y: y, u: u, turn: turn, left: left)
        case .butterfly: drawButterfly(ctx, x: x, y: y, u: u, turn: turn)
        default: break
        }
    }

    private static func drawYarn(_ ctx: CGContext, x: CGFloat, y: CGFloat, u: CGFloat, turn: Double) {
        let r = 0.165 * u, cy = y - r * 0.92
        shadow(ctx, x: x + 0.07 * u, y: y, w: 0.38 * u, h: 0.13 * u)
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: x + r * 0.3, y: y - 0.01 * u))
        tail.addCurve(
            to: CGPoint(x: x + r * 2.7, y: y + 0.02 * u),
            control1: CGPoint(x: x + r * 1.5, y: y + 0.07 * u),
            control2: CGPoint(x: x + r * 1.7, y: y - 0.06 * u)
        )
        strokePath(ctx, tail, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1), width: 0.085 * u)
        strokePath(ctx, tail, color: rgb(0xE2AB2F), width: 0.026 * u)

        let ball = ellipsePath(x, cy, r, r)
        edge(ctx, ball, u: u)
        fillPath(ctx, ball, hex: 0xE2AB2F)

        ctx.saveGState()
        ctx.addPath(ball)
        ctx.clip()
        ctx.translateBy(x: x, y: cy)
        ctx.rotate(by: CGFloat(turn) - 25 * .pi / 180)
        ctx.setStrokeColor(CGColor(red: 178/255, green: 124/255, blue: 24/255, alpha: 1))
        ctx.setLineWidth(max(1, 0.013 * u))
        ctx.setLineCap(.round)
        for b in 0..<3 {
            ctx.saveGState()
            ctx.rotate(by: CGFloat(b) * 118 * .pi / 180)
            for i in 0..<4 {
                let rect = CGRect(x: -r * 1.5, y: -r * (0.05 + CGFloat(i) * 0.26), width: r * 3.0, height: r * 2.2)
                let arc = CGMutablePath()
                let rx = rect.width / 2, ry = rect.height / 2
                let cx = rect.midX, cyArc = rect.midY
                let startDeg: CGFloat = 200 * .pi / 180
                let sweepDeg: CGFloat = 140 * .pi / 180
                let steps = 16
                for k in 0...steps {
                    let ang = startDeg + sweepDeg * CGFloat(k) / CGFloat(steps)
                    let pt = CGPoint(x: cx + cos(ang) * rx, y: cyArc + sin(ang) * ry)
                    if k == 0 { arc.move(to: pt) } else { arc.addLine(to: pt) }
                }
                ctx.addPath(arc)
                ctx.strokePath()
            }
            ctx.restoreGState()
        }
        ctx.restoreGState()
    }

    private static func drawMouse(_ ctx: CGContext, x: CGFloat, y: CGFloat, u: CGFloat, turn: Double, left: Bool) {
        shadow(ctx, x: x + 0.05 * u, y: y, w: 0.46 * u, h: 0.12 * u)
        ctx.saveGState()
        ctx.translateBy(x: x, y: y + CGFloat(abs(sin(turn * 6))) * -0.012 * u)
        if !left { ctx.scaleBy(x: -1, y: 1) }

        let w = CGFloat(sin(turn * 9)) * 0.05 * u
        let tail = CGMutablePath()
        tail.move(to: CGPoint(x: 0.17 * u, y: -0.04 * u))
        tail.addCurve(to: CGPoint(x: 0.40 * u, y: -0.12 * u + w), control1: CGPoint(x: 0.28 * u, y: -0.02 * u), control2: CGPoint(x: 0.28 * u, y: -0.17 * u + w))

        let body = CGMutablePath()
        body.move(to: CGPoint(x: -0.235 * u, y: -0.045 * u))
        body.addCurve(to: CGPoint(x: 0.195 * u, y: -0.055 * u), control1: CGPoint(x: -0.14 * u, y: -0.20 * u), control2: CGPoint(x: 0.16 * u, y: -0.26 * u))
        body.addCurve(to: CGPoint(x: -0.235 * u, y: -0.045 * u), control1: CGPoint(x: 0.20 * u, y: 0.012 * u), control2: CGPoint(x: -0.17 * u, y: 0.012 * u))
        body.closeSubpath()

        let ear = ellipsePath(-0.075 * u, -0.165 * u, 0.052 * u, 0.056 * u)
        let inner = ellipsePath(-0.072 * u, -0.160 * u, 0.028 * u, 0.032 * u)

        strokePath(ctx, tail, color: CGColor(red: 1, green: 1, blue: 1, alpha: 1), width: 0.085 * u)
        edge(ctx, body, u: u)
        edge(ctx, ear, u: u)
        strokePath(ctx, tail, color: CGColor(red: 236/255, green: 136/255, blue: 150/255, alpha: 1), width: 0.024 * u)
        fillPath(ctx, body, hex: 0xAEB6C2)
        fillPath(ctx, ear, hex: 0x8E97A6)
        fillPath(ctx, inner, hex: 0xF0A9B4)

        ctx.setFillColor(ink)
        ctx.fillEllipse(in: CGRect(x: -0.165 * u, y: -0.105 * u, width: 0.028 * u, height: 0.030 * u))
        ctx.setFillColor(CGColor(red: 236/255, green: 104/255, blue: 124/255, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: -0.252 * u, y: -0.066 * u, width: 0.036 * u, height: 0.034 * u))
        ctx.restoreGState()
    }

    private static func drawButterfly(_ ctx: CGContext, x: CGFloat, y: CGFloat, u: CGFloat, turn: Double) {
        let up = (0.62 + 0.05 * CGFloat(sin(turn * 2))) * u
        let f = 0.35 + 0.65 * CGFloat(abs(cos(turn * 7)))
        shadow(ctx, x: x, y: y, w: 0.20 * u * f, h: 0.06 * u)
        ctx.saveGState()
        ctx.translateBy(x: x, y: y - up)
        ctx.rotate(by: 14 * .pi / 180)
        for pass in 0..<2 {
            for k in [-1 as CGFloat, 1 as CGFloat] {
                let a = ellipsePath(k * 0.088 * u * f, -0.045 * u, 0.082 * u * f, 0.078 * u)
                let b = ellipsePath(k * 0.066 * u * f, 0.062 * u, 0.056 * u * f, 0.056 * u)
                if pass == 0 {
                    edge(ctx, a, u: u); edge(ctx, b, u: u)
                } else {
                    fillPath(ctx, a, hex: 0x6FB4EA); fillPath(ctx, b, hex: 0x9CD0F5)
                    let d = ellipsePath(k * 0.100 * u * f, -0.052 * u, 0.032 * u * f, 0.032 * u)
                    fillPath(ctx, d, hex: 0xFFF3CF)
                }
            }
        }
        let bodyLine = CGMutablePath()
        bodyLine.move(to: CGPoint(x: 0, y: -0.06 * u))
        bodyLine.addLine(to: CGPoint(x: 0, y: 0.075 * u))
        strokePath(ctx, bodyLine, color: ink, width: 0.026 * u)

        let ant = CGMutablePath()
        ant.move(to: CGPoint(x: 0, y: -0.07 * u)); ant.addLine(to: CGPoint(x: -0.035 * u, y: -0.13 * u))
        ant.move(to: CGPoint(x: 0, y: -0.07 * u)); ant.addLine(to: CGPoint(x: 0.035 * u, y: -0.13 * u))
        strokePath(ctx, ant, color: ink, width: 0.010 * u)
        ctx.restoreGState()
    }

    private static func drawBox(_ ctx: CGContext, x: CGFloat, y: CGFloat, u: CGFloat, front: Bool) {
        let w = 0.43 * u, t = y - 0.36 * u, b = y + 0.12 * u, back = y - 0.53 * u, i = 0.055 * u
        if !front {
            shadow(ctx, x: x + 0.10 * u, y: b - 0.02 * u, w: 1.02 * u, h: 0.20 * u)
            let hole = polyPath([(x - w, t), (x - w + i, back), (x + w - i, back), (x + w, t)])
            let flap = polyPath([(x - w + i, back), (x + w - i, back), (x + w - i * 2.4, back - 0.13 * u), (x - w + i * 2.4, back - 0.13 * u)])
            edge(ctx, hole, u: u); edge(ctx, flap, u: u)
            fillPath(ctx, hole, hex: 0x8E6238); fillPath(ctx, flap, hex: 0xC9955A)
            return
        }
        let wall = polyPath([(x - w, t), (x + w, t), (x + w - 0.025 * u, b), (x - w + 0.025 * u, b)])
        let fl = polyPath([(x - w, t), (x - 0.02 * u, t), (x - 0.06 * u, t + 0.13 * u), (x - w - 0.05 * u, t + 0.12 * u)])
        let fr = polyPath([(x + 0.02 * u, t), (x + w, t), (x + w + 0.05 * u, t + 0.12 * u), (x + 0.06 * u, t + 0.13 * u)])

        // Exclude top opening from white outline
        ctx.saveGState()
        let clipPath = CGMutablePath()
        clipPath.addRect(CGRect(x: x - 10 * u, y: y - 10 * u, width: 20 * u, height: 20 * u))
        clipPath.addRect(CGRect(x: x - w + 0.02 * u, y: y - 2 * u, width: 2 * w - 0.04 * u, height: t - y + 2 * u))
        ctx.addPath(clipPath)
        ctx.clip(using: .evenOdd)
        edge(ctx, wall, u: u); edge(ctx, fl, u: u); edge(ctx, fr, u: u)
        ctx.restoreGState()

        fillPath(ctx, wall, hex: 0xD9A566); fillPath(ctx, fl, hex: 0xE9BD84); fillPath(ctx, fr, hex: 0xE9BD84)
        let crease = CGMutablePath()
        crease.move(to: CGPoint(x: x - w, y: t)); crease.addLine(to: CGPoint(x: x + w, y: t))
        strokePath(ctx, crease, color: CGColor(red: 176/255, green: 126/255, blue: 70/255, alpha: 1), width: 0.012 * u)

        let r = 0.036 * u, cy = y + 0.035 * u
        ctx.setFillColor(CGColor(red: 150/255, green: 100/255, blue: 50/255, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: x - r * 1.25, y: cy - r * 0.5, width: r * 2.5, height: r * 2))
        for k in -1...1 {
            ctx.fillEllipse(in: CGRect(x: x + CGFloat(k) * r * 1.25 - r * 0.5, y: cy - r * (k == 0 ? 2.0 : 1.6), width: r, height: r * 1.25))
        }
    }

    private static func drawCushion(_ ctx: CGContext, x: CGFloat, y: CGFloat, u: CGFloat) {
        shadow(ctx, x: x + 0.07 * u, y: y + 0.07 * u, w: 1.18 * u, h: 0.42 * u)
        let rim = ellipsePath(x, y - 0.01 * u, 0.55 * u, 0.235 * u)
        let side = ellipsePath(x, y + 0.035 * u, 0.55 * u, 0.235 * u)
        let bed = ellipsePath(x, y - 0.03 * u, 0.43 * u, 0.155 * u)
        edge(ctx, side, u: u); edge(ctx, rim, u: u)
        fillPath(ctx, side, hex: 0xC25B63); fillPath(ctx, rim, hex: 0xE58088); fillPath(ctx, bed, hex: 0xFBE9DC)
    }
}
