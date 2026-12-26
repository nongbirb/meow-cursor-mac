import Foundation

public enum ToyKind: String, CaseIterable, Sendable {
    case yarn = "Yarn"
    case mouse = "Mouse"
    case butterfly = "Butterfly"
    case box = "Box"
    case cushion = "Cushion"
}

/// What happened since the last tick.
public struct Senses {
    public var x: Double = 0
    public var y: Double = 0
    public var height: Double = 88
    public var dpi: Double = 1
    public var left: Double = -1e9
    public var top: Double = -1e9
    public var right: Double = 1e9
    public var bottom: Double = 1e9
    public var busy: Bool = false
    public var typing: Bool = false
    public var toys: Bool = true
    public var leftDown: Bool = false
    public var rightDown: Bool = false
    public var middleDown: Bool = false
    public var leftHeld: Bool = false
    public var wheel: Int = 0
    public var volume: Bool = false

    public init() {}
}

/// A toy lying, rolling or flying about. Speeds are px per second.
public final class ToyState {
    public var kind: ToyKind
    public var x: Double
    public var y: Double
    public var vx: Double = 0
    public var vy: Double = 0
    public var turn: Double = 0
    public var pop: Double = 0
    public var life: Double = 8
    public var age: Double = 0
    public var held: Bool = false
    public var leaving: Bool = false
    public var facesLeft: Bool = false
    internal var aimX: Double
    internal var aimY: Double
    internal var think: Double = 0
    internal var alive: Bool = true

    public init(kind: ToyKind, x: Double, y: Double, facesLeft: Bool) {
        self.kind = kind
        self.x = x
        self.y = y
        self.aimX = x
        self.aimY = y
        self.facesLeft = facesLeft
    }
}

/// Deterministic frame-stepped coroutine matching C#'s IEnumerator<int> scripts.
private final class Script {
    private let advance: () -> Bool

    init(_ advance: @escaping () -> Bool) {
        self.advance = advance
    }

    func moveNext() -> Bool {
        advance()
    }

    static func empty() -> Script {
        Script { false }
    }

    static func seq(_ builders: [() -> Script]) -> Script {
        var idx = 0
        var current: Script? = nil
        return Script {
            while true {
                if let cur = current {
                    if cur.moveNext() { return true }
                    current = nil
                }
                guard idx < builders.count else { return false }
                current = builders[idx]()
                idx += 1
            }
        }
    }

    static func deferBuild(_ builder: @escaping () -> Script) -> Script {
        var built: Script? = nil
        return Script {
            if built == nil { built = builder() }
            return built!.moveNext()
        }
    }

    static func repeatTimes(_ count: Int, _ body: @escaping (Int) -> Script) -> Script {
        var i = 0
        var current: Script? = nil
        return Script {
            while true {
                if let cur = current {
                    if cur.moveNext() { return true }
                    current = nil
                }
                guard i < count else { return false }
                let idx = i
                i += 1
                current = body(idx)
            }
        }
    }
}

/// Simple deterministic PRNG so Brain can be seeded and unit tested.
private struct SeededRNG {
    private var state: UInt64
    init(seed: Int) {
        self.state = UInt64(bitPattern: Int64(seed == 0 ? 1234567 : seed))
        if self.state == 0 { self.state = 0x9E3779B97F4A7C15 }
    }
    mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func nextDouble() -> Double {
        Double(nextUInt64() >> 11) / Double(1 << 53)
    }
    mutating func nextInt(_ minVal: Int, _ maxExclusive: Int) -> Int {
        guard maxExclusive > minVal else { return minVal }
        return minVal + Int(nextUInt64() % UInt64(maxExclusive - minVal))
    }
}

/// Decides where the cat is, which way she faces and what she is doing.
public final class Brain {
    public var x: Double = 0
    public var y: Double = 0
    public var angle: Double = 0
    public var aim: Double = 0
    public var spin: Double = 0
    public var gaze: Double = 0
    public var dir: Int { ((Int((angle / (Double.pi / 4)).rounded()) % 8) + 8) % 8 }
    public var name: String = "idle"
    public var t: Double = 0
    public var clock: Double = 0
    public var doing: String = ""
    public var toy: ToyState?
    public var inBox: Bool = false
    public var sink: Double = 0
    public var sounds: [String] = []

    private var anims: [String: Clip]
    private var rng: SeededRNG
    private var recent: [String] = []
    private var s = Senses()
    private var script: Script?
    private var dt: Double = 0.01
    private var h: Double = 88

    private var lastX: Double = 0
    private var lastY: Double = 0
    private var vx: Double = 0
    private var vy: Double = 0
    private var stillFor: Double = 9
    private var travel: Double = 0
    private var ignored: Double = 0
    private var userIdle: Double = 0
    private var typedAgo: Double = 99
    private var catV: Double = 0
    private var catX: Double = 0
    private var catY: Double = 0
    private var loopRate: Double = 1

    private var rollLeft: Double = 0
    private var rollSpeed: Double = 0
    private var purrLeft: Double = 0
    private var busyFor: Double = 0
    private var dragDist: Double = 0
    private var toyWait: Double = 12
    private var meowIn: Double = 90
    private var quietFor: Double = 99
    private var posture: Int = 0 // 0 stands, 1 sits, 2 lies, 3 sleeps
    private var started: Bool = false
    private var stubborn: Bool = false
    private var moved: Bool = false

    // shake detector
    private var swing: Double = 0
    private var swingSign: Int = 0
    private var swingTime: Double = 0
    private var swings: [(Double, Double)] = []

    public init(clips: [String: Clip], seed: Int = Int.random(in: 1...Int.max)) {
        self.anims = clips
        self.rng = SeededRNG(seed: seed)
        self.meowIn = rand(60, 180)
    }

    public func use(_ clips: [String: Clip]) {
        anims = clips
        if anims[name] == nil {
            name = "idle"
            t = 0
            doing = ""
            script = nil
        }
    }

    public var frame: Int {
        guard let a = anims[name] else { return 0 }
        let f = Int(floor(t))
        return a.loop ? ((f % a.frames) + a.frames) % a.frames : max(0, min(f, a.frames - 1))
    }

