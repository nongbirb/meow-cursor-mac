import Foundation
import AppKit
import CoreGraphics
import QuartzCore
import Carbon

/// Shared offscreen bitmap composer for drawing the cat, box occlusion, FX, and Ditto poof.
public enum SceneComposer {
    public static func makeContext(width: Int, height: Int) -> CGContext? {
        let cs = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)
        guard let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: cs, bitmapInfo: bitmapInfo.rawValue) else {
            return nil
        }
        // Flip into top-left origin (+Y down)
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)
        return ctx
    }

    public static func drawTopDownImage(_ ctx: CGContext, image: CGImage, x: CGFloat, y: CGFloat) {
        let w = CGFloat(image.width), h = CGFloat(image.height)
        ctx.saveGState()
        ctx.translateBy(x: x, y: y + h)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        ctx.restoreGState()
    }

    public static func boxed(_ b: Brain) -> Bool {
        b.inBox && b.toy != nil && b.toy!.kind == .box
    }

    public static func drawCat(
        ctx: CGContext, studio: MetalStudio, motion: Motion, coat: Coat, brain: Brain,
        x: Double, y: Double, u: Float, dittoFace: Bool = false, poof: Float = 0
    ) {
        var ox: CGFloat = 0, oy: CGFloat = 0
        let isBoxed = boxed(brain)
        let cy = y + brain.sink * Double(u)
        let ix = floor(x), iy = floor(cy)
        if isBoxed, let toy = brain.toy {
            ox = CGFloat(toy.x - brain.x)
            oy = CGFloat(toy.y - brain.y)
            if brain.sink > 0 {
                ctx.saveGState()
                ctx.clip(to: CGRect(x: CGFloat(x) - 4 * CGFloat(u), y: CGFloat(y) - 6 * CGFloat(u), width: 8 * CGFloat(u), height: 6 * CGFloat(u) + oy))
            }
        }
        if let pic = studio.draw(motion: motion, coat: coat, unit: u, fx: x - ix, fy: cy - iy, dittoFace: dittoFace) {
            drawTopDownImage(ctx, image: pic, x: CGFloat(ix) - CGFloat(studio.ax), y: CGFloat(iy) - CGFloat(studio.ay))
        }
        if isBoxed {
            if brain.sink > 0 { ctx.restoreGState() }
            ToysRenderer.draw(ctx, toy: .box, x: CGFloat(x) + ox, y: CGFloat(y) + oy, u: CGFloat(u), turn: 0, front: true)
        }
        if FxRenderer.has(brain.name) {
            FxRenderer.draw(ctx, anim: brain.name, t: brain.t, frames: brain.length, cat: motion, clock: brain.clock, x: CGFloat(x), y: CGFloat(y), u: CGFloat(u))
        }
        if poof > 0 && poof < 1 {
            FxRenderer.drawPoof(ctx, p: poof, x: CGFloat(x), y: CGFloat(y), u: CGFloat(u))
        }
    }

    public static func drawToy(ctx: CGContext, toy t: ToyState, x: CGFloat, y: CGFloat, u: Float) {
        let q = t.pop
        let pop = t.leaving ? q : (1 + 2.7 * pow(q - 1, 3) + 1.7 * pow(q - 1, 2))
        if pop > 0.05 {
            for half in 0..<2 {
                ToysRenderer.draw(ctx, toy: t.kind, x: x, y: y, u: CGFloat(Double(u) * pop), turn: t.turn, front: half == 1, left: t.facesLeft)
            }
        }
    }
}

/// Interactive view for the toy window (allows grabbing and throwing the yarn ball).
private final class ToyContentView: NSView {
    var onGrab: (() -> Void)?
    var onDrop: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.contentsGravity = .resize
    }

    required init?(coder: NSCoder) { fatalError() }

    override func mouseDown(with event: NSEvent) {
        onGrab?()
    }

    override func mouseUp(with event: NSEvent) {
        onDrop?()
    }
}

/// Transparent click-through floating panel helper (never steals keyboard focus).
private final class FloatingLayer {
    let window: NSPanel
    let contentView: NSView
    let toyView: ToyContentView?
    var ax: Int = 0
    var ay: Int = 0
    var widthPt: Int = 0
    var heightPt: Int = 0
    var shown: Bool = false

