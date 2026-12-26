import Foundation
import AppKit
import CoreGraphics
import Darwin

/// Renders the glowing red laser dot as a click-through floating overlay tracking the cursor on macOS.
/// When enabled, hides the system arrow cursor so only the pure red laser dot is visible,
/// and restores the normal arrow automatically whenever disabled, hidden, or quitting.
public final class LaserPointer {
    private var window: NSPanel?
    private var imageView: NSImageView?
    private var enabled = false
    private var backgroundCursorUnlocked = false
    private var hideDepth = 0
    private let dotSize: CGFloat = 34

    public init() {}

    deinit {
        restoreSystemCursor()
    }

    public func setEnabled(_ on: Bool) {
        if on == enabled { return }
        enabled = on
        if on {
            ensureWindow()
            window?.orderFrontRegardless()
            hideSystemCursor()
        } else {
            restoreSystemCursor()
            window?.orderOut(nil)
        }
    }

    public func updatePosition(cocoaPoint: NSPoint) {
        guard enabled, let win = window else { return }
        let origin = NSPoint(x: cocoaPoint.x - dotSize / 2, y: cocoaPoint.y - dotSize / 2)
        win.setFrameOrigin(origin)
        // Re-hide if macOS temporarily unhides the cursor on app/space switches
        if CGCursorIsVisible() != 0 {
            hideSystemCursor()
        }
    }

    public func close() {
        enabled = false
        restoreSystemCursor()
        window?.orderOut(nil)
        window?.close()
        window = nil
    }

    private func unlockBackgroundCursorControl() {
        if backgroundCursorUnlocked { return }
        backgroundCursorUnlocked = true

        // RTLD_DEFAULT on Darwin is ((void *) -2)
        let rtldDefault = UnsafeMutableRawPointer(bitPattern: -2)
        typealias MainConnFn = @convention(c) () -> Int32
        typealias SetPropFn = @convention(c) (Int32, Int32, UnsafeRawPointer, UnsafeRawPointer) -> Int32

        let connSym = dlsym(rtldDefault, "CGSMainConnectionID") ?? dlsym(rtldDefault, "_CGSDefaultConnection")
        let propSym = dlsym(rtldDefault, "CGSSetConnectionProperty")
        guard let connSym, let propSym else { return }

        let getConn = unsafeBitCast(connSym, to: MainConnFn.self)
        let setProp = unsafeBitCast(propSym, to: SetPropFn.self)
        let cid = getConn()
        if cid != 0, let flag = kCFBooleanTrue {
            let key = Unmanaged.passUnretained("SetsCursorInBackground" as CFString).toOpaque()
            let val = Unmanaged.passUnretained(flag).toOpaque()
            _ = setProp(cid, cid, key, val)
        }
    }

    private func hideSystemCursor() {
        unlockBackgroundCursorControl()
        if CGDisplayHideCursor(CGMainDisplayID()) == .success {
            hideDepth += 1
        }
    }

    private func restoreSystemCursor() {
        while hideDepth > 0 {
            _ = CGDisplayShowCursor(CGMainDisplayID())
            hideDepth -= 1
        }
        if CGCursorIsVisible() == 0 {
            _ = CGDisplayShowCursor(CGMainDisplayID())
        }
    }

    private func ensureWindow() {
        if window != nil { return }
        let rect = NSRect(x: 0, y: 0, width: dotSize, height: dotSize)
        let w = NSPanel(
            contentRect: rect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        w.isFloatingPanel = true
        w.becomesKeyOnlyIfNeeded = true
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.ignoresMouseEvents = true
        w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.cursorWindow)))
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