    public var length: Int {
        anims[name]?.frames ?? 1
    }

    public var asleep: Bool {
        name == "sleep" && (toy == nil || (toy!.kind == .cushion && toy!.pop >= 1 && !toy!.leaving))
    }

    private static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
    private static func clamp(_ v: Double, _ a: Double, _ b: Double) -> Double { v < a ? a : (v > b ? b : v) }
    private static func angleOf(_ dx: Double, _ dy: Double) -> Double { atan2(dx, dy / Body.tilt) }

    private func rand(_ a: Double, _ b: Double) -> Double { a + rng.nextDouble() * (b - a) }
    private func chance(_ p: Double) -> Bool { rng.nextDouble() < p }
    private var unit: Double { h / Body.standing }
    private var want: Int {
        get { ((Int((aim / (Double.pi / 4)).rounded()) % 8) + 8) % 8 }
        set { aim = Double(newValue) * Double.pi / 4 }
    }
    private var pointerDist: Double { hypot(s.x - x, s.y + 0.25 * h - y) }
    private var near: Bool { pointerDist < 2.6 * h }
    private var calm: Bool {
        doing == "chase" || doing == "sit" || doing == "wander" || doing == "visit" || doing == "stare" || doing == "tap" || doing == "roll"
    }

    // MARK: - One tick

    public func step(delta: Double, senses now: Senses) {
        s = now
        dt = Brain.clamp(delta, 0.0005, 0.1)
        clock += dt
        h = s.height
        moved = false
        if !started {
            started = true
            lastX = s.x; lastY = s.y
            x = s.x + 0.9 * h; y = s.y + 0.5 * h
            keep(&x, &y)
        }
        let dx = s.x - lastX, dy = s.y - lastY
        lastX = s.x; lastY = s.y
        let k = 1 - exp(-dt / 0.05)
        vx = Brain.lerp(vx, dx / dt, k)
        vy = Brain.lerp(vy, dy / dt, k)
        let click = s.leftDown || s.rightDown || s.middleDown
        stillFor = (dx != 0 || dy != 0) ? 0 : stillFor + dt
        travel = stillFor > 0.7 ? 0 : travel + hypot(dx, dy)
        typedAgo = s.typing ? 0 : typedAgo + dt
        userIdle = (click || s.typing || s.wheel != 0 || stillFor == 0) ? 0 : userIdle + dt
        toyWait -= dt
        meowIn -= dt
        quietFor += dt
        purrLeft -= dt
        rollLeft -= dt
        busyFor = s.busy ? busyFor + dt : 0
        if s.leftHeld { dragDist += hypot(dx, dy) } else { dragDist = 0 }
        let shakeVal = (toy != nil && toy!.held) ? 0 : shake(dx: dx, dt: dt, dpi: s.dpi)

        // Things that cannot wait
        if shakeVal == 2 && doing != "dizzy" {
            start("dizzy", dizzyScript())
        } else if shakeVal == 1 && doing != "dizzy" {
            purrLeft = 1.7
            if doing != "purr" { start("purr", pettedScript()) }
        } else if s.volume && doing != "dizzy" {
            if doing != "meow" { start("meow", meowScript(asked: true)) }
        } else if s.wheel != 0 && near && calm && posture < 2 && !inBox {
            rollLeft = 0.32
            rollSpeed = Brain.clamp(rollSpeed * 0.5 - Double(s.wheel) / 120.0 * 0.8, -2.4, 2.4)
            if abs(rollSpeed) < 0.7 { rollSpeed = s.wheel > 0 ? -0.7 : 0.7 }
            if doing != "roll" { start("roll", rollingScript()) }
        } else if click && near && calm && catV < 1.5 * h && !(toy != nil && toy!.held) {
            let tapName = s.middleDown ? "both" : (s.rightDown ? "tap_r" : "tap_l")
            start("tap", tapScript(tapName))
        } else if busyFor > 0.35 && near && calm {
            start("load", waitingScript())
        }

        // Pointer runs off
        if doing != "chase" && doing != "dizzy" && doing != "purr" && doing != "tap" && doing != "roll" && travel > 90 * s.dpi && stillFor < 0.1 && !(toy != nil && toy!.held) {
            ignored += dt
            if !stubborn || ignored > 2.5 {
                start("chase", chaseScript())
            }
        }

        if script == nil || !script!.moveNext() {
            nextActivity()
            _ = script?.moveNext()
        }
        if !moved {
            let keepV = exp(-dt / 0.06)
            catX *= keepV; catY *= keepV
            if name != "pounce" && name != "leap" && !inBox {
                x += catX * dt; y += catY * dt
            } else {
                catX = 0; catY = 0
            }
            catV = 0
        }
        stepToy()

        // Facing
        let toAngle = angle + Motion.wrap(aim - angle)
        Motion.spring(&angle, &spin, to: toAngle, speed: catV > 0.6 * h ? 15 : 9, dt: dt)
        if abs(angle) > 50 { angle = Motion.wrap(angle) }
        let tx = toy?.x ?? s.x
        let ty = toy?.y ?? (s.y + 0.25 * h)
        gaze = hypot(tx - x, ty - y) < 0.4 * h ? 0 : Motion.wrap(Brain.angleOf(tx - x, ty - y) - angle)
    }

    private func start(_ doingName: String, _ body: Script) {
        doing = doingName
        script = body
        ignored = 0
        stubborn = false
    }

    /// The user interface asks for something: a toy's name, "meow", or "dance".
    public func ask(_ what: String) {
        if what == "meow" { start("meow", meowScript(asked: true)); return }
        if what == "dance" && anims["dance"] != nil { start("dance", danceScript()); return }
        if let kind = ToyKind.allCases.first(where: { $0.rawValue.lowercased() == what.lowercased() }) {
            toy = nil
            start(kind.rawValue.lowercased(), playScript(kind))
        }
    }

