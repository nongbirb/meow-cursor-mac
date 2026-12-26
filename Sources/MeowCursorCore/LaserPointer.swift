import Foundation
import AppKit
import CoreGraphics

/// Renders the glowing red laser dot as a click-through floating overlay tracking the cursor on macOS.
public final class LaserPointer {
    private var window: NSWindow?
    private var imageView: NSImageView?
    private var enabled = false
    private let dotSize: CGFloat = 34

    public init() {}

    public func setEnabled(_ on: Bool) {
        if on == enabled { return }
        enabled = on
        if on {
            ensureWindow()
            window?.orderFrontRegardless()
        } else {
            window?.orderOut(nil)
        }
    }

    public func updatePosition(cocoaPoint: NSPoint) {
        guard enabled, let win = window else { return }
        let origin = NSPoint(x: cocoaPoint.x - dotSize / 2, y: cocoaPoint.y - dotSize / 2)
        win.setFrameOrigin(origin)
    }

    public func close() {
        enabled = false
        window?.orderOut(nil)
        window?.close()
        window = nil
    }

    private func ensureWindow() {
        if window != nil { return }
        let rect = NSRect(x: 0, y: 0, width: dotSize, height: dotSize)
        let w = NSWindow(contentRect: rect, styleMask: .borderless, backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = true
        w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.cursorWindow)) - 1)
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]

        let iv = NSImageView(frame: NSRect(origin: .zero, size: rect.size))
        iv.image = LaserPointer.drawDotImage(size: Int(dotSize * 2), ring: false)
        iv.imageScaling = .scaleProportionallyUpOrDown
        w.contentView = iv
        self.window = w
        self.imageView = iv
    }

    public static func drawDotImage(size: Int, ring: Bool) -> NSImage {
        let s = CGFloat(size)
        let c = s / 2
        let k = s / 32
        let cs = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)
        guard let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: cs, bitmapInfo: bitmapInfo.rawValue) else {
            return NSImage(size: NSSize(width: size, height: size))
        }
        ctx.setShouldAntialias(true)
        let colors = [
            CGColor(red: 1, green: 30/255, blue: 30/255, alpha: 190/255),
            CGColor(red: 1, green: 30/255, blue: 30/255, alpha: 0)
        ] as CFArray
        if let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0, 1]) {
            ctx.drawRadialGradient(grad, startCenter: CGPoint(x: c, y: c), startRadius: 0, endCenter: CGPoint(x: c, y: c), endRadius: 11 * k, options: [])
        }
        func disc(_ r: CGFloat, _ red: CGFloat, _ green: CGFloat, _ blue: CGFloat) {
            ctx.setFillColor(CGColor(red: red, green: green, blue: blue, alpha: 1))
            ctx.fillEllipse(in: CGRect(x: c - r, y: c - r, width: 2 * r, height: 2 * r))
        }
        disc(4.6 * k, 1, 28/255, 34/255)
        disc(2.1 * k, 1, 214/255, 208/255)
        if ring {
            ctx.setStrokeColor(CGColor(red: 1, green: 28/255, blue: 34/255, alpha: 240/255))
            ctx.setLineWidth(1.8 * k)
            ctx.strokeEllipse(in: CGRect(x: c - 9 * k, y: c - 9 * k, width: 18 * k, height: 18 * k))
        }
        if let cg = ctx.makeImage() {
            return NSImage(cgImage: cg, size: NSSize(width: s / 2, height: s / 2))
        }
        return NSImage(size: NSSize(width: s / 2, height: s / 2))
    }
}
