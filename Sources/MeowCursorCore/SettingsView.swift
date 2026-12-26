import Foundation
import SwiftUI
import AppKit
import QuartzCore
import ServiceManagement

public struct PoseMeta: Identifiable {
    public let id: String
    public let th: String
    public let en: String
    public let hintTh: String
    public let hintEn: String

    public static let all: [PoseMeta] = [
        PoseMeta(id: "idle", th: "ยืนเล่น", en: "Idle", hintTh: "เมื่อเมาส์หยุด", hintEn: "When the mouse stops"),
        PoseMeta(id: "walk", th: "เดิน", en: "Walk", hintTh: "เดินเล่นเอง หรือตามเมาส์ใกล้ๆ", hintEn: "Strolling, or following a mouse that is close"),
        PoseMeta(id: "run", th: "วิ่ง", en: "Run", hintTh: "ไล่ตามเมาส์ หรือคึกขึ้นมาเอง", hintEn: "Chasing the mouse, or a sudden mad dash"),
        PoseMeta(id: "tap_l", th: "แตะซ้าย", en: "Left paw", hintTh: "คลิกซ้ายใกล้ๆ แมว", hintEn: "Left click near her"),
        PoseMeta(id: "tap_r", th: "แตะขวา", en: "Right paw", hintTh: "คลิกขวาใกล้ๆ แมว", hintEn: "Right click near her"),
        PoseMeta(id: "both", th: "ตบสองมือ", en: "Both paws", hintTh: "คลิกปุ่มกลางใกล้ๆ แมว", hintEn: "Middle click near her"),
        PoseMeta(id: "grab", th: "ตะครุบ", en: "Grab", hintTh: "ลากเมาส์ใกล้ๆ แมว หรือเล่นไหมพรม", hintEn: "Dragging near her, or holding a toy"),
        PoseMeta(id: "roll", th: "กลิ้ง", en: "Roll", hintTh: "หมุนล้อเมาส์ใกล้ๆ แมว", hintEn: "Scrolling near her"),
        PoseMeta(id: "meow", th: "ร้องเหมียว", en: "Meow", hintTh: "ทุกๆ สองสามนาที หรือเมื่อปรับเสียงเครื่อง", hintEn: "Every few minutes, or when you change the volume"),
        PoseMeta(id: "purr", th: "คราง", en: "Purr", hintTh: "ส่ายเมาส์เบาๆ ซ้ายขวา", hintEn: "Shaking the mouse gently"),
        PoseMeta(id: "dizzy", th: "หมุนจนล้ม", en: "Spin and fall", hintTh: "เขย่าเมาส์แรงๆ", hintEn: "Shaking the mouse hard"),
        PoseMeta(id: "load", th: "รอโหลด", en: "Loading", hintTh: "เมื่อเครื่องกำลังโหลด", hintEn: "While busy"),
        PoseMeta(id: "groom", th: "เลียขน", en: "Wash", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "scratch", th: "เกาหู", en: "Scratch", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "yawn", th: "หาว", en: "Yawn", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "loaf", th: "นั่งขนมปัง", en: "Loaf", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "stare", th: "จ้องความว่างเปล่า", en: "Stare at nothing", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "stretch", th: "บิดขี้เกียจ", en: "Stretch", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "stalk", th: "ส่ายก้น", en: "Wiggle", hintTh: "ก่อนกระโจนใส่ของเล่นหรือเมาส์", hintEn: "Before pouncing on a toy or your mouse"),
        PoseMeta(id: "pounce", th: "กระโจน", en: "Pounce", hintTh: "ใส่ของเล่นหรือเมาส์", hintEn: "On a toy or your mouse"),
        PoseMeta(id: "leap", th: "กระโดดตะปบ", en: "Leap", hintTh: "ตะปบผีเสื้อ หรือโดดเข้ากล่อง", hintEn: "After the butterfly, or into the box"),
        PoseMeta(id: "tail", th: "ไล่หางตัวเอง", en: "Chase her tail", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "belly", th: "หงายพุง", en: "Show belly", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "startle", th: "ตกใจ", en: "Startled", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "sneeze", th: "จาม", en: "Sneeze", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "sit_loop", th: "นั่ง", en: "Sit", hintTh: "เมื่ออยากทำ", hintEn: "Whenever she likes"),
        PoseMeta(id: "lie_loop", th: "หมอบ", en: "Lie down", hintTh: "ก่อนงีบ", hintEn: "Before a nap"),
        PoseMeta(id: "sleep", th: "หลับ", en: "Sleep", hintTh: "งีบเมื่ออยากงีบ และหลับยาวเมื่อคุณไม่อยู่", hintEn: "Naps when she likes, longer while you are away"),
        PoseMeta(id: "wake", th: "ตื่น", en: "Wake up", hintTh: "หลังงีบ หรือเมื่อเมาส์ขยับ", hintEn: "After a nap, or when the mouse moves"),
        PoseMeta(id: "dance", th: "เต้นอู้อูนานายะฮ่า", en: "U-una-na dance", hintTh: "ท่าเต้นเวลาว่างของอุซางิพร้อมเสียงร้อง", hintEn: "Usagi's chaotic idle dance with voice"),
    ]
}