    public func hold(_ down: Bool) {
        guard let t = toy, t.kind == .yarn, t.held != down else { return }
        t.held = down
        t.life = 8
        if down { return }
        let v = hypot(vx, vy), maxV = 22 * h, f = v > maxV ? maxV / v : 1
        t.vx = vx * f
        t.vy = vy * f
        start("yarn", yarnScript(sneak: false))
        travel = 0
        stubborn = true
    }

    // MARK: - Choosing

    private func nextActivity() {
        if stillFor < 1 && typedAgo > 1.5 { start("chase", chaseScript()); return }
        if meowIn < 0 && userIdle < 120 { start("meow", meowScript(asked: false)); return }
        if userIdle > 150 && chance(0.8) { start("nap", napScript(rand(60, 150))); return }
        var list: [(String, Double)] = []
        func add(_ n: String, _ w: Double) { if !recent.contains(n) { list.append((n, w)) } }
        add("wander", 24); add("zoomies", 4); add("sit", 8); add("groom", 10); add("scratch", 5)
        add("yawn", 6); add("loaf", 8); add("nap", 6); add("stretch", 5); add("tail", 5)
        add("belly", 6); add("sneeze", 3); add("startle", 2); add("stare", 6); add("visit", 8); add("hunt", 8)
        if anims["dance"] != nil { add("dance", 16) }
        if s.toys && toy == nil && toyWait < 0 {
            add("yarn", 11); add("mouse", 9); add("butterfly", 9); add("box", 9); add("cushion", 7)
        }
        let sum = list.reduce(0) { $0 + $1.1 }
        var r = rng.nextDouble() * sum
        var pick = list.last?.0 ?? "wander"
        for (k, w) in list {
            r -= w
            if r < 0 { pick = k; break }
        }
        if pick != "wander" {
            recent.append(pick)
            if recent.count > 5 { recent.removeFirst() }
        }
        start(pick, activityScript(pick))
        stubborn = chance(pick == "nap" || pick == "cushion" ? 0.35 : 0.22)
    }

    private func activityScript(_ n: String) -> Script {
        switch n {
        case "wander": return wanderScript()
        case "zoomies": return zoomiesScript()
        case "sit": return Script.seq([{ self.toPosture(1) }, { self.holdAnim("sit_loop", self.rand(2.5, 6)) }])
        case "groom": return Script.seq([{ self.turnTo([1, 7]) }, { self.toPosture(1) }, { self.holdAnim("groom", self.rand(5, 10)) }])
        case "scratch": return Script.seq([{ self.turnTo([0, 1]) }, { self.toPosture(1) }, { self.holdAnim("scratch", self.rand(1.5, 3)) }, { self.holdAnim("sit_loop", self.rand(0.6, 1.5)) }])
        case "yawn": return Script.seq([{ self.turnTo([0, 1, 7]) }, { self.toPosture(1) }, { self.sayAnim("yawn", sound: "yawn", at: 0.3, always: false) }, { self.holdAnim("sit_loop", self.rand(0.8, 2)) }])
        case "loaf": return Script.seq([{ self.turnTo([7, 0, 1]) }, { self.toPosture(2) }, { self.holdAnim("loaf", self.rand(8, 18)) }])
        case "nap": return napScript(rand(18, 45))
        case "stretch": return Script.seq([{ self.toPosture(0) }, { self.onceAnim("stretch") }])
        case "tail": return Script.seq([{ self.toPosture(0) }, { self.holdAnim("tail", self.rand(2, 4)) }, { self.holdAnim("idle", 0.8) }])
        case "belly": return Script.seq([{ self.turnTo([7]) }, { self.toPosture(0) }, { self.onceAnim("belly") }])
        case "sneeze": return Script.seq([{ self.turnTo([0, 1, 7]) }, { self.toPosture(0) }, { self.sayAnim("sneeze", sound: "sneeze", at: 0.52, always: false) }, { self.holdAnim("idle", 0.7) }])
        case "startle": return startleScript()
        case "stare": return Script.seq([{ self.turnTo([1, 7, 2, 6, 3]) }, { self.toPosture(1) }, { self.holdAnim("stare", self.rand(4, 9)) }])
        case "visit": return visitScript()
        case "hunt": return huntScript()
        case "dance": return danceScript()
        default:
            if let tk = ToyKind.allCases.first(where: { $0.rawValue.lowercased() == n }) {
                return playScript(tk)
            }
            return wanderScript()
        }
    }

    // MARK: - Building blocks

    private func onceAnim(_ n: String, rate: Double = 1, onTick: (() -> Bool)? = nil) -> Script {
        var initDone = false
        return Script { [weak self] in
            guard let self = self, let a = self.anims[n] else { return false }
            if !initDone {
                initDone = true
                self.name = n
                self.t = rate > 0 ? 0 : Double(a.frames) - 0.01
                if let cb = onTick, !cb() { return false }
                return true
            }
            if rate > 0 {
                if self.t + self.dt * Double(a.fps) * rate >= Double(a.frames) { return false }
                self.t += self.dt * Double(a.fps) * rate
                if let cb = onTick, !cb() { return false }
                return true
            } else {
                if self.t <= 0 { return false }
                self.t = max(0, self.t + self.dt * Double(a.fps) * rate)
                if let cb = onTick, !cb() { return false }
                return self.t > 0
            }
        }
    }

    private func holdAnim(_ n: String, _ sec: Double) -> Script {
        var end: Double = -1
        return Script { [weak self] in
            guard let self = self else { return false }
            if end < 0 { end = self.clock + sec }
            guard self.clock < end else { return false }
            self.loopAnim(n, rate: 1)
            return true
        }
    }

    private func sayAnim(_ n: String, sound: String, at: Double, always: Bool) -> Script {
        var said = false
        return onceAnim(n) { [weak self] in
            guard let self = self, let a = self.anims[n] else { return false }
            if !said && self.t >= at * Double(a.frames) {
                said = true
                self.emitVoice(sound, always: always)
            }
            return true
        }
    }

    private func emitVoice(_ sound: String, always: Bool) {
        if always || quietFor > 40 {
            sounds.append(sound)
            quietFor = 0
        }
    }