    init(interactive: Bool, level: NSWindow.Level) {
        let w = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 10, height: 10),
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
        w.level = level
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        if interactive {
            let tv = ToyContentView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
            w.contentView = tv
            self.toyView = tv
            self.contentView = tv
        } else {
            let v = NSView(frame: NSRect(x: 0, y: 0, width: 10, height: 10))
            v.wantsLayer = true
            v.layer?.contentsGravity = .resize
            w.contentView = v
            self.toyView = nil
            self.contentView = v
        }
        self.window = w
    }

    func fit(side: Int, up: Int, down: Int) -> Bool {
        let nw = side * 2, nh = up + down
        if widthPt == nw && heightPt == nh { return false }
        widthPt = nw; heightPt = nh; ax = side; ay = up
        window.setContentSize(NSSize(width: nw, height: nh))
        return true
    }

    func put(x: Double, y: Double, primaryMaxY: CGFloat, image: CGImage?) {
        let nx = floor(x) - Double(ax)
        let ny = floor(y) - Double(ay)
        let cocoaY = Double(primaryMaxY) - (ny + Double(heightPt))
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if let img = image {
            contentView.layer?.contents = img
        }
        window.setFrameOrigin(NSPoint(x: nx, y: cocoaY))
        CATransaction.commit()
        if !shown {
            window.orderFrontRegardless()
            shown = true
        }
    }

    func hide() {
        if shown {
            window.orderOut(nil)
            shown = false
        }
    }

    func close() {
        hide()
        window.close()
    }
}

/// Manages the desktop cat & toy overlay windows, global input listeners, hotkey, audio, and 60fps loop.
public final class OverlayController {
    private let cast: [String: Body]
    private var body: Body
    private let motion: Motion
    public let brain: Brain
    private let studio: MetalStudio
    private let voice: Voice
    private let volume = VolumeWatch()
    private let laser = LaserPointer()

    private let catLayer: FloatingLayer
    private let toyLayer: FloatingLayer

    private var settings: AppSettings
    private var timer: Timer?
    private var activityToken: NSObjectProtocol?
    private var monitors: [Any] = []
    private var hotKeyRef: EventHotKeyRef?
    private var hotKeyHandler: EventHandlerRef?

    private var lastTime: CFTimeInterval = CACurrentMediaTime()
    private var dt: Double = 0.016
    private var checkFullscreenAt: Double = 0
    private var checkingFullscreen: Bool = false
    private var isFullscreen: Bool = false
    private var isCovered: Bool = false
    private var placed: Bool = false
    private var lastToyLook: Double = -1

    private var ldown = false, rdown = false, mdown = false, lheld = false
    private var wheel = 0
    private var grabbed = false, dropped = false
    private var wishes: [String] = []

    // Ditto transform state
    private var dittoForm = "ditto"
    private var dittoNext: Double = -1
    private var poofAt: Double = -9

    public var onToggleRequested: (() -> Void)?

