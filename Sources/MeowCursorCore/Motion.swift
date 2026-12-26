import Foundation

/// Turns what the brain decides into a pose. Steps follow the distance covered, one movement melts into the next,
/// the head looks first and the tail swings behind.
public final class Motion {
    private final class Layer {
        let clip: Clip
        var t: Double = 0
        var w: Double = 0
        var leaving: Bool = false
        init(clip: Clip) { self.clip = clip }
    }

    public private(set) var body: Body
    private var a: [Float] = []
    private var b: [Float] = []
    private var layers: [Layer] = []
    private var phase: Double = 0
    private var idle: Double = 0
    private var run: Double = 0
    private var going: Double = 0
    private var look: Double = 0
    private var lookV: Double = 0
    private var sway: Double = 0
    private var swayV: Double = 0
    private var lastX: Double = .nan
    private var lastY: Double = 0

    public var pose: [Float] = []
    public var angle: Double = 0
    public var headX: Float = 0
    public var headY: Float = 0

    public init(body: Body) {
        self.body = body
        self.pose = [Float](repeating: 0, count: body.poseSize)
        self.a = [Float](repeating: 0, count: body.poseSize)
        self.b = [Float](repeating: 0, count: body.poseSize)
        body.sample("idle", t: 0, into: &pose)
    }

    public func use(_ next: Body) {
        if body === next { return }
        body = next
        pose = [Float](repeating: 0, count: body.poseSize)
        a = [Float](repeating: 0, count: body.poseSize)
        b = [Float](repeating: 0, count: body.poseSize)
        layers.removeAll()
        body.sample("idle", t: 0, into: &pose)
    }

    public static func wrap(_ v: Double) -> Double {
        v - 2 * Double.pi * floor(v / (2 * Double.pi) + 0.5)
    }

    /// A soft spring that settles without swinging past.
    public static func spring(_ x: inout Double, _ v: inout Double, to: Double, speed: Double, dt: Double) {
        let e = exp(-speed * dt)
        let d = x - to
        let k = (v + speed * d) * dt
        v = (v - speed * k) * e
        x = to + (d + k) * e
    }

    private static func ease(_ x: Double) -> Double {
        let c = max(0, min(1, x))
        return c * c * (3 - 2 * c)
    }

    private static func limit(_ v: Double, _ m: Double) -> Double {
        max(-m, min(m, v))
    }

    /// u: px per art unit.
    public func step(dt: Double, brain n: Brain, u: Double) {
        if lastX.isNaN { lastX = n.x; lastY = n.y }
        let gx = (n.x - lastX) / dt / u
        let gy = (n.y - lastY) / dt / u / Body.tilt
        lastX = n.x
        lastY = n.y
        let turn = Motion.wrap(n.aim - n.angle)
        let gaze = abs(n.gaze) < 1.9 ? Motion.limit(n.gaze, 0.6) : 0
        go(dt: dt, v: hypot(gx, gy), name: n.name, t: n.t, all: false, angle: n.angle, spin: n.spin, lookTo: abs(turn) > 0.15 ? Motion.limit(turn * 0.55, 0.7) : gaze)
    }

    /// For the settings window: one movement at an exact moment, seen from any side.
    public func preview(dt: Double, clip: String, t: Double, angle: Double, spin: Double) {
        go(dt: dt, v: 0, name: clip, t: t, all: true, angle: angle, spin: spin, lookTo: 0)
    }

    private func go(dt: Double, v: Double, name: String, t: Double, all: Bool, angle: Double, spin: Double, lookTo: Double) {
        self.angle = angle
        Motion.spring(&look, &lookV, to: lookTo, speed: 12, dt: dt)
        Motion.spring(&sway, &swayV, to: Motion.limit(-spin * 0.16, 1.3), speed: 11, dt: dt)

        let r0 = Motion.ease((v - 0.9) / 1.6)
        let m0 = Motion.ease((v - 0.04) / 0.4)
        run += (r0 - run) * (1 - exp(-dt / 0.07))
        going += (m0 - going) * (1 - exp(-dt / 0.06))
        phase += dt * max(0.7 * going, min(2.6 + 1.5 * run, v / (0.284 + 0.60 * run)))
        if let idleClip = body.clips["idle"] {
            idle += dt / Double(idleClip.seconds)
        }
        body.sample("idle", t: idle, into: &pose)
        if going > 0.001 {
            body.sample("walk", t: phase, into: &a)
            if run > 0.001 {
                body.sample("run", t: phase, into: &b)
                body.mix(&a, toward: b, at: 0, k: Float(run))
            }
            body.mix(&pose, toward: a, at: 0, k: Float(going))
        }

        var top = layers.last
        if !all && (name == "idle" || name == "walk" || name == "run") {
            for l in layers { l.leaving = true }
        } else if let targetClip = body.clips[name] {
            var hop: Double = (top == nil || top!.clip.name != name) ? 99 : t - top!.t
            if hop < 99 && top!.clip.loop {
                hop -= Double(top!.clip.frames) * (hop / Double(top!.clip.frames)).rounded()
            }
            if top == nil || top!.leaving || abs(hop) > 3.5 {
                if top != nil && layers.count > 5 { layers.removeFirst() }
                let nl = Layer(clip: targetClip)
                layers.append(nl)
                top = nl
            }
            top!.t = t
        }

        for l in layers {
            if l !== top || l.leaving {
                l.t += dt * Double(l.clip.fps) * (l.clip.loop ? 1 : 0)
            }
            let rate = l.leaving ? -0.24 : (l.clip.loop || layers.count > 1 || l.clip.name == "startle" ? 0.32 : 0.16)
            l.w = max(0, min(1, l.w + dt / rate))
            if l.w <= 0 { continue }
            let normT = l.clip.loop ? l.t / Double(l.clip.frames) : l.t / Double(max(1, l.clip.frames - 1))
            body.sample(l.clip.name, t: normT, into: &a)
            body.mix(&pose, toward: a, at: 0, k: Float(Motion.ease(l.w)))
        }

        layers.removeAll { $0.leaving && $0.w <= 0 }
        if let full = layers.lastIndex(where: { $0.w >= 1 && !$0.leaving }), full > 0 {
            layers.removeSubrange(0..<full)
        }

        let calm: Double
        if layers.isEmpty {
            calm = 1
        } else {
            let maxBlend = layers.map { l in
                Motion.ease(l.w) * (l.clip.name == "sit_loop" || l.clip.name == "loaf" ? 0.15 : 0.85)
            }.max() ?? 0
            calm = 1 - maxBlend
        }

        body.turn(&pose, set: "neck", angle: look * 0.4 * calm, ax: 0, ay: 0, az: 1)
        body.turn(&pose, set: "head", angle: look * 0.6 * calm, ax: 0, ay: 0, az: 1)
        for i in 1...6 {
            body.turn(&pose, set: "tail\(i)", angle: sway * 0.19 * calm, ax: 0, ay: 0, az: 1)
        }

        if body.head >= 0 {
            let h = body.head * 10
            let x = pose[h + 3], y = pose[h + 4], z = pose[h + 5], w = pose[h + 6]
            let px = pose[h] + 0.11 * 2 * (x * y - z * w)
            let py = pose[h + 1] + 0.11 * (1 - 2 * (x * x + z * z))
            let pz = pose[h + 2] + 0.11 * 2 * (y * z + x * w)
            let c = Float(cos(angle)), s = Float(sin(angle))
            headX = px * c - py * s
            headY = -((px * s + py * c) * Float(Body.tilt) + pz * 0.8910065)
        }
    }
}