    private func loopAnim(_ n: String, rate: Double) {
        guard let target = anims[n] else { return }
        if name != n {
            if let prev = anims[name], (n == "run" && name == "walk") || (n == "walk" && name == "run") {
                t = (t / Double(prev.frames)).truncatingRemainder(dividingBy: 1) * Double(target.frames)
            } else {
                t = 0
            }
            name = n
            loopRate = rate
        }
        loopRate = Brain.lerp(loopRate, rate, 1 - exp(-dt / 0.08))
        t += dt * Double(target.fps) * loopRate
    }

    private func toPosture(_ target: Int, pace: Double = 1) -> Script {
        Script.deferBuild { [weak self] in
            guard let self = self else { return Script.empty() }
            var steps: [() -> Script] = []
            if self.inBox && target != -1 {
                steps.append { self.leaveBoxScript() }
            }
            steps.append {
                var sub: Script? = nil
                return Script { [weak self] in
                    guard let self = self else { return false }
                    while true {
                        if let cur = sub {
                            if cur.moveNext() { return true }
                            sub = nil
                        }
                        if self.posture > target {
                            if self.posture == 3 {
                                self.posture = 0
                                if self.chance(0.4) { self.emitVoice("mew", always: false) }
                                sub = self.onceAnim("wake", rate: pace)
                            } else {
                                let n = self.posture == 2 ? "lie" : "sit"
                                self.posture -= 1
                                sub = self.onceAnim(n, rate: -1.4 * pace)
                            }
                        } else if self.posture < target {
                            let n = self.posture == 0 ? "sit" : (self.posture == 1 ? "lie" : "sleep_in")
                            self.posture += 1
                            sub = self.onceAnim(n, rate: pace)
                        } else {
                            return false
                        }
                    }
                }
            }
            return Script.seq(steps)
        }
    }

    private func turnTo(_ dirs: [Int]) -> Script {
        Script.seq([
            { self.toPosture(0) },
            {
                var end: Double = -1
                var setWant = false
                return Script { [weak self] in
                    guard let self = self else { return false }
                    if !setWant {
                        setWant = true
                        var best = dirs[0], cost = 9
                        for d in dirs {
                            var c = ((d - self.dir) % 8 + 8) % 8
                            c = min(c, 8 - c)
                            if c < cost { cost = c; best = d }
                        }
                        self.want = best
                        end = self.clock + 1
                    }
                    guard self.dir != self.want && self.clock < end else { return false }
                    self.loopAnim("idle", rate: 1)
                    return true
                }
            }
        ])
    }

    private func face(_ tx: Double, _ ty: Double) {
        if hypot(tx - x, ty - y) > 0.25 * h { aim = Brain.angleOf(tx - x, ty - y) }
    }

    @discardableResult
    private func headToward(_ tx: Double, _ ty: Double, max maxSpeed: Double, keen: Double = 3.2) -> Double {
        let gx = tx - x, gy = ty - y
        var dist = hypot(gx, gy)
        let target = Brain.clamp(dist * keen, min(0.45, maxSpeed) * h, maxSpeed * h)
        let k = 1 - exp(-dt / (dist < 0.5 * h ? 0.025 : (keen > 4 ? 0.075 : 0.12)))
        let n = max(1e-6, dist)
        catX = Brain.lerp(catX, gx / n * target, k)
        catY = Brain.lerp(catY, gy / n * target, k)
        catV = hypot(catX, catY)
        moved = true
        if dist <= catV * dt {
            x = tx; y = ty; dist = 0
        } else {
            x += catX * dt; y += catY * dt
            if catV > 0.3 * h { aim = Brain.angleOf(catX, catY) }
            dist = hypot(tx - x, ty - y)
        }
        let speed = catV / h
        if speed > 3.2 { loopAnim("run", rate: Brain.clamp(speed / 5, 0.9, 1.7)) }
        else { loopAnim("walk", rate: Brain.clamp(speed / 1.6, 0.7, 2)) }
        return dist
    }

    private func goTo(_ goal: @escaping () -> (Double, Double), max: Double, stop: Double, limit: Double = 12) -> Script {
        Script.seq([
            { self.toPosture(0) },
            {
                var end: Double = -1
                return Script { [weak self] in
                    guard let self = self else { return false }
                    if end < 0 { end = self.clock + limit }
                    guard self.clock < end else { return false }
                    let g = goal()
                    let gx = self.x - g.0, gy = self.y - g.1, d = hypot(gx, gy)
                    if d <= stop * self.h + Swift.max(1, 0.03 * self.h) { return false }
                    let f = stop * self.h / Swift.max(1, d)
                    self.headToward(g.0 + gx * f, g.1 + gy * f, max: max)
                    return true
                }
            }
        ])
    }

    private func goTo(_ tx: Double, _ ty: Double, max: Double) -> Script {
        goTo({ (tx, ty) }, max: max, stop: 0)
    }

    private func spot(_ minR: Double, _ maxR: Double) -> (Double, Double) {
        for i in 0...25 {
            let a = rng.nextDouble() * Double.pi * 2
            let r = rand(minR, maxR) * h
            var px = x + cos(a) * r
            var py = y + sin(a) * r * 0.7
            let x0 = px, y0 = py
            keep(&px, &py)
            if i > 20 || (hypot(px - x0, py - y0) < 1 && hypot(px - s.x, py - 0.5 * h - s.y) > 0.9 * h) {
                return (px, py)
            }
        }
        return (x, y)
    }

    private func keep(_ px: inout Double, _ py: inout Double) {
        px = Brain.clamp(px, s.left + 0.9 * h, max(s.left + 0.9 * h, s.right - 0.9 * h))
        py = Brain.clamp(py, s.top + 1.3 * h, max(s.top + 1.3 * h, s.bottom - 0.25 * h))
    }

    // MARK: - Pointer scripts