public struct ToyMeta: Identifiable {
    public let id: String
    public let kind: ToyKind
    public let th: String
    public let en: String

    public static let all: [ToyMeta] = [
        ToyMeta(id: "Yarn", kind: .yarn, th: "ไหมพรม", en: "Yarn ball"),
        ToyMeta(id: "Mouse", kind: .mouse, th: "หนูไขลาน", en: "Toy mouse"),
        ToyMeta(id: "Butterfly", kind: .butterfly, th: "ผีเสื้อ", en: "Butterfly"),
        ToyMeta(id: "Box", kind: .box, th: "กล่อง", en: "Box"),
        ToyMeta(id: "Cushion", kind: .cushion, th: "เบาะ", en: "Cushion"),
    ]
}

public final class SettingsModel: ObservableObject {
    @Published public var settings: AppSettings
    @Published public var selectedTab: Int = 0 // 0 My cat, 1 Behaviour, 2 Poses
    @Published public var previewImage: NSImage?
    @Published public var currentAnim: String = "sit_loop"
    @Published public var currentFrame: Int = 0
    @Published public var totalFrames: Int = 1
    @Published public var playing: Bool = true
    @Published public var speed: Double = 1.0
    @Published public var dir: Int = 7
    @Published public var launchAtLogin: Bool = false
    @Published public var dittoPreview: String = "ditto"

    public let cast: [String: Body]
    public let charThumbs: [String: NSImage]
    public let coatThumbs: [String: NSImage]
    public let toyThumbs: [String: NSImage]
    public let laserThumb: NSImage

    private let studio: MetalStudio
    private var motion: Motion
    private var body: Body
    private var t: Double = 0
    private var clock: Double = 0
    private var angle: Double = -.pi / 4
    private var aim: Double = -.pi / 4
    private var spin: Double = 0
    private var petting: Double = 0
    private var poofAt: Double = -9
    private var lastTick: CFTimeInterval = CACurrentMediaTime()
    private var timer: Timer?

    private let onChanged: (AppSettings) -> Void
    public let onAsk: (String) -> Void

