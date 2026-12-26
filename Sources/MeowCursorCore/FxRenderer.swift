import Foundation
import CoreGraphics
import CoreText
import AppKit

/// Hearts, Zs, stars and little marks. Coordinates assume top-left origin (+Y down).
public enum FxRenderer {
    private static let tau = Double.pi * 2
    private static let ink = CGColor(red: 43/255, green: 29/255, blue: 22/255, alpha: 1)

    public static func has(_ anim: String) -> Bool {
        anim == "purr" || anim == "sleep" || anim == "dizzy" || anim == "load"
            || anim == "both" || anim == "startle" || anim == "sneeze" || anim.hasPrefix("tap")
    }

    public static func draw(_ ctx: CGContext, anim: String, t: Double, frames: Int, cat: Motion, clock: Double, x: CGFloat, y: CGFloat, u: CGFloat) {
        ctx.setShouldAntialias(true)
        let fx = CGFloat(sin(cat.angle)), fy = CGFloat(cos(cat.angle)) * 0.45
        let hx = x + CGFloat(cat.headX) * u
        let hy = y + max(-0.86, CGFloat(cat.headY) - 0.07) * u
        let p = Float(t / Double(max(1, frames)))

        switch anim {
        case "tap_l", "tap_r":
            if p > 0.46 && p < 0.80 {
                ticks(ctx, x: x + fx * 0.36 * u, y: y + fy * 0.36 * u + 0.03 * u, u: u, q: CGFloat((p - 0.46) / 0.34))
            }
        case "both":
            if p > 0.50 && p < 0.82 {
                let q = CGFloat((p - 0.50) / 0.32)
                ticks(ctx, x: x + fx * 0.34 * u, y: y + fy * 0.34 * u + 0.03 * u, u: u * 1.35, q: q)
            }
        case "purr":
            for i in 0..<3 {
                let q = CGFloat((clock * 0.75 + Double(i) / 3.0).truncatingRemainder(dividingBy: 1))
                heart(ctx, x: hx + CGFloat(i - 1) * 0.30 * u + sin(q * 5 + CGFloat(i)) * 0.04 * u, y: hy - (0.30 + q * 0.38) * u, r: 0.075 * u * (0.7 + 0.5 * q), alpha: fade(q))
            }
            for s in [-1 as CGFloat, 1 as CGFloat] {
                for i in 0..<2 {
                    let rx: CGFloat = 0.12 * u, ry: CGFloat = 0.17 * u
                    let cx = x + s * (0.42 + CGFloat(i) * 0.07 + 0.012 * CGFloat(sin(clock * 40))) * u
                    let cy = y - 0.35 * u
                    let arc = CGMutablePath()
                    let start: CGFloat = (s > 0 ? -40 : 140) * .pi / 180
                    let sweep: CGFloat = 80 * .pi / 180
                    for k in 0...12 {
                        let a = start + sweep * CGFloat(k) / 12
                        let pt = CGPoint(x: cx + cos(a) * rx, y: cy + sin(a) * ry)
                        if k == 0 { arc.move(to: pt) } else { arc.addLine(to: pt) }
                    }
                    ctx.saveGState()
                    ctx.addPath(arc)
                    ctx.setStrokeColor(CGColor(red: 90/255, green: 84/255, blue: 80/255, alpha: 120/255))
                    ctx.setLineWidth(max(1, 0.018 * u))
                    ctx.setLineCap(.round)
                    ctx.strokePath()
                    ctx.restoreGState()
                }
            }
        case "sleep":
            for i in 0..<3 {
                let q = CGFloat((clock * 0.33 + Double(i) / 3.0).truncatingRemainder(dividingBy: 1))
                letterZ(ctx, x: hx + (0.18 + q * 0.26 + 0.03 * sin(q * 9)) * u, y: hy + (0.02 - q * 0.52) * u, size: (0.10 + 0.10 * q) * u, alpha: fade(q))
            }
        case "startle":
            if p > 0.10 && p < 0.78 {
                let q = CGFloat(min(1, (p - 0.10) / 0.08))
                let al = CGFloat(p > 0.68 ? (0.78 - p) / 0.10 : 1)
                for i in [-1 as CGFloat, 1 as CGFloat] {
                    let cx = hx + i * 0.06 * u, top = hy - (0.74 + 0.06 * q) * u, h = 0.20 * u * q
                    let tr = CGAffineTransform(translationX: cx, y: top + h)
                        .rotated(by: i * 12 * .pi / 180)
                        .translatedBy(x: -cx, y: -(top + h))
                    let path = CGMutablePath()
                    path.move(to: CGPoint(x: cx - 0.028 * u, y: top), transform: tr)
                    path.addLine(to: CGPoint(x: cx + 0.028 * u, y: top), transform: tr)
                    path.addLine(to: CGPoint(x: cx + 0.012 * u, y: top + h), transform: tr)
                    path.addLine(to: CGPoint(x: cx - 0.012 * u, y: top + h), transform: tr)
                    path.closeSubpath()
                    path.addEllipse(in: CGRect(x: cx - 0.022 * u, y: top + h + 0.02 * u, width: 0.044 * u, height: 0.044 * u), transform: tr)
                    outlined(ctx, path, fill: CGColor(red: 226/255, green: 57/255, blue: 47/255, alpha: 1), strokeWidth: 0.05 * u, alpha: al)
                }
            }
        case "sneeze":
            if p > 0.54 && p < 0.86 {
                let q = CGFloat((p - 0.54) / 0.32)
                for i in 0..<5 {
                    let a = CGFloat(i - 2) * 0.42
                    let r = (0.16 + q * 0.34) * u
                    let z = (0.045 - 0.02 * q) * u
                    let dx = fx * cos(a) - sin(a) * 0.6
                    let dy = fy + sin(a) * 0.35 + 0.12
                    let path = CGPath(ellipseIn: CGRect(x: hx + fx * 0.18 * u + dx * r - z, y: hy + 0.24 * u + dy * r - z, width: z * 2, height: z * 2), transform: nil)
                    outlined(ctx, path, fill: CGColor(red: 150/255, green: 200/255, blue: 236/255, alpha: 1), strokeWidth: 0.035 * u, alpha: 1 - q)
                }
            }
        case "dizzy":
            if p > 0.30 && p < 0.90 {
                let cx = hx, cy = hy - (p < 0.56 ? 0.36 : 0.24) * u
                for i in 0..<4 {
                    let w = clock * 5 + Double(i) * tau / 4
                    star(ctx, x: cx + CGFloat(cos(w)) * 0.27 * u, y: cy + CGFloat(sin(w)) * 0.085 * u, r: 0.062 * u, spin: CGFloat(w))
                }
            }
        case "load":
            for i in 0..<8 {
                let w = Double(i) * tau / 8
                var q = (clock * 1.1 - Double(i) / 8.0).truncatingRemainder(dividingBy: 1)
                if q < 0 { q += 1 }
                let cx = hx + CGFloat(cos(w)) * 0.11 * u
                let cy = hy - 0.52 * u + CGFloat(sin(w)) * 0.11 * u
                let r = 0.028 * u
                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 235/255))
                ctx.fillEllipse(in: CGRect(x: cx - r * 1.5, y: cy - r * 1.5, width: r * 3, height: r * 3))
                ctx.setFillColor(CGColor(red: 226/255, green: 57/255, blue: 47/255, alpha: CGFloat(70 + 185 * (1 - q)) / 255))
                ctx.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
            }
        default:
            break
        }
    }

    private static func fade(_ q: CGFloat) -> CGFloat {
        max(0, min(1, min(q / 0.18, (1 - q) / 0.3)))
    }

    private static func ticks(_ ctx: CGContext, x: CGFloat, y: CGFloat, u: CGFloat, q: CGFloat) {
        let al = max(0, min(1, 1 - q * q))
        for pass in 0..<2 {
            ctx.saveGState()
            ctx.setStrokeColor(pass == 0 ? CGColor(red: 1, green: 1, blue: 1, alpha: al) : CGColor(red: 43/255, green: 29/255, blue: 22/255, alpha: al))
            ctx.setLineWidth(max(1, (pass == 0 ? 0.055 : 0.024) * u))
            ctx.setLineCap(.round)
            for i in 0..<7 {
                let a = Double.pi * (Double(i) / 6.0)
                let c = CGFloat(cos(a)), s = CGFloat(sin(a)) * 0.5
                let r0 = (0.13 + 0.10 * q) * u
                let r1 = r0 + 0.065 * u * (1 - q * 0.5)
                ctx.move(to: CGPoint(x: x + c * r0, y: y + s * r0))
                ctx.addLine(to: CGPoint(x: x + c * r1, y: y + s * r1))
            }
            ctx.strokePath()
            ctx.restoreGState()
        }
    }

    private static func outlined(_ ctx: CGContext, _ path: CGPath, fill: CGColor, strokeWidth: CGFloat, alpha: CGFloat) {
        let al = max(0, min(1, alpha))
        guard al > 0.001 else { return }
        ctx.saveGState()
        ctx.setAlpha(al)
        ctx.addPath(path)
        ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        ctx.setLineWidth(max(1, strokeWidth))
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.addPath(path)
        ctx.setFillColor(fill)
        ctx.fillPath()
        ctx.restoreGState()
    }

    private static func heart(_ ctx: CGContext, x: CGFloat, y: CGFloat, r: CGFloat, alpha: CGFloat) {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x, y: y + r))
        p.addCurve(to: CGPoint(x: x, y: y - r * 0.4), control1: CGPoint(x: x - r * 1.7, y: y - r * 0.1), control2: CGPoint(x: x - r * 0.75, y: y - r * 1.25))
        p.addCurve(to: CGPoint(x: x, y: y + r), control1: CGPoint(x: x + r * 0.75, y: y - r * 1.25), control2: CGPoint(x: x + r * 1.7, y: y - r * 0.1))
        p.closeSubpath()
        outlined(ctx, p, fill: CGColor(red: 236/255, green: 84/255, blue: 96/255, alpha: 1), strokeWidth: r * 0.55, alpha: alpha)
    }

    private static func star(_ ctx: CGContext, x: CGFloat, y: CGFloat, r: CGFloat, spin: CGFloat) {
        let p = CGMutablePath()
        for i in 0..<10 {
            let a = spin + CGFloat(i) * .pi / 5
            let k = (i % 2 == 0) ? r : r * 0.48
            let pt = CGPoint(x: x + cos(a) * k, y: y + sin(a) * k)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        outlined(ctx, p, fill: CGColor(red: 250/255, green: 190/255, blue: 50/255, alpha: 1), strokeWidth: r * 0.5, alpha: 1)
    }

    private static func letterZ(_ ctx: CGContext, x: CGFloat, y: CGFloat, size: CGFloat, alpha: CGFloat) {
        let al = max(0, min(1, alpha))
        guard al > 0.001 else { return }
        let font = CTFontCreateWithName("HelveticaNeue-Bold" as CFString, size * 1.5, nil)
        var glyph = CGGlyph()
        var ch: UniChar = 0x007A // 'z'
        CTFontGetGlyphsForCharacters(font, &ch, &glyph, 1)
        if let gPath = CTFontCreatePathForGlyph(font, glyph, nil) {
            var tr = CGAffineTransform(translationX: x, y: y).scaledBy(x: 1, y: -1)
            if let flipped = gPath.copy(using: &tr) {
                outlined(ctx, flipped, fill: CGColor(red: 92/255, green: 104/255, blue: 140/255, alpha: 1), strokeWidth: size * 0.30, alpha: al)
            }
        }
    }

    /// Organic asymmetric lavender sparkle poof when Ditto transforms!
    public static func drawPoof(_ ctx: CGContext, p: Float, x: CGFloat, y: CGFloat, u: CGFloat) {
        if p <= 0 || p >= 1 { return }
        ctx.setShouldAntialias(true)
        let cx = x, cy = y - 0.46 * u
        let angs: [Float] = [-0.35, 0.52, 1.38, 2.28, 3.10, 4.15, 5.20]
        let lags: [Float] = [0.00, 0.06, 0.02, 0.09, 0.04, 0.08, 0.01]
        let dists: [Float] = [0.56, 0.44, 0.62, 0.48, 0.58, 0.46, 0.52]
        for i in 0..<angs.count {
            let q = max(0, min(1, (p - lags[i]) / (1 - lags[i])))
            if q <= 0 || q >= 1 { continue }
            let easeOut = 1 - (1 - q) * (1 - q) * (1 - q)
            let al = CGFloat(q < 0.2 ? q / 0.2 : (1 - q) / 0.8)
            let r = CGFloat(0.10 + dists[i] * easeOut) * u
            let px = cx + CGFloat(cos(angs[i])) * r
            let py = cy + CGFloat(sin(angs[i])) * r * 0.72
            let sz = CGFloat(0.09 * (1 - 0.55 * easeOut) + 0.03 * sin(q * .pi)) * u
            let path = CGMutablePath()
            if i % 2 == 0 {
                for k in 0..<8 {
                    let a = Double(angs[i]) + Double(q) * 1.4 + Double(k) * Double.pi / 4
                    let rad = (k % 2 == 0 ? 1.35 : 0.34) * sz
                    let pt = CGPoint(x: px + CGFloat(cos(a)) * rad, y: py + CGFloat(sin(a)) * rad)
                    if k == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                }
                path.closeSubpath()
                outlined(ctx, path, fill: CGColor(red: 228/255, green: 178/255, blue: 250/255, alpha: 1), strokeWidth: 0.028 * u, alpha: al)
            } else {
                let dx = CGFloat(cos(angs[i])) * sz, dy = CGFloat(sin(angs[i])) * sz
                path.move(to: CGPoint(x: px - dx, y: py - dy))
                path.addCurve(to: CGPoint(x: px + dx * 1.2, y: py + dy * 1.2), control1: CGPoint(x: px - dy * 0.7, y: py + dx * 0.7), control2: CGPoint(x: px + dy * 0.7, y: py - dx * 0.7))
                path.addCurve(to: CGPoint(x: px - dx, y: py - dy), control1: CGPoint(x: px + dy * 0.3, y: py - dx * 0.3), control2: CGPoint(x: px - dy * 0.3, y: py + dx * 0.3))
                path.closeSubpath()
                outlined(ctx, path, fill: CGColor(red: 182/255, green: 134/255, blue: 232/255, alpha: 1), strokeWidth: 0.030 * u, alpha: al * 0.9)
            }
        }
    }
}