    private func chaseScript() -> Script {
        Script.seq([
            { self.toPosture(0, pace: 1.8) },
            {
                var going: Bool? = nil
                var patience: Double = 0
                return Script { [weak self] in
                    guard let self = self else { return false }
                    if going == nil {
                        going = self.pointerDist > 1.25 * self.h
                        patience = self.rand(1.2, 2.6)
                    }
                    guard self.stillFor < patience || going! else { return false }
                    if self.typedAgo < 1 && self.stillFor > 0.6 { return false }
                    let d = self.pointerDist
                    if going! ? d < 0.75 * self.h : d > 1.25 * self.h { going!.toggle() }
                    if going! {
                        let gx = self.x - self.s.x, gy = self.y - self.s.y - 0.25 * self.h
                        let f = 0.6 * self.h / max(1, d)
                        self.headToward(self.s.x + gx * f, self.s.y + 0.25 * self.h + gy * f, max: 15, keen: 5.5)
                    } else if self.s.leftHeld && self.dragDist > 14 * self.s.dpi {
                        self.face(self.s.x, self.s.y + 0.25 * self.h)
                        self.loopAnim("grab", rate: 1)
                    } else {
                        self.face(self.s.x, self.s.y + 0.25 * self.h)
                        self.loopAnim("idle", rate: 1)
                    }
                    return true
                }
            }
        ])
    }

    private func tapScript(_ n: String) -> Script {
        Script.seq([
            { self.toPosture(0, pace: 2) },
            { Script.deferBuild { self.face(self.s.x, self.s.y + 0.25 * self.h); return self.onceAnim(n) } },
            { self.holdAnim("idle", 0.4) }
        ])
    }

    private func rollingScript() -> Script {
        Script.seq([
            { self.toPosture(0, pace: 2) },
            {
                Script { [weak self] in
                    guard let self = self else { return false }
                    if self.rollLeft > 0 {
                        self.loopAnim("roll", rate: self.rollSpeed)
                        return true
                    }
                    self.rollSpeed = 0
                    return false
                }
            }
        ])
    }

    private func pettedScript() -> Script {
        Script.seq([
            { self.toPosture(0, pace: 2) },
            {
                var initDone = false
                var turns = 1
                return Script { [weak self] in
                    guard let self = self, let a = self.anims["purr"] else { return false }
                    if !initDone {
                        initDone = true
                        self.want = (self.dir == 1 || self.dir == 7) ? self.dir : 0
                        self.loopAnim("purr", rate: 1)
                    }
                    guard self.t < Double(turns * a.frames - 1) else { return false }
                    self.loopAnim("purr", rate: 1)
                    if self.purrLeft > 0 && self.t > Double(turns * a.frames - 2) { turns += 1 }
                    return true
                }
            }
        ])
    }

    private func dizzyScript() -> Script {
        Script.seq([
            { self.toPosture(0, pace: 3) },
            { self.onceAnim("dizzy") },
            { Script { self.swings.removeAll(); self.purrLeft = 0; return false } }
        ])
    }

    private func waitingScript() -> Script {
        Script.seq([
            { self.toPosture(1) },
            {
                Script { [weak self] in
                    guard let self = self, self.busyFor > 0 else { return false }
                    self.loopAnim("load", rate: 1)
                    return true
                }
            }
        ])
    }

    private func meowScript(asked: Bool) -> Script {
        Script.seq([
            { Script { self.meowIn = self.rand(150, 330); return false } },
            { self.toPosture(0, pace: asked ? 2 : 1) },
            { asked ? Script.empty() : self.turnTo([0, 1, 7]) },
            { self.sayAnim("meow", sound: "meow", at: 0.3, always: true) },
            { self.holdAnim("idle", 0.5) }
        ])
    }

    private func pointerPos() -> (Double, Double) { (s.x, s.y + 0.25 * h) }

    private func visitScript() -> Script {
        Script.seq([
            { self.goTo({ self.pointerPos() }, max: 2.2, stop: 0.85) },
            { Script { self.face(self.s.x, self.s.y + 0.25 * self.h); return false } },
            { self.holdAnim("idle", 0.4) },
            { self.toPosture(1) },
            { self.holdAnim("sit_loop", self.rand(2, 4)) },
            { (self.quietFor > 60 && self.chance(0.5)) ? self.meowScript(asked: false) : Script.empty() }
        ])
    }

    private func huntScript() -> Script {
        Script.seq([
            { self.goTo({ self.pointerPos() }, max: 3, stop: self.rand(2.2, 3)) },
            { self.stalkScript({ self.pointerPos() }, sec: self.rand(1, 2)) },
            { self.pounceScript({ self.pointerPos() }) },
            {
                let count = self.rng.nextInt(1, 4)
                return Script.repeatTimes(count) { idx in
                    Script.deferBuild {
                        self.face(self.s.x, self.s.y + 0.25 * self.h)
                        return self.onceAnim((count - idx) % 2 == 0 ? "tap_l" : "tap_r")
                    }
                }
            }
        ])
    }

    // MARK: - Autonomous scripts

    private func danceScript() -> Script {
        Script.seq([
            { self.turnTo([0, 1, 7]) },
            { Script { self.emitVoice("dance", always: true); return false } },
            { self.onceAnim("dance") },
            { self.holdAnim("idle", 0.6) }
        ])
    }

    private func wanderScript() -> Script {
        Script.deferBuild {
            let p = self.spot(2, 9)
            return Script.seq([
                { self.goTo(p.0, p.1, max: self.rand(1.5, 2.5)) },
                { self.chance(0.6) ? self.turnTo([0, 1, 7]) : Script.empty() },
                { self.holdAnim("idle", self.rand(0.6, 2.6)) }
            ])
        }
    }

    private func zoomiesScript() -> Script {
        Script.seq([
            {
                Script.repeatTimes(self.rng.nextInt(3, 6)) { _ in
                    let p = self.spot(4, 11)
                    return self.goTo(p.0, p.1, max: self.rand(8, 11))
                }
            },
            { self.holdAnim("idle", 1) }
        ])
    }

    private func napScript(_ sec: Double) -> Script {
        Script.seq([
            { self.turnTo([0, 1, 7]) },
            { self.toPosture(2) },
            { self.holdAnim("lie_loop", self.rand(2, 5)) },
            { self.toPosture(3) },
            { self.holdAnim("sleep", sec) },
            { self.toPosture(0) },
            { self.chance(0.5) ? self.onceAnim("stretch") : Script.empty() }
        ])
    }