    public init(settings: AppSettings, cast: [String: Body], studio: MetalStudio, onChanged: @escaping (AppSettings) -> Void, onAsk: @escaping (String) -> Void) {
        self.settings = settings
        self.cast = cast
        self.studio = studio
        self.onChanged = onChanged
        self.onAsk = onAsk
        self.body = cast[settings.character] ?? cast["cat"]!
        self.motion = Motion(body: self.body)
        self.laserThumb = LaserPointer.drawDotImage(size: 64, ring: false)
        self.launchAtLogin = (SMAppService.mainApp.status == .enabled)

        // Pre-render character thumbnails
        var cThumbs: [String: NSImage] = [:]
        for ch in CharacterInfo.all {
            if let b3 = cast[ch.id] {
                let m = Motion(body: b3)
                let clip = ch.id == "cat" ? "sit_loop" : "idle"
                let ang = ch.id == "cat" ? -Double.pi / 4 : 0
                for _ in 0..<40 { m.preview(dt: 0.05, clip: clip, t: 0, angle: ang, spin: 0) }
                let coat = ch.fixedCoat ?? Coat.presets[1]
                let u: Float = (ch.id == "cat" || ch.id == "nyaoha") ? 136 : (ch.id == "usagi" ? 132 : (ch.id == "rowlet" ? 152 : 148))
                let yOff: CGFloat = (ch.id == "cat" || ch.id == "nyaoha") ? 178 : (ch.id == "usagi" ? 176 : 166)
                if let ctx = SceneComposer.makeContext(width: 180, height: 214),
                   let pic = studio.draw(motion: m, coat: coat, unit: u, fx: 0, fy: 0) {
                    SceneComposer.drawTopDownImage(ctx, image: pic, x: 90 - CGFloat(studio.ax), y: yOff - CGFloat(studio.ay))
                    if let cg = ctx.makeImage() {
                        cThumbs[ch.id] = NSImage(cgImage: cg, size: NSSize(width: 90, height: 107))
                    }
                }
            }
        }
        self.charThumbs = cThumbs

        // Pre-render coat thumbnails
        var kThumbs: [String: NSImage] = [:]
        if let catBody = cast["cat"] {
            let m = Motion(body: catBody)
            for _ in 0..<40 { m.preview(dt: 0.05, clip: "sit_loop", t: 0, angle: -Double.pi / 4, spin: 0) }
            for coat in Coat.presets {
                if let ctx = SceneComposer.makeContext(width: 180, height: 214),
                   let pic = studio.draw(motion: m, coat: coat, unit: 140, fx: 0, fy: 0) {
                    SceneComposer.drawTopDownImage(ctx, image: pic, x: 78 - CGFloat(studio.ax), y: 178 - CGFloat(studio.ay))
                    if let cg = ctx.makeImage() {
                        kThumbs[coat.id] = NSImage(cgImage: cg, size: NSSize(width: 90, height: 107))
                    }
                }
            }
        }
        self.coatThumbs = kThumbs

        // Pre-render toy thumbnails
        var tThumbs: [String: NSImage] = [:]
        for toy in ToyMeta.all {
            if let ctx = SceneComposer.makeContext(width: 200, height: 170) {
                let u: CGFloat = (toy.kind == .box || toy.kind == .cushion) ? 130 : (toy.kind == .butterfly ? 170 : 190)
                let y: CGFloat = toy.kind == .butterfly ? 165 : 135
                for half in 0..<2 {
                    ToysRenderer.draw(ctx, toy: toy.kind, x: 100, y: y, u: u, turn: 0.3, front: half == 1)
                }
                if let cg = ctx.makeImage() {
                    tThumbs[toy.id] = NSImage(cgImage: cg, size: NSSize(width: 100, height: 85))
                }
            }
        }
        self.toyThumbs = tThumbs
        syncBody()
    }