    public init(cast: [String: Body], settings: AppSettings, studio: MetalStudio, voice: Voice) {
        self.cast = cast
        self.settings = settings
        self.studio = studio
        self.voice = voice
        self.body = cast[settings.character] ?? cast["cat"]!
        self.motion = Motion(body: self.body)
        self.brain = Brain(clips: self.body.clips)

        let catLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 2)
        let toyLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.statusWindow)) + 1)
        self.catLayer = FloatingLayer(interactive: false, level: catLevel)
        self.toyLayer = FloatingLayer(interactive: true, level: toyLevel)

        self.toyLayer.toyView?.onGrab = { [weak self] in self?.grabbed = true }
        self.toyLayer.toyView?.onDrop = { [weak self] in self?.dropped = true }
    }

    public func apply(_ newSettings: AppSettings) {
        settings = newSettings
    }

    public func ask(_ what: String) {
        wishes.append(what)
    }

    public func start() {
        // Prevent macOS App Nap & timer coalescing so the desktop pet stays locked at smooth 60fps
        activityToken = ProcessInfo.processInfo.beginActivity(
            options: [.userInteractive, .latencyCritical],
            reason: "Smooth 60fps desktop pet animation"
        )
        volume.start()
        installInputMonitors()
        registerHotKey()
        lastTime = CACurrentMediaTime()
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        t.tolerance = 0
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
        if let tok = activityToken {
            ProcessInfo.processInfo.endActivity(tok)
            activityToken = nil
        }
        for m in monitors { NSEvent.removeMonitor(m) }
        monitors.removeAll()
        if let hk = hotKeyRef { UnregisterEventHotKey(hk); hotKeyRef = nil }
        if let hh = hotKeyHandler { RemoveEventHandler(hh); hotKeyHandler = nil }
        volume.stop()
        voice.stop()
        laser.close()
        catLayer.close()
        toyLayer.close()
    }

    private func installInputMonitors() {
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .leftMouseUp, .rightMouseDown, .otherMouseDown, .scrollWheel]
        if let m = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] ev in
            self?.handleEvent(ev)
        }) { monitors.append(m) }
        if let m = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] ev in
            self?.handleEvent(ev)
            return ev
        }) { monitors.append(m) }
    }

    private func handleEvent(_ ev: NSEvent) {
        switch ev.type {
        case .leftMouseDown:
            ldown = true; lheld = true
        case .leftMouseUp:
            lheld = false
            if brain.toy?.held == true { dropped = true }
        case .rightMouseDown:
            rdown = true
        case .otherMouseDown:
            if ev.buttonNumber == 2 { mdown = true }
        case .scrollWheel:
            wheel += Int(ev.scrollingDeltaY * 12)
        default:
            break
        }
    }

    private func registerHotKey() {
        // Control + Option + M
        var hotKeyID = EventHotKeyID(signature: 0x4D454F57, id: 1) // 'MEOW'
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            guard let ptr = userData else { return noErr }
            let ctrl = Unmanaged<OverlayController>.fromOpaque(ptr).takeUnretainedValue()
            DispatchQueue.main.async { ctrl.onToggleRequested?() }
            return noErr
        }, 1, &eventType, selfPtr, &hotKeyHandler)
        RegisterEventHotKey(UInt32(kVK_ANSI_M), UInt32(controlKey | optionKey), hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    private func tick() {
        let now = CACurrentMediaTime()
        if now > checkFullscreenAt && !checkingFullscreen {
            checkFullscreenAt = now + 0.75
            checkingFullscreen = true
            let frontPID = NSWorkspace.shared.frontmostApplication?.processIdentifier ?? 0
            let myPID = ProcessInfo.processInfo.processIdentifier
            let screenSizes = NSScreen.screens.map { ($0.frame.width, $0.frame.height) }
            DispatchQueue.global(qos: .utility).async { [weak self] in
                let fs = Self.detectFullscreen(frontPID: frontPID, myPID: myPID, screenSizes: screenSizes)
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.isFullscreen = fs
                    self.isCovered = self.settings.hideFullscreen && fs
                    self.checkingFullscreen = false
                }
            }
        }

        let show = settings.enabled && !isCovered
        laser.setEnabled(show && settings.laser)
        voice.character = settings.character
        voice.level = (show && settings.sound && !isFullscreen) ? settings.volume : 0

        let mouseCocoa = NSEvent.mouseLocation
        if show && settings.laser {
            laser.updatePosition(cocoaPoint: mouseCocoa)
        }

        guard show else {
            wishes.removeAll()
            catLayer.hide()
            toyLayer.hide()
            voice.purr(false)
            ldown = false; rdown = false; mdown = false; wheel = 0
            lastTime = now
            return
        }

        let primaryMaxY = NSScreen.screens.first?.frame.maxY ?? 1080
        let mouseX = Double(mouseCocoa.x)
        let mouseY = Double(primaryMaxY - mouseCocoa.y)

        // Find screen the cat (or mouse initially) is on
        let probeCocoa = placed
            ? NSPoint(x: brain.x, y: Double(primaryMaxY) - (brain.y - Double(settings.size) / 2))
            : mouseCocoa
        let screen = NSScreen.screens.first { $0.frame.contains(probeCocoa) } ?? NSScreen.main ?? NSScreen.screens.first
        placed = true
        let scale = Double(screen?.backingScaleFactor ?? 2.0)
        let vis = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)

        var senses = Senses()
        senses.x = mouseX
        senses.y = mouseY
        senses.height = Double(settings.size)
        senses.dpi = 1.0 // coordinates in macOS points
        senses.left = Double(vis.minX)
        senses.right = Double(vis.maxX)
        senses.top = Double(primaryMaxY - vis.maxY)
        senses.bottom = Double(primaryMaxY - vis.minY)
        senses.toys = settings.toys
        senses.typing = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown) < 0.25
        senses.leftDown = ldown && !grabbed
        senses.rightDown = rdown
        senses.middleDown = mdown
        senses.leftHeld = lheld
        senses.wheel = wheel
        senses.volume = volume.takeChange()
        ldown = false; rdown = false; mdown = false; wheel = 0

        if !wishes.isEmpty {
            let wish = wishes.removeFirst()
            if wish == "transform" && settings.character == "ditto" {
                dittoTransform(now: now, manual: true)
            } else if wish == "revert" && settings.character == "ditto" {
                if dittoForm != "ditto" { dittoForm = "ditto"; poofAt = now }
                dittoNext = now + Double.random(in: 22...40)
            } else if wish.hasPrefix("ditto:") && settings.character == "ditto" {
                let tgt = String(wish.dropFirst(6))
                if tgt == "ditto" || settings.dittoForms.contains(tgt) {
                    if dittoForm != tgt { dittoForm = tgt; poofAt = now }
                    dittoNext = now + Double.random(in: 26...46)
                }
            } else {
                brain.ask(wish)
            }
        }
        if grabbed { brain.hold(true); grabbed = false }
        if dropped { brain.hold(false); dropped = false }

        let rawDt = min(0.1, max(0.001, now - lastTime))
        lastTime = now
        dt += (rawDt - dt) * (abs(rawDt - dt) < 0.3 * dt ? 0.06 : 0.5)

        // Ditto Transform gimmick
        if settings.character != "ditto" {
            dittoForm = "ditto"; dittoNext = -1
        } else {
            if dittoNext < 0 { dittoNext = now + Double.random(in: 12...26) }
            if dittoForm != "ditto" && !settings.dittoForms.contains(dittoForm) {
                dittoTransform(now: now, manual: false)
            } else if dittoForm != "ditto" && (brain.name == "startle" || brain.name == "dizzy") {
                dittoForm = "ditto"; poofAt = now; dittoNext = now + Double.random(in: 18...36)
            } else if now > dittoNext && !settings.dittoForms.isEmpty && !brain.asleep && !brain.inBox && brain.doing != "chase" {
                dittoTransform(now: now, manual: false)
            }
        }

        let activeId = settings.character == "ditto" ? dittoForm : settings.character
        let wantBody = cast[activeId] ?? cast["cat"]!
        if wantBody !== body {
            body = wantBody
            motion.use(body)
            brain.use(body.clips)
        }

        let uPt = Float(Double(settings.size) / Body.standing)
        brain.step(delta: dt, senses: senses)
        motion.step(dt: dt, brain: brain, u: Double(uPt))

        for snd in brain.sounds { voice.play(snd) }
        brain.sounds.removeAll()
        voice.purr(brain.name == "purr")

        drawToy(uPt: uPt, scale: scale, primaryMaxY: primaryMaxY)
        drawCat(activeId: activeId, now: now, uPt: uPt, scale: scale, primaryMaxY: primaryMaxY)
    }

    private func dittoTransform(now: Double, manual: Bool) {
        let pool = CharacterInfo.dittoTargets.filter { settings.dittoForms.contains($0) && $0 != dittoForm }
        var next = "ditto"
        if !pool.isEmpty && (manual || dittoForm == "ditto" || Double.random(in: 0..<1) < 0.72) {
            next = pool.randomElement()!
        } else if settings.dittoForms.isEmpty {
            next = "ditto"
        }
        if next != dittoForm { dittoForm = next; poofAt = now }
        dittoNext = now + Double.random(in: 22...42)
    }

    private func drawCat(activeId: String, now: Double, uPt: Float, scale: Double, primaryMaxY: CGFloat) {
        let sidePt = Int(ceil(1.5 * Double(uPt))) + 3
        let upPt = Int(ceil(1.75 * Double(uPt))) + 3
        let downPt = Int(ceil(0.8 * Double(uPt))) + 3
        _ = catLayer.fit(side: sidePt, up: upPt, down: downPt)

        let pxW = Int(round(Double(catLayer.widthPt) * scale))
        let pxH = Int(round(Double(catLayer.heightPt) * scale))
        let uPx = Float(Double(uPt) * scale)
        guard let ctx = SceneComposer.makeContext(width: pxW, height: pxH) else { return }

        let fx = (brain.x - floor(brain.x)) * scale
        let fy = (brain.y - floor(brain.y)) * scale
        let cx = Double(catLayer.ax) * scale + fx
        let cy = Double(catLayer.ay) * scale + fy
        let dittoFace = settings.character == "ditto" && activeId != "ditto"
        let poof = Float((now - poofAt) / 0.48)

        SceneComposer.drawCat(ctx: ctx, studio: studio, motion: motion, coat: settings.coatFor(activeId), brain: brain, x: cx, y: cy, u: uPx, dittoFace: dittoFace, poof: poof)
        if let cg = ctx.makeImage() {
            catLayer.put(x: brain.x, y: brain.y, primaryMaxY: primaryMaxY, image: cg)
        }
    }

    private func drawToy(uPt: Float, scale: Double, primaryMaxY: CGFloat) {
        guard let t = brain.toy else {
            toyLayer.hide()
            lastToyLook = -1
            return
        }
        let sidePt = Int(ceil(0.85 * Double(uPt)))
        let upPt = Int(ceil(1.05 * Double(uPt)))
        let downPt = Int(ceil(0.45 * Double(uPt)))
        if toyLayer.fit(side: sidePt, up: upPt, down: downPt) { lastToyLook = -1 }

        // Only yarn ball accepts mouse clicks so you can pick it up and throw it
        toyLayer.window.ignoresMouseEvents = !(t.kind == .yarn && !t.leaving)

        let fx = t.x - floor(t.x), fy = t.y - floor(t.y)
        let kindIdx = Double(ToyKind.allCases.firstIndex(of: t.kind) ?? 0)
        let look = t.turn * 50 + t.pop * 1000 + fx * 7 + fy * 11 + (t.facesLeft ? 1e6 : 0) + kindIdx * 1e7
        var img: CGImage? = nil
        if abs(look - lastToyLook) > 0.1 {
            lastToyLook = look
            let pxW = Int(round(Double(toyLayer.widthPt) * scale))
            let pxH = Int(round(Double(toyLayer.heightPt) * scale))
            let uPx = Float(Double(uPt) * scale)
            if let ctx = SceneComposer.makeContext(width: pxW, height: pxH) {
                SceneComposer.drawToy(ctx: ctx, toy: t, x: CGFloat((Double(toyLayer.ax) + fx) * scale), y: CGFloat((Double(toyLayer.ay) + fy) * scale), u: uPx)
                img = ctx.makeImage()
            }
        }
        toyLayer.put(x: t.x, y: t.y, primaryMaxY: primaryMaxY, image: img)
    }

    private static func detectFullscreen(frontPID: pid_t, myPID: pid_t, screenSizes: [(CGFloat, CGFloat)]) -> Bool {
        guard frontPID != 0 && frontPID != myPID else { return false }
        let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        guard let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] else { return false }
        for info in list {
            guard let pid = info[kCGWindowOwnerPID as String] as? pid_t, pid == frontPID,
                  let layer = info[kCGWindowLayer as String] as? Int, layer == 0,
                  let boundsDict = info[kCGWindowBounds as String] as? [String: CGFloat],
                  let w = boundsDict["Width"], let h = boundsDict["Height"] else { continue }
            for (sw, sh) in screenSizes {
                if w >= sw - 2 && h >= sh - 2 {
                    return true
                }
            }
        }
        return false
    }
}