    private func startleScript() -> Script {
        Script.seq([
            { self.turnTo([2, 6, 1, 7]) },
            { self.onceAnim("startle") },
            {
                guard self.chance(0.6) else { return Script.empty() }
                let p = self.spot(4, 8)
                return Script.seq([
                    { self.goTo(p.0, p.1, max: 10) },
                    { self.holdAnim("idle", 1) }
                ])
            }
        ])
    }

    private func stalkScript(_ prey: @escaping () -> (Double, Double), sec: Double) -> Script {
        Script.seq([
            { self.toPosture(0) },
            {
                var end: Double = -1
                return Script { [weak self] in
                    guard let self = self else { return false }
                    if end < 0 { end = self.clock + sec }
                    guard self.clock < end else { return false }
                    let p = prey()
                    self.face(p.0, p.1)
                    self.loopAnim("stalk", rate: 1)
                    return true
                }
            }
        ])
    }

    private func pounceScript(_ prey: @escaping () -> (Double, Double)) -> Script {
        Script.deferBuild { [weak self] in
            guard let self = self, let a = self.anims["pounce"] else { return Script.empty() }
            let p = prey()
            let x0 = self.x, y0 = self.y, dx = p.0 - self.x, dy = p.1 - self.y, d = hypot(dx, dy)
            let go = max(0, min(d - 0.55 * self.h, 3.2 * self.h)) / max(1, d)
            self.face(p.0, p.1)
            return self.onceAnim("pounce") { [weak self] in
                guard let self = self else { return false }
                let u = Brain.clamp((self.t / Double(a.frames) - 0.16) / 0.54, 0, 1)
                self.x = x0 + dx * go * u
                self.y = y0 + dy * go * u
                return true
            }
        }
    }

    // MARK: - Toys

    private func bringToy(_ kind: ToyKind, _ minR: Double, _ maxR: Double) {
        let p = spot(minR, maxR)
        toy = ToyState(kind: kind, x: p.0, y: p.1, facesLeft: p.0 < x)
        toyWait = rand(25, 60)
    }

    private func toyAt() -> (Double, Double) {
        if let t = toy { return (t.x, t.y) }
        return (x, y)
    }

    private func kickToy(_ speed: Double) {
        guard let t = toy, !t.held else { return }
        let a = angle + rand(-0.5, 0.5)
        t.vx = sin(a) * speed * h
        t.vy = cos(a) * speed * h * 0.7
    }

    private func playScript(_ kind: ToyKind) -> Script {
        Script.seq([
            { self.toPosture(0, pace: 1.5) },
            {
                Script {
                    if kind == .yarn { self.bringToy(kind, 2.5, 5) }
                    else if kind == .butterfly { self.bringToy(kind, 1.5, 3) }
                    else { self.bringToy(kind, 2.5, 6) }
                    if let t = self.toy { self.face(t.x, t.y) }
                    return false
                }
            },
            { self.holdAnim("idle", 0.7) },
            {
                switch kind {
                case .yarn: return self.yarnScript(sneak: true)
                case .mouse: return self.mousingScript()
                case .butterfly: return self.butterflyScript()
                case .box: return self.boxScript()
                case .cushion: return self.bedScript()
                }
            }
        ])
    }

    private func yarnScript(sneak: Bool) -> Script {
        Script.seq([
            {
                guard sneak else { return Script.empty() }
                return Script.seq([
                    { self.goTo({ self.toyAt() }, max: 2.5, stop: 2.2) },
                    { self.stalkScript({ self.toyAt() }, sec: self.rand(0.8, 1.6)) },
                    { self.pounceScript({ self.toyAt() }) },
                    { Script { self.kickToy(self.rand(3, 5)); return false } }
                ])
            },
            {
                Script.repeatTimes(self.rng.nextInt(3, 7)) { _ in
                    Script.deferBuild {
                        guard self.toy != nil else { return Script.empty() }
                        return Script.seq([
                            { self.goTo({ self.toyAt() }, max: 7, stop: 0.62) },
                            {
                                guard let t = self.toy else { return Script.empty() }
                                self.face(t.x, t.y)
                                let paw = self.chance(0.2) ? "both" : (self.chance(0.5) ? "tap_l" : "tap_r")
                                let pawFrames = Double(self.anims[paw]?.frames ?? 1)
                                var hit = false
                                return self.onceAnim(paw, rate: 1.15) {
                                    if !hit && self.t > pawFrames * 0.52 {
                                        hit = true
                                        if let ty = self.toy, hypot(ty.x - self.x, ty.y - self.y) < 1.1 * self.h {
                                            self.kickToy(self.rand(2.5, 6.5))
                                        }
                                    }
                                    return true
                                }
                            }
                        ])
                    }
                }
            },
            { self.goTo({ self.toyAt() }, max: 5, stop: 0.6) },
            {
                guard let t = self.toy, self.chance(0.6) else { return Script.empty() }
                t.vx = 0; t.vy = 0
                self.face(t.x, t.y)
                return Script.seq([
                    { self.holdAnim("grab", self.rand(1.5, 3)) },
                    { Script { self.kickToy(1.5); return false } }
                ])
            },
            { Script { self.toy?.life = 5; return false } }
        ])
    }