    public func startPreview() {
        guard timer == nil else { return }
        lastTick = CACurrentMediaTime()
        let tm = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.tickPreview()
        }
        RunLoop.main.add(tm, forMode: .common)
        timer = tm
    }

    public func stopPreview() {
        timer?.invalidate()
        timer = nil
    }

    public func updateFromExternal(_ newSettings: AppSettings) {
        settings = newSettings
        syncBody()
    }

    public func notifyChanged() {
        syncBody()
        onChanged(settings)
    }

    public func setLaunchAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        } catch {
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
        }
    }

    public func setTab(_ tab: Int) {
        selectedTab = tab
        petting = 0
        playing = true
        setAnim(tab == 2 ? "idle" : "sit_loop")
    }

    public func setAnim(_ n: String) {
        guard let c = body.clips[n] else { return }
        currentAnim = n
        t = 0
        currentFrame = 0
        totalFrames = c.frames
    }

    public func setDir(_ d: Int) {
        dir = d
        aim = angle + Motion.wrap(Double(d) * Double.pi / 4 - angle)
    }

    public func dragStage(dx: CGFloat, startAim: Double) {
        aim = startAim + Double(dx) / 70.0
        dir = ((Int((aim / (Double.pi / 4)).rounded()) % 8) + 8) % 8
    }

    public var currentAim: Double { aim }

    public func petCat() {
        if selectedTab != 2 {
            petting = 3
            t = 0
        }
    }

    public func stepFrame(_ delta: Int) {
        playing = false
        let n = max(1, body.clips[currentAnim]?.frames ?? 1)
        t = Double(((Int(floor(t)) + delta) % n + n) % n)
        currentFrame = Int(t)
    }

    public func scrub(to frame: Double) {
        playing = false
        t = frame
        currentFrame = Int(frame)
    }

    public func dittoTransformNow() {
        let enabled = CharacterInfo.dittoTargets.filter { settings.dittoForms.contains($0) }
        if enabled.isEmpty {
            dittoPreview = "ditto"
        } else if let idx = enabled.firstIndex(of: dittoPreview) {
            dittoPreview = enabled[(idx + 1) % enabled.count]
        } else {
            dittoPreview = enabled[0]
        }
        poofAt = clock
        onAsk("ditto:\(dittoPreview)")
        syncBody()
    }

    public func dittoRevert() {
        dittoPreview = "ditto"
        poofAt = clock
        onAsk("revert")
        syncBody()
    }

    public func availablePoses() -> [PoseMeta] {
        PoseMeta.all.filter { body.clips[$0.id] != nil }
    }

    private func syncBody() {
        if settings.character != "ditto" { dittoPreview = "ditto" }
        else if dittoPreview != "ditto" && !settings.dittoForms.contains(dittoPreview) { dittoPreview = "ditto" }
        let activeId = settings.character == "ditto" ? dittoPreview : settings.character
        let wantBody = cast[activeId] ?? cast["cat"]!
        if wantBody !== body {
            body = wantBody
            motion.use(body)
            if body.clips[currentAnim] == nil { setAnim("idle") }
            else { totalFrames = body.clips[currentAnim]?.frames ?? 1 }
        }
    }

    private func tickPreview() {
        let now = CACurrentMediaTime()
        let dt = min(0.1, max(0.001, now - lastTick))
        lastTick = now
        clock += dt
        if petting > 0 { petting -= dt }
        let poses = selectedTab == 2
        let animKey = (petting > 0 && !poses) ? "purr" : currentAnim
        guard let a = body.clips[animKey] ?? body.clips["idle"] else { return }
        if playing || !poses {
            t += dt * Double(a.fps) * (poses ? speed : 1)
        }
        let endT = Double(a.frames) + (a.loop ? 0 : Double(a.fps) * 0.6)
        if t >= endT {
            t = a.loop ? t.truncatingRemainder(dividingBy: Double(a.frames)) : 0
        }
        let f = min(Int(t), max(0, a.frames - 1))
        if poses && f != currentFrame { currentFrame = f }
        if totalFrames != a.frames { totalFrames = a.frames }

        Motion.spring(&angle, &spin, to: aim, speed: 12, dt: dt)
        motion.preview(dt: dt, clip: a.name, t: min(t, a.loop ? t : Double(a.frames - 1)), angle: angle, spin: spin)

        let w = 640, h = 560
        let u: Float = 246
        let activeId = settings.character == "ditto" ? dittoPreview : settings.character
        let dittoFace = settings.character == "ditto" && dittoPreview != "ditto"

        guard let ctx = SceneComposer.makeContext(width: w, height: h),
              let pic = studio.draw(motion: motion, coat: settings.coatFor(activeId), unit: u, fx: 0, fy: 0, dittoFace: dittoFace) else { return }
        SceneComposer.drawTopDownImage(ctx, image: pic, x: CGFloat(w / 2 - studio.ax), y: CGFloat(Int(Double(h) * 0.74) - studio.ay))
        FxRenderer.draw(ctx, anim: a.name, t: min(t, Double(a.frames) - 0.01), frames: a.frames, cat: motion, clock: clock, x: CGFloat(w / 2), y: CGFloat(Double(h) * 0.74), u: CGFloat(u))
        let poof = Float((clock - poofAt) / 0.48)
        if poof > 0 && poof < 1 {
            FxRenderer.drawPoof(ctx, p: poof, x: CGFloat(w / 2), y: CGFloat(Double(h) * 0.74), u: CGFloat(u))
        }
        if let cg = ctx.makeImage() {
            previewImage = NSImage(cgImage: cg, size: NSSize(width: 320, height: 280))
        }
    }
}

private extension Color {
    init(rgbHex: Int) {
        self.init(
            red: Double((rgbHex >> 16) & 255) / 255.0,
            green: Double((rgbHex >> 8) & 255) / 255.0,
            blue: Double(rgbHex & 255) / 255.0
        )
    }

    func toRgbHex() -> Int {
        guard let ns = NSColor(self).usingColorSpace(.sRGB) else { return 0 }
        let r = Int(round(ns.redComponent * 255)) & 255
        let g = Int(round(ns.greenComponent * 255)) & 255
        let b = Int(round(ns.blueComponent * 255)) & 255
        return (r << 16) | (g << 8) | b
    }
}

public struct SettingsView: View {
    @ObservedObject var model: SettingsModel
    @State private var dragStartAim: Double = 0
    @State private var isDragging: Bool = false