    private func mousingScript() -> Script {
        Script.seq([
            { self.stalkScript({ self.toyAt() }, sec: 0.9) },
            {
                var end: Double = -1
                return Script { [weak self] in
                    guard let self = self, self.toy != nil else { return false }
                    if end < 0 { end = self.clock + self.rand(3.5, 7) }
                    guard self.clock < end else { return false }
                    let p = self.toyAt()
                    if hypot(p.0 - self.x, p.1 - self.y) > 0.8 * self.h {
                        self.headToward(p.0, p.1, max: 6.2)
                    } else {
                        self.face(p.0, p.1)
                        self.loopAnim("walk", rate: 1)
                    }
                    return true
                }
            },
            {
                Script.deferBuild {
                    guard let t = self.toy else { return Script.empty() }
                    t.alive = false
                    return Script.seq([
                        { self.goTo({ self.toyAt() }, max: 3, stop: 1.9) },
                        { self.stalkScript({ self.toyAt() }, sec: self.rand(0.8, 1.4)) },
                        { self.pounceScript({ self.toyAt() }) },
                        {
                            guard let t2 = self.toy else { return Script.empty() }
                            t2.vx = 0; t2.vy = 0
                            return Script.seq([
                                { self.holdAnim("grab", self.rand(1, 2)) },
                                { self.onceAnim("tap_l") }
                            ])
                        },
                        {
                            guard let t3 = self.toy else { return Script.empty() }
                            t3.alive = true; t3.life = 1.2
                            return self.holdAnim("idle", 0.8)
                        }
                    ])
                }
            }
        ])
    }

    private func butterflyScript() -> Script {
        Script.seq([
            {
                Script.repeatTimes(self.rng.nextInt(2, 5)) { _ in
                    Script.deferBuild {
                        guard self.toy != nil else { return Script.empty() }
                        return Script.seq([
                            { self.goTo({ self.toyAt() }, max: 3, stop: 0.75) },
                            {
                                var end: Double = -1
                                return Script { [weak self] in
                                    guard let self = self, let t = self.toy else { return false }
                                    if end < 0 { end = self.clock + self.rand(0.5, 1.6) }
                                    guard self.clock < end else { return false }
                                    self.face(t.x, t.y)
                                    if hypot(t.x - self.x, t.y - self.y) > 1.2 * self.h {
                                        self.headToward(t.x, t.y, max: 2.4)
                                    } else {
                                        self.loopAnim("idle", rate: 1)
                                    }
                                    return true
                                }
                            },
                            {
                                guard let t = self.toy else { return Script.empty() }
                                self.face(t.x, t.y)
                                return Script.seq([
                                    { self.onceAnim("leap") },
                                    { Script { self.toy?.think = 0; return false } }
                                ])
                            }
                        ])
                    }
                }
            },
            { Script { self.toy?.life = 0.5; return false } },
            { self.turnTo([0, 1, 7]) },
            { self.toPosture(1) },
            { self.holdAnim("stare", self.rand(2, 4)) }
        ])
    }

    private func boxScript() -> Script {
        Script.deferBuild { [weak self] in
            guard let self = self, let t = self.toy else { return Script.empty() }
            let side: Double = self.x < t.x ? -1 : 1
            return Script.seq([
                { self.goTo(t.x + side * 1.15 * self.h, t.y + 0.05 * self.h, max: 2.6) },
                {
                    guard let t2 = self.toy else { return Script.empty() }
                    self.face(t2.x, t2.y)
                    return self.holdAnim("idle", self.rand(0.6, 1.4))
                },
                {
                    guard self.toy != nil, let leapClip = self.anims["leap"] else { return Script.empty() }
                    let x0 = self.x, y0 = self.y
                    return self.onceAnim("leap") {
                        guard let t3 = self.toy else { return false }
                        let u = Brain.clamp((self.t / Double(leapClip.frames) - 0.2) / 0.58, 0, 1)
                        self.x = Brain.lerp(x0, t3.x, u)
                        self.y = Brain.lerp(y0, t3.y, u)
                        if u > 0.55 { self.inBox = true }
                        return true
                    }
                },
                {
                    Script {
                        guard let t4 = self.toy else { return false }
                        self.inBox = true; self.x = t4.x; self.y = t4.y; self.want = 0
                        return false
                    }
                },
                {
                    Script {
                        guard self.dir != 0 else { return false }
                        self.loopAnim("idle", rate: 1)
                        return true
                    }
                },
                { self.onceAnim("sit") },
                { Script { self.posture = 1; return false } },
                { self.holdAnim("sit_loop", self.rand(2, 4)) },
                {
                    Script.repeatTimes(self.rng.nextInt(1, 4)) { _ in
                        Script.seq([
                            { self.duckScript(0.46, 0.35) },
                            { self.holdAnim("sit_loop", self.rand(1, 2.5)) },
                            { self.duckScript(0.22, 0.5) },
                            { self.holdAnim("sit_loop", self.rand(0.8, 2)) },
                            { self.duckScript(0, 0.18) },
                            { self.holdAnim("sit_loop", self.rand(1.5, 4)) }
                        ])
                    }
                },
                { self.leaveBoxScript() },
                { Script { self.toy?.life = 2; return false } },
                { self.holdAnim("idle", 0.6) }
            ])
        }
    }

    private func duckScript(_ depth: Double, _ sec: Double) -> Script {
        var startedDuck = false
        var a: Double = 0
        var u: Double = 0
        return Script { [weak self] in
            guard let self = self else { return false }
            if !startedDuck { startedDuck = true; a = self.sink; u = 0 }
            if u < 1 {
                self.sink = Brain.lerp(a, depth, u * u * (3 - 2 * u))
                self.loopAnim("sit_loop", rate: 1)
                u += self.dt / sec
                return true
            }
            self.sink = depth
            return false
        }
    }

    private func leaveBoxScript() -> Script {
        Script.seq([
            { self.duckScript(0, 0.12) },
            {
                if self.posture == 1 {
                    self.posture = 0
                    return self.onceAnim("sit", rate: -2)
                }
                self.posture = 0
                return Script.empty()
            },
            {
                guard let leapClip = self.anims["leap"] else { self.inBox = false; return Script.empty() }
                let side: Double = (self.x + 1.3 * self.h > self.s.right - 0.9 * self.h) ? -1
                    : (self.x - 1.3 * self.h < self.s.left + 0.9 * self.h) ? 1
                    : (self.s.x > self.x ? 1 : -1)
                let x0 = self.x, y0 = self.y
                self.want = side > 0 ? 1 : 7
                return self.onceAnim("leap", rate: 1.2) {
                    let u = Brain.clamp((self.t / Double(leapClip.frames) - 0.2) / 0.58, 0, 1)
                    self.x = x0 + side * 1.15 * self.h * u
                    self.y = y0 + 0.16 * self.h * u
                    if u > 0.45 { self.inBox = false }
                    return true
                }
            },
            { Script { self.inBox = false; return false } }
        ])
    }

    private func bedScript() -> Script {
        Script.seq([
            { self.goTo({ self.toyAt() }, max: 2, stop: 0) },
            { self.toy == nil ? Script.empty() : self.turnTo([0, 7]) },
            {
                var initPurr = false
                return Script { [weak self] in
                    guard let self = self, let p = self.anims["purr"], self.toy != nil else { return false }
                    if !initPurr { initPurr = true; self.t = 0; self.name = "purr" }
                    guard self.t < Double(p.frames - 1) else { return false }
                    self.loopAnim("purr", rate: 1)
                    return true
                }
            },
            { self.napScript(self.rand(20, 45)) },
            {
                let p = self.spot(1.6, 3)
                return self.goTo(p.0, p.1, max: 2)
            },
            { Script { self.toy?.life = 1; return false } }
        ])
    }

    // MARK: - Toy physics & shake detector

    private func stepToy() {
        guard let t = toy else { return }
        let used = doing == t.kind.rawValue.lowercased()
        t.age += dt
        if inBox && t.kind == .box { t.life = max(t.life, 1) }
        if !t.held && (!used || t.life < 8) { t.life -= dt }
        if t.life < 0 { t.leaving = true }
        t.pop = Brain.clamp(t.pop + (t.leaving ? -dt / 0.35 : dt / 0.3), 0, 1)
        if t.leaving && t.pop <= 0 { toy = nil; return }
        let r = 0.165 * unit
        if t.held {
            let ox = t.x
            t.x = s.x; t.y = s.y + r
            t.turn += (t.x - ox) / r
            return
        }
        if t.kind == .yarn {
            let slow = exp(-dt * 1.5)
            t.vx *= slow; t.vy *= slow
            if hypot(t.vx, t.vy) < 0.12 * h { t.vx = 0; t.vy = 0 }
            t.x += t.vx * dt; t.y += t.vy * dt
            t.turn += (t.vx + t.vy * 0.3) * dt / r
            let lx = s.left + r, rx = s.right - r * 1.2, ty = s.top + 2 * r, by = s.bottom - r * 0.4
            if t.x < lx { t.x = lx; t.vx = abs(t.vx) * 0.7 }
            if t.x > rx { t.x = rx; t.vx = -abs(t.vx) * 0.7 }
            if t.y < ty { t.y = ty; t.vy = abs(t.vy) * 0.7 }
            if t.y > by { t.y = by; t.vy = -abs(t.vy) * 0.7 }
        } else if t.kind == .mouse && t.alive {
            let away = hypot(t.x - x, t.y - y)
            t.think -= dt
            if t.think < 0 || hypot(t.aimX - t.x, t.aimY - t.y) < 0.3 * h {
                t.think = rand(0.5, 1.3)
                let a = atan2(t.y - y, t.x - x) + rand(-1.2, 1.2)
                t.aimX = t.x + cos(a) * 4 * h
                t.aimY = t.y + sin(a) * 3 * h
                var kx = t.aimX, ky = t.aimY
                keep(&kx, &ky)
                if hypot(kx - t.aimX, ky - t.aimY) > 2 * h {
                    t.aimX = Brain.lerp(s.left, s.right, rand(0.25, 0.75))
                    t.aimY = Brain.lerp(s.top, s.bottom, rand(0.35, 0.8))
                } else {
                    t.aimX = kx; t.aimY = ky
                }
            }
            let d = max(1, hypot(t.aimX - t.x, t.aimY - t.y))
            let v = (away < 2.2 * h ? 5.4 : 2.6) * h
            let k = 1 - exp(-dt / 0.12)
            t.vx = Brain.lerp(t.vx, (t.aimX - t.x) / d * v, k)
            t.vy = Brain.lerp(t.vy, (t.aimY - t.y) / d * v, k)
            t.x += t.vx * dt; t.y += t.vy * dt
            keep(&t.x, &t.y)
            t.turn += dt
            if abs(t.vx) > 0.4 * h { t.facesLeft = t.vx < 0 }
        } else if t.kind == .butterfly {
            t.think -= dt
            if t.think < 0 {
                t.think = rand(1.2, 2.6)
                let a = rng.nextDouble() * 6.28
                t.aimX = x + cos(a) * rand(0.9, 2.2) * h
                t.aimY = y + sin(a) * rand(0.5, 1.4) * h
                keep(&t.aimX, &t.aimY)
            }
            let k = 1 - exp(-dt / 0.5)
            t.vx = Brain.lerp(t.vx, (t.aimX - t.x) * 1.6 + sin(t.age * 5) * 0.7 * h, k)
            t.vy = Brain.lerp(t.vy, (t.aimY - t.y) * 1.6, k)
            t.x += t.vx * dt; t.y += t.vy * dt
            if t.leaving { t.y -= 3 * h * dt }
            t.turn += dt
        }
    }

    /// Counts quick left-right reversals. 0 none, 1 gentle, 2 hard.
    private func shake(dx: Double, dt: Double, dpi: Double) -> Int {
        swingTime += dt
        var found = 0
        if dx != 0 {
            let sg = dx > 0 ? 1 : -1
            if sg != swingSign {
                if abs(swing) > 18 * dpi && swingTime < 0.4 {
                    swings.append((clock, abs(swing) / dpi))
                } else {
                    swings.removeAll()
                }
                swing = 0; swingTime = 0; swingSign = sg
                while let first = swings.first, clock - first.0 > 1.1 {
                    swings.removeFirst()
                }
                if swings.count >= 5 {
                    let sum = swings.reduce(0) { $0 + $1.1 }
                    let v = sum / max(0.2, clock - swings[0].0 + 0.1)
                    found = (v > 2400 && swings.count >= 6) ? 2 : (v < 2400 ? 1 : 0)
                }
            }
            swing += dx
        }
        return found
    }
}