    private let ink = Color(rgbHex: 0x221E1B)
    private let soft = Color(rgbHex: 0x6B655F)
    private let wash = Color(rgbHex: 0xF3F2EF)
    private let hair = Color(rgbHex: 0xE1DFDB)
    private let laserRed = Color(rgbHex: 0xD92B2B)

    public init(model: SettingsModel) {
        self.model = model
    }

    private func L(_ th: String, _ en: String) -> String { model.settings.L(th, en) }

    public var body: some View {
        HStack(spacing: 0) {
            stagePanel
                .frame(minWidth: 360, idealWidth: 420, maxWidth: 460)
            rightPanel
        }
        .frame(minWidth: 920, minHeight: 640)
        .background(Color.white)
        .foregroundColor(ink)
        .onAppear { model.startPreview() }
        .onDisappear { model.stopPreview() }
    }

    private var stagePanel: some View {
        ZStack {
            Color(rgbHex: 0xD9E2DC)
            Ellipse()
                .fill(Color(rgbHex: 0xC9D5CE))
                .frame(width: 280, height: 120)
                .offset(y: 90)
            if let img = model.previewImage {
                Image(nsImage: img)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 380, height: 340)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Meow Cursor")
                    .font(.system(size: 24, weight: .bold))
                Text(model.settings.enabled
                     ? L("อยู่บนหน้าจอ ทำอะไรก็ได้ตามใจ", "Out on your screen, doing as she likes")
                     : L("ตอนนี้แมวพักอยู่", "The cat is taking a break"))
                    .font(.system(size: 13.5))
                    .foregroundColor(Color(rgbHex: 0x4D5750))
                Spacer()
                Text(L("ลากเพื่อหมุนตัวแมว คลิกเพื่อลูบหัว", "Drag to turn the cat. Click to pet her."))
                    .font(.system(size: 12.5))
                    .foregroundColor(Color(rgbHex: 0x4D5750))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { val in
                    if !isDragging {
                        isDragging = true
                        dragStartAim = model.currentAim
                    }
                    if abs(val.translation.width) > 5 {
                        model.dragStage(dx: val.translation.width, startAim: dragStartAim)
                    }
                }
                .onEnded { val in
                    if abs(val.translation.width) <= 5 && abs(val.translation.height) <= 5 {
                        model.petCat()
                    }
                    isDragging = false
                }
        )
    }

    private var rightPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 22) {
                tabButton(0, L("แมวของฉัน", "My cat"))
                tabButton(1, L("การใช้งาน", "Behaviour"))
                tabButton(2, L("ดูท่าแมว", "Poses"))
                Spacer()
                Button(model.settings.thai ? "English" : "ไทย") {
                    model.settings.thai.toggle()
                    model.notifyChanged()
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(wash)
                .cornerRadius(8)
            }
            .padding(.horizontal, 26)
            .padding(.top, 18)
            .padding(.bottom, 8)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if model.selectedTab == 0 { myCatTab }
                    else if model.selectedTab == 1 { behaviourTab }
                    else { posesTab }
                }
                .padding(26)
            }
        }
    }

    private func tabButton(_ idx: Int, _ title: String) -> some View {
        let active = model.selectedTab == idx
        return Button {
            model.setTab(idx)
        } label: {
            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 15, weight: active ? .semibold : .regular))
                    .foregroundColor(active ? ink : soft)
                Rectangle()
                    .fill(active ? laserRed : Color.clear)
                    .frame(height: 3)
            }
        }
        .buttonStyle(.plain)
    }

    private var myCatTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("เลือกตัวละคร", "Pick a character")).font(.system(size: 15, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(CharacterInfo.all) { ch in
                    let selected = model.settings.character == ch.id
                    Button {
                        model.settings.character = ch.id
                        model.notifyChanged()
                    } label: {
                        VStack(spacing: 4) {
                            if let thumb = model.charThumbs[ch.id] {
                                Image(nsImage: thumb).resizable().aspectRatio(contentMode: .fit).frame(height: 68)
                            }
                            Text(L(ch.th, ch.en)).font(.system(size: 12.5, weight: .semibold)).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(selected ? Color.white : wash)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? ink : Color.clear, lineWidth: 2))
                        .cornerRadius(12)
                    }
                    .buttonStyle(.plain)
                }
            }

            if !model.settings.isCat {
                let ci = CharacterInfo.find(model.settings.character)
                Text(L(ci.runTh, ci.runEn))
                    .font(.system(size: 13))
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(wash)
                    .cornerRadius(12)
            }

            if model.settings.character == "ditto" {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L("ร่างที่เมตามอนแปลงร่างได้", "Ditto transform forms")).font(.system(size: 15, weight: .semibold))
                    Text(L("ติ๊กเลือกตัวละครที่อยากให้เมตามอนสุ่มแปลงร่าง (หน้ายังคงเป็นเมตามอน •‿•)",
                           "Check which characters Ditto can transform into (always keeps Ditto's •‿• face)"))
                        .font(.system(size: 12.5)).foregroundColor(soft)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), alignment: .leading, spacing: 8) {
                        ForEach(CharacterInfo.dittoTargets, id: \.self) { cid in
                            let info = CharacterInfo.find(cid)
                            Toggle(L(info.th, info.en), isOn: Binding(
                                get: { model.settings.dittoForms.contains(cid) },
                                set: { on in
                                    if on { model.settings.dittoForms.insert(cid) }
                                    else { model.settings.dittoForms.remove(cid) }
                                    model.notifyChanged()
                                }
                            ))
                        }
                    }
                    HStack(spacing: 10) {
                        Button(L("แปลงร่างเลย!", "Transform now!")) { model.dittoTransformNow() }
                            .buttonStyle(.plain)
                            .font(.system(size: 13, weight: .semibold))
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(wash).cornerRadius(10)
                        Button(L("กลับเป็นเมตามอน", "Back to Ditto")) { model.dittoRevert() }
                            .buttonStyle(.plain)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(wash).cornerRadius(10)
                    }
                }
                .padding(.top, 4)
            }

            if model.settings.isCat {
                Text(L("เลือกสีแมว", "Pick a cat")).font(.system(size: 15, weight: .semibold)).padding(.top, 4)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                    ForEach(Coat.presets, id: \.id) { coat in
                        let selected = model.settings.coat.id == coat.id
                        Button {
                            model.settings.coat = coat
                            model.notifyChanged()
                        } label: {
                            VStack(spacing: 4) {
                                if let thumb = model.coatThumbs[coat.id] {
                                    Image(nsImage: thumb).resizable().aspectRatio(contentMode: .fit).frame(height: 64)
                                }
                                Text(L(coat.th, coat.en)).font(.system(size: 11.5)).lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(selected ? Color.white : wash)
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? ink : Color.clear, lineWidth: 2))
                            .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text(L("แต่งสีเอง", "Mix your own")).font(.system(size: 15, weight: .semibold)).padding(.top, 4)
                HStack(spacing: 8) {
                    patternChip(.solid, L("สีล้วน", "Plain"))
                    patternChip(.tabby, L("ลายเสือ", "Tabby"))
                    patternChip(.calico, L("สามสี", "Calico"))
                    patternChip(.points, L("แต้มวิเชียรมาศ", "Siamese points"))
                }
                HStack(spacing: 18) {
                    colorSwatch(L("ขน", "Fur"), hex: Binding(
                        get: { model.settings.coat.base },
                        set: { model.settings.coat.base = $0; model.settings.coat.id = "custom"; model.notifyChanged() }
                    ))
                    if model.settings.coat.pattern != .solid {
                        colorSwatch(L("ลาย", "Markings"), hex: Binding(
                            get: { model.settings.coat.mark },
                            set: { model.settings.coat.mark = $0; model.settings.coat.id = "custom"; model.notifyChanged() }
                        ))
                    }
                    if model.settings.coat.pattern == .calico {
                        colorSwatch(L("ลายที่สอง", "Second"), hex: Binding(
                            get: { model.settings.coat.mark2 },
                            set: { model.settings.coat.mark2 = $0; model.settings.coat.id = "custom"; model.notifyChanged() }
                        ))
                    }
                    colorSwatch(L("ตา", "Eyes"), hex: Binding(
                        get: { model.settings.coat.eye },
                        set: { model.settings.coat.eye = $0; model.settings.coat.id = "custom"; model.notifyChanged() }
                    ))
                }
                Toggle(L("อกและถุงเท้าขาว", "White bib and socks"), isOn: Binding(
                    get: { model.settings.coat.white },
                    set: { model.settings.coat.white = $0; model.settings.coat.id = "custom"; model.notifyChanged() }
                ))
                .toggleStyle(.switch)
            }
        }
    }

    private func patternChip(_ p: CoatPattern, _ label: String) -> some View {
        let sel = model.settings.coat.pattern == p
        return Button(label) {
            model.settings.coat.pattern = p
            model.settings.coat.id = "custom"
            model.notifyChanged()
        }
        .buttonStyle(.plain)
        .font(.system(size: 13))
        .padding(.horizontal, 12).padding(.vertical, 6)
        .background(sel ? Color.white : wash)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(sel ? ink : Color.clear, lineWidth: 2))
        .cornerRadius(10)
    }

    private func colorSwatch(_ label: String, hex: Binding<Int>) -> some View {
        VStack(spacing: 4) {
            ColorPicker("", selection: Binding(
                get: { Color(rgbHex: hex.wrappedValue) },
                set: { hex.wrappedValue = $0.toRgbHex() }
            ), supportsOpacity: false)
            .labelsHidden()
            Text(label).font(.system(size: 12)).foregroundColor(soft)
        }
    }

    private var behaviourTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Toggle(L("ให้แมวออกมาบนหน้าจอ (⌃⌥M)", "Show the cat on screen (⌃⌥M)"), isOn: Binding(
                get: { model.settings.enabled },
                set: { model.settings.enabled = $0; model.notifyChanged() }
            )).toggleStyle(.switch)
            Text(L("เมื่อคุณขยับเมาส์ แมวจะวิ่งไล่ พอคุณหยุดหรือพิมพ์งาน แมวจะเดินเล่นและทำอะไรก็ได้ตามใจ",
                   "She chases your mouse when it moves. When it rests, or while you type, she wanders off and does as she likes."))
                .font(.system(size: 12.5)).foregroundColor(soft)

            Text(L("ให้ของเล่น", "Give her a toy")).font(.system(size: 15, weight: .semibold)).padding(.top, 4)
            HStack(spacing: 8) {
                ForEach(ToyMeta.all) { toy in
                    Button {
                        model.onAsk(toy.id)
                    } label: {
                        VStack(spacing: 2) {
                            if let img = model.toyThumbs[toy.id] {
                                Image(nsImage: img).resizable().aspectRatio(contentMode: .fit).frame(height: 46)
                            }
                            Text(L(toy.th, toy.en)).font(.system(size: 12)).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(wash)
                        .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                    .disabled(!model.settings.enabled)
                    .opacity(model.settings.enabled ? 1 : 0.4)
                }
            }

            Toggle(L("ให้ของเล่นโผล่มาเองบ้าง", "Let toys pop up by themselves"), isOn: Binding(
                get: { model.settings.toys },
                set: { model.settings.toys = $0; model.notifyChanged() }
            )).toggleStyle(.switch)

            Text(L("เสียง", "Voice")).font(.system(size: 15, weight: .semibold)).padding(.top, 4)
            Toggle(L("ให้แมวร้องและคราง", "Let her meow and purr"), isOn: Binding(
                get: { model.settings.sound },
                set: { model.settings.sound = $0; model.notifyChanged() }
            )).toggleStyle(.switch)

            HStack {
                Slider(value: Binding(
                    get: { Double(model.settings.volume) },
                    set: { model.settings.volume = Int($0); model.notifyChanged() }
                ), in: 5...100)
                Text("\(model.settings.volume)%").foregroundColor(soft).frame(width: 40, alignment: .trailing)
                Button(L("ลองฟัง", "Hear a meow")) { model.onAsk("meow") }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(wash).cornerRadius(8)
            }
            .disabled(!model.settings.sound)
            .opacity(model.settings.sound ? 1 : 0.4)

            Text(L("จุดชี้ตำแหน่ง", "Pointer")).font(.system(size: 15, weight: .semibold)).padding(.top, 4)
            HStack(spacing: 10) {
                pointerCard(true, L("เลเซอร์แดง", "Red laser dot"))
                pointerCard(false, L("เมาส์ปกติ", "Normal arrow"))
            }

            HStack {
                Text(L("ขนาดตัว", "Size")).font(.system(size: 15, weight: .semibold))
                Spacer()
                Text("\(model.settings.size) px").foregroundColor(soft)
            }
            Slider(value: Binding(
                get: { Double(model.settings.size) },
                set: { model.settings.size = Int($0); model.notifyChanged() }
            ), in: Double(AppSettings.minSize)...Double(AppSettings.maxSize))

            Toggle(L("ซ่อนแมวเมื่อเปิดเกมหรือวิดีโอเต็มจอ", "Hide during full-screen games and video"), isOn: Binding(
                get: { model.settings.hideFullscreen },
                set: { model.settings.hideFullscreen = $0; model.notifyChanged() }
            )).toggleStyle(.switch)

            Toggle(L("เปิดพร้อม macOS", "Start at login"), isOn: Binding(
                get: { model.launchAtLogin },
                set: { model.setLaunchAtLogin($0) }
            )).toggleStyle(.switch)
        }
    }

    private func pointerCard(_ isLaser: Bool, _ title: String) -> some View {
        let sel = model.settings.laser == isLaser
        return Button {
            model.settings.laser = isLaser
            model.notifyChanged()
        } label: {
            HStack(spacing: 8) {
                if isLaser {
                    Image(nsImage: model.laserThumb).resizable().frame(width: 24, height: 24)
                } else {
                    Image(systemName: "cursorarrow").font(.system(size: 18))
                }
                Text(title).font(.system(size: 13.5, weight: .semibold))
                Spacer()
            }
            .padding(12)
            .background(sel ? Color.white : wash)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(sel ? ink : Color.clear, lineWidth: 2))
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
    }

    private var posesTab: some View {
        let poses = model.availablePoses()
        let activeMeta = poses.first { $0.id == model.currentAnim }
        return VStack(alignment: .leading, spacing: 14) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)], spacing: 8) {
                ForEach(poses) { p in
                    let sel = model.currentAnim == p.id
                    Button(L(p.th, p.en)) {
                        model.playing = true
                        model.setAnim(p.id)
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 12.5))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6).padding(.horizontal, 6)
                    .background(sel ? Color.white : wash)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(sel ? ink : Color.clear, lineWidth: 2))
                    .cornerRadius(10)
                }
            }
            if let meta = activeMeta {
                Text(L(meta.hintTh, meta.hintEn)).font(.system(size: 13)).foregroundColor(soft)
            }
            HStack(alignment: .top, spacing: 24) {
                compassGrid
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Button("‹") { model.stepFrame(-1) }
                            .buttonStyle(.plain).frame(width: 34, height: 30).background(wash).cornerRadius(8)
                        Button(model.playing ? L("หยุด", "Pause") : L("เล่น", "Play")) { model.playing.toggle() }
                            .buttonStyle(.plain).frame(width: 84, height: 30).background(wash).cornerRadius(8)
                        Button("›") { model.stepFrame(1) }
                            .buttonStyle(.plain).frame(width: 34, height: 30).background(wash).cornerRadius(8)
                        Text("\(L("เฟรม ", "Frame "))\(model.currentFrame + 1) / \(model.totalFrames)")
                            .font(.system(size: 12.5)).foregroundColor(soft)
                    }
                    Slider(value: Binding(
                        get: { Double(model.currentFrame) },
                        set: { model.scrub(to: $0) }
                    ), in: 0...Double(max(1, model.totalFrames - 1)), step: 1)
                    HStack(spacing: 8) {
                        ForEach([0.25, 0.5, 1.0], id: \.self) { sp in
                            let sel = abs(model.speed - sp) < 0.01
                            Button("\(sp == 1.0 ? "1" : "\(sp)")x") { model.speed = sp }
                                .buttonStyle(.plain)
                                .padding(.horizontal, 12).padding(.vertical, 6)
                                .background(sel ? Color.white : wash)
                                .overlay(RoundedRectangle(cornerRadius: 8).stroke(sel ? ink : Color.clear, lineWidth: 2))
                                .cornerRadius(8)
                        }
                    }
                }
            }
        }
    }

    private var compassGrid: some View {
        let order = [5, 4, 3, 6, -1, 2, 7, 0, 1]
        let arrows = ["↓", "↘", "→", "↗", "↑", "↖", "←", "↙"]
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(38), spacing: 4), count: 3), spacing: 4) {
            ForEach(0..<order.count, id: \.self) { i in
                let d = order[i]
                if d < 0 {
                    Color.clear.frame(width: 38, height: 34)
                } else {
                    let sel = model.dir == d
                    Button(arrows[d]) { model.setDir(d) }
                        .buttonStyle(.plain)
                        .frame(width: 38, height: 34)
                        .background(sel ? Color.white : wash)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(sel ? ink : Color.clear, lineWidth: 2))
                        .cornerRadius(8)
                }
            }
        }
        .frame(width: 126)
    }
}
