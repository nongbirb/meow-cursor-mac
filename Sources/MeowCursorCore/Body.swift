import Foundation
import Compression

/// One movement: where every bone is, 50 times a second. Frames and Fps are the beat it was animated to.
public final class Clip {
    public let name: String
    public let count: Int
    public let frames: Int
    public let fps: Int
    public let loop: Bool
    public let seconds: Float
    public let data: [Float]

    public init(name: String, count: Int, frames: Int, fps: Int, loop: Bool, seconds: Float, data: [Float]) {
        self.name = name
        self.count = count
        self.frames = frames
        self.fps = fps
        self.loop = loop
        self.seconds = seconds
        self.data = data
    }
}

public struct DittoFaceMesh {
    public let verts: [Float]
    public let boneOf: [UInt8]
    public let tris: [UInt32]
}

/// Her body and bones from assets/*.bin. A pose is ten numbers per bone: place (3), turn quaternion (4), stretch (3).
public final class Body {
    public static let standing: Double = 1.171875
    public static let tilt: Double = 0.4539905
    public static let vertStride: Int = 13 // floats per vertex: pos 3, fur fields 5, material 1, weights 4

    public let id: String
    public let head: Int
    public let inkRim: Bool
    public let bones: [String]
    public let inverse: [Float]
    public let verts: [Float]
    public let boneOf: [UInt8]
    public let tris: [UInt32]
    public let clips: [String: Clip]
    public let faceBone: [Bool]
    private var sets: [String: [Int]] = [:]

    public var poseSize: Int { bones.count * 10 }

    public enum BodyError: Error {
        case decompressionFailed
        case invalidMagic
        case resourceNotFound(String)
        case truncated
    }

    public init(compressedData: Data, inkRim: Bool = false, id: String = "cat") throws {
        self.id = id
        self.inkRim = inkRim

        let raw = try Body.inflateRawDeflate(compressedData)
        var cursor = BinaryCursor(data: raw)

        let magic = try cursor.readBytes(4)
        guard String(bytes: magic, encoding: .ascii) == "CAT3" else {
            throw BodyError.invalidMagic
        }

        let nb = Int(try cursor.readInt32())
        let nv = Int(try cursor.readInt32())
        let nt = Int(try cursor.readInt32())

        var boneNames: [String] = []
        boneNames.reserveCapacity(nb)
        var inv = [Float](repeating: 0, count: nb * 12)
        for b in 0..<nb {
            boneNames.append(try cursor.readShortString())
            let floats = try cursor.readFloats(12)
            for k in 0..<12 { inv[b * 12 + k] = floats[k] }
        }
        self.bones = boneNames
        self.inverse = inv
        self.verts = try cursor.readFloats(nv * Body.vertStride)
        self.boneOf = try cursor.readBytes(nv * 4)
        let triInts = try cursor.readInt32Array(nt)
        self.tris = triInts.map { UInt32(bitPattern: $0) }

        let clipCount = Int(try cursor.readInt32())
        var clipDict: [String: Clip] = [:]
        clipDict.reserveCapacity(clipCount)
        for _ in 0..<clipCount {
            let name = try cursor.readShortString()
            let count = Int(try cursor.readInt32())
            let loop = (try cursor.readUInt8()) != 0
            let seconds = try cursor.readFloat32()
            let frames = Int(try cursor.readUInt16())
            let fps = Int(try cursor.readUInt8())
            let data = try cursor.readFloats(count * nb * 10)
            clipDict[name] = Clip(name: name, count: count, frames: frames, fps: fps, loop: loop, seconds: seconds, data: data)
        }
        self.clips = clipDict
        self.head = boneNames.firstIndex(of: "head") ?? -1
        self.faceBone = boneNames.map { n in
            n.hasPrefix("eye") || n.hasPrefix("pup") || n.hasPrefix("mouth")
        }

        registerSet("head", prefixes: ["head", "ear.", "eyes", "pupils", "mouth"])
        registerSet("neck", prefixes: ["neck", "head", "ear.", "eyes", "pupils", "mouth"])
        for i in 1...6 {
            let tName = "tail\(i)"
            if boneNames.contains(tName) {
                let tailGroup = (i...6).map { "tail\($0)" }
                registerSet(tName, prefixes: tailGroup)
            }
        }
    }

    private func registerSet(_ name: String, prefixes: [String]) {
        guard bones.contains(name) else { return }
        var indices: [Int] = []
        for (b, bName) in bones.enumerated() {
            if prefixes.contains(where: { bName.hasPrefix($0) }) {
                indices.append(b)
            }
        }
        if !indices.isEmpty {
            sets[name] = indices
        }
    }

    public static func fromResource(_ resourceName: String, inkRim: Bool, id: String) throws -> Body {
        guard let url = ResourceLoader.url(forResource: resourceName) else {
            throw BodyError.resourceNotFound(resourceName)
        }
        let data = try Data(contentsOf: url)
        return try Body(compressedData: data, inkRim: inkRim, id: id)
    }

    public static func loadCast() throws -> [String: Body] {
        var cast: [String: Body] = [:]
        for ch in CharacterInfo.all {
            cast[ch.id] = try fromResource(ch.resource, inkRim: ch.inkRim, id: ch.id)
        }
        return cast
    }

    /// Raw RFC 1951 DEFLATE decompression (matches .NET DeflateStream).
    private static func inflateRawDeflate(_ compressed: Data) throws -> Data {
        let dummyStream = UnsafeMutablePointer<compression_stream>.allocate(capacity: 1)
        memset(dummyStream, 0, MemoryLayout<compression_stream>.size)
        defer { dummyStream.deallocate() }
        var status = compression_stream_init(dummyStream, COMPRESSION_STREAM_DECODE, COMPRESSION_ZLIB)
        guard status != COMPRESSION_STATUS_ERROR else {
            throw BodyError.decompressionFailed
        }
        defer { compression_stream_destroy(dummyStream) }

        let dstBufferSize = 65536
        let dstBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: dstBufferSize)
        defer { dstBuffer.deallocate() }

        var output = Data()
        output.reserveCapacity(compressed.count * 4)

        try compressed.withUnsafeBytes { rawBuf in
            guard let base = rawBuf.bindMemory(to: UInt8.self).baseAddress else {
                throw BodyError.decompressionFailed
            }
            dummyStream.pointee.src_ptr = base
            dummyStream.pointee.src_size = compressed.count

            repeat {
                dummyStream.pointee.dst_ptr = dstBuffer
                dummyStream.pointee.dst_size = dstBufferSize
                status = compression_stream_process(dummyStream, Int32(COMPRESSION_STREAM_FINALIZE.rawValue))
                let produced = dstBufferSize - dummyStream.pointee.dst_size
                if produced > 0 {
                    output.append(dstBuffer, count: produced)
                }
                if status == COMPRESSION_STATUS_ERROR {
                    throw BodyError.decompressionFailed
                }
            } while status == COMPRESSION_STATUS_OK
        }
        return output
    }

    /// The pose at part t (0..1) of a clip.
    public func sample(_ clipName: String, t: Double, into pose: inout [Float]) {
        guard let c = clips[clipName] else { return }
        let n = poseSize
        let f: Double
        let a: Int
        let b: Int
        if c.loop {
            let tt = t - floor(t)
            f = tt * Double(c.count)
            a = Int(f) % c.count
            b = (a + 1) % c.count
        } else {
            f = max(0, min(1, t)) * Double(c.count - 1)
            a = Int(f)
            b = min(a + 1, c.count - 1)
        }
        let startA = a * n
        for i in 0..<n {
            pose[i] = c.data[startA + i]
        }
        mix(&pose, toward: c.data, at: b * n, k: Float(f - floor(f)))
    }

    /// Moves pose towards another one by k (0..1).
    public func mix(_ pose: inout [Float], toward to: [Float], at: Int, k: Float) {
        if k <= 0 { return }
        var o = 0
        let count = pose.count
        while o < count {
            let q = at + o
            let swap = (pose[o + 7] < 0.3) != (to[q + 7] < 0.3)
            for i in 0..<3 {
                pose[o + i] += (to[q + i] - pose[o + i]) * k
                if swap {
                    if k >= 0.5 { pose[o + 7 + i] = to[q + 7 + i] }
                } else {
                    pose[o + 7 + i] += (to[q + 7 + i] - pose[o + 7 + i]) * k
                }
            }
            var dot: Float = 0
            for i in 3..<7 { dot += pose[o + i] * to[q + i] }
            let s: Float = dot < 0 ? -k : k
            var len: Float = 0
            for i in 3..<7 {
                pose[o + i] = pose[o + i] * (1 - k) + to[q + i] * s
                len += pose[o + i] * pose[o + i]
            }
            let invLen = 1.0 / sqrt(max(len, 1e-9))
            for i in 3..<7 { pose[o + i] *= invLen }
            o += 10
        }
    }

    /// Turns a part of her about its own joint; the axis is in cat space (x left, y back, z up).
    public func turn(_ pose: inout [Float], set: String, angle: Double, ax: Double, ay: Double, az: Double) {
        guard let boneList = sets[set], let jointIdx = bones.firstIndex(of: set) else { return }
        let j = jointIdx * 10
        let px = pose[j], py = pose[j + 1], pz = pose[j + 2]
        let c = Float(cos(angle / 2)), s = Float(sin(angle / 2))
        let x = Float(ax) * s, y = Float(ay) * s, z = Float(az) * s
        for b in boneList {
            let o = b * 10
            let vx = pose[o] - px, vy = pose[o + 1] - py, vz = pose[o + 2] - pz
            let tx = 2 * (y * vz - z * vy)
            let ty = 2 * (z * vx - x * vz)
            let tz = 2 * (x * vy - y * vx)
            pose[o]     = px + vx + c * tx + y * tz - z * ty
            pose[o + 1] = py + vy + c * ty + z * tx - x * tz
            pose[o + 2] = pz + vz + c * tz + x * ty - y * tx
            let X = pose[o + 3], Y = pose[o + 4], Z = pose[o + 5], W = pose[o + 6]
            pose[o + 3] = c * X + x * W + y * Z - z * Y
            pose[o + 4] = c * Y - x * Z + y * W + z * X
            pose[o + 5] = c * Z + x * Y - y * X + z * W
            pose[o + 6] = c * W - x * X - y * Y - z * Z
        }
    }

    /// Pose -> three matrix rows per bone (96 vec4s = 384 floats), ready for the GPU.
    public func skin(_ pose: [Float], into rows: inout [Float]) {
        for b in 0..<bones.count {
            let o = b * 10, v = b * 12
            let x = pose[o + 3], y = pose[o + 4], z = pose[o + 5], w = pose[o + 6]
            let sx = pose[o + 7], sy = pose[o + 8], sz = pose[o + 9]
            for r in 0..<3 {
                let a: Float
                let d: Float
                let e: Float
                if r == 0 {
                    a = (1 - 2 * (y * y + z * z)) * sx
                    d = (2 * (x * y - z * w)) * sy
                    e = (2 * (x * z + y * w)) * sz
                } else if r == 1 {
                    a = (2 * (x * y + z * w)) * sx
                    d = (1 - 2 * (x * x + z * z)) * sy
                    e = (2 * (y * z - x * w)) * sz
                } else {
                    a = (2 * (x * z - y * w)) * sx
                    d = (2 * (y * z + x * w)) * sy
                    e = (1 - 2 * (x * x + y * y)) * sz
                }
                for k in 0..<4 {
                    rows[v + r * 4 + k] = a * inverse[v + k] + d * inverse[v + 4 + k] + e * inverse[v + 8 + k] + (k == 3 ? pose[o + r] : 0)
                }
            }
        }
    }

    /// Builds a flush 3D '• ‿ •' Ditto face overlay raycast directly onto this character's rest head mesh and bound to its head bone.
    public func buildDittoFaceMesh() -> DittoFaceMesh? {
        if id == "ditto" || head < 0 { return nil }
        var ex: Float = 0.118, ez: Float = 0.628, mz: Float = 0.556, mw: Float = 0.088
        var er: Float = 0.018, sr: Float = 0.0076, lift: Float = 0.012
        let matId: Float = (id == "cat") ? 4.0 : 6.0
        if id == "cat" {
            ex = 0.094; ez = 0.672; mz = 0.602; mw = 0.072; er = 0.0175; sr = 0.0075; lift = 0.014
        } else if id == "nyaoha" {
            ex = 0.104; ez = 0.660; mz = 0.576; mw = 0.074; er = 0.0175; sr = 0.0072; lift = 0.013
        } else if id == "rowlet" {
            ex = 0.138; ez = 0.618; mz = 0.532; mw = 0.098; er = 0.0185; sr = 0.0076; lift = 0.013
        }

        var vlist: [Float] = []
        var blist: [UInt8] = []
        var tlist: [UInt32] = []
        let hb = UInt8(head)

        var ftris: [Int] = []
        var i = 0
        while i < tris.count {
            let i0 = Int(tris[i]), i1 = Int(tris[i + 1]), i2 = Int(tris[i + 2])
            if !faceBone[Int(boneOf[i0 * 4])] && !faceBone[Int(boneOf[i1 * 4])] && !faceBone[Int(boneOf[i2 * 4])] {
                let z0 = verts[i0 * Body.vertStride + 2]
                let z1 = verts[i1 * Body.vertStride + 2]
                let z2 = verts[i2 * Body.vertStride + 2]
                if max(z0, max(z1, z2)) >= mz - 0.12 && min(z0, min(z1, z2)) <= ez + 0.12 {
                    ftris.append(i0); ftris.append(i1); ftris.append(i2)
                }
            }
            i += 3
        }

        func proj(_ px: Float, _ pz: Float, _ off: Float) -> (Float, Float, Float) {
            var bestY: Float = 1e9
            var nx: Float = 0, ny: Float = -1, nz: Float = 0
            var idx = 0
            while idx < ftris.count {
                let a = ftris[idx] * Body.vertStride
                let c = ftris[idx + 1] * Body.vertStride
                let d = ftris[idx + 2] * Body.vertStride
                let ax = verts[a], ay = verts[a + 1], az = verts[a + 2]
                let bx = verts[c], by = verts[c + 1], bz = verts[c + 2]
                let cx = verts[d], cy = verts[d + 1], cz = verts[d + 2]
                let v0x = cx - ax, v0z = cz - az
                let v1x = bx - ax, v1z = bz - az
                let v2x = px - ax, v2z = pz - az
                let den = v0x * v1z - v1x * v0z
                if abs(den) >= 1e-9 {
                    let u = (v2x * v1z - v1x * v2z) / den
                    let v = (v0x * v2z - v2x * v0z) / den
                    if u >= -1e-4 && v >= -1e-4 && u + v <= 1.0001 {
                        let y = ay + u * (cy - ay) + v * (by - ay)
                        if y < bestY {
                            bestY = y
                            let e1x = bx - ax, e1y = by - ay, e1z = bz - az
                            let e2x = cx - ax, e2y = cy - ay, e2z = cz - az
                            var tx = e1y * e2z - e1z * e2y
                            var ty = e1z * e2x - e1x * e2z
                            var tz = e1x * e2y - e1y * e2x
                            if ty > 0 { tx = -tx; ty = -ty; tz = -tz }
                            let len = sqrt(tx * tx + ty * ty + tz * tz)
                            if len > 1e-6 { nx = tx / len; ny = ty / len; nz = tz / len }
                        }
                    }
                }
                idx += 3
            }
            if bestY > 100 { bestY = -0.40 }
            let lx = nx * 0.55, ly = ny * 0.55 - 0.45, lz = nz * 0.55
            let ll = sqrt(lx * lx + ly * ly + lz * lz)
            return (px + lx / ll * off, bestY + ly / ll * off, pz + lz / ll * off)
        }

        func addV(_ p: (Float, Float, Float)) -> UInt32 {
            let vid = UInt32(vlist.count / Body.vertStride)
            vlist.append(contentsOf: [p.0, p.1, p.2, -0.05, -0.05, -0.05, -0.05, -0.05, matId, 1, 0, 0, 0])
            blist.append(contentsOf: [hb, 0, 0, 0])
            return vid
        }

        func addDisc(_ cx: Float, _ cz: Float, _ rx: Float, _ rz: Float, _ seg: Int) {
            let vc = addV(proj(cx, cz, lift))
            let first = UInt32(vlist.count / Body.vertStride)
            for k in 0..<seg {
                let a = 2.0 * Double.pi * Double(k) / Double(seg)
                _ = addV(proj(cx + Float(cos(a)) * rx, cz + Float(sin(a)) * rz, lift))
            }
            for k in 0..<seg {
                tlist.append(vc)
                tlist.append(first + UInt32(k))
                tlist.append(first + UInt32((k + 1) % seg))
            }
        }

        addDisc(-ex, ez, er, er * 1.05, 18)
        addDisc( ex, ez, er, er * 1.05, 18)

        let steps = 18
        var pts: [(Float, Float)] = []
        pts.reserveCapacity(steps + 1)
        for k in 0...steps {
            let t = Float(k) / Float(steps)
            let u = 1.0 - t
            let sx = u * u * (-mw) + t * t * mw
            let sz = u * u * (mz + 0.012) + 2 * u * t * (mz - 0.022) + t * t * (mz + 0.012)
            pts.append((sx, sz))
        }
        for k in 0..<steps {
            let dx = pts[k + 1].0 - pts[k].0
            let dz = pts[k + 1].1 - pts[k].1
            let dl = sqrt(dx * dx + dz * dz)
            let ox = -dz / dl * sr
            let oz = dx / dl * sr
            let v0 = addV(proj(pts[k].0 + ox, pts[k].1 + oz, lift))
            let v1 = addV(proj(pts[k].0 - ox, pts[k].1 - oz, lift))
            let v2 = addV(proj(pts[k + 1].0 - ox, pts[k + 1].1 - oz, lift))
            let v3 = addV(proj(pts[k + 1].0 + ox, pts[k + 1].1 + oz, lift))
            tlist.append(contentsOf: [v0, v1, v2, v0, v2, v3])
        }
        addDisc(pts[0].0, pts[0].1, sr, sr, 10)
        addDisc(pts[steps].0, pts[steps].1, sr, sr, 10)

        return DittoFaceMesh(verts: vlist, boneOf: blist, tris: tlist)
    }
}

struct BinaryCursor {
    let data: Data
    var offset: Int = 0

    mutating func readBytes(_ count: Int) throws -> [UInt8] {
        guard offset + count <= data.count else { throw Body.BodyError.truncated }
        let slice = data[offset..<(offset + count)]
        offset += count
        return [UInt8](slice)
    }

    mutating func readUInt8() throws -> UInt8 {
        guard offset + 1 <= data.count else { throw Body.BodyError.truncated }
        let v = data[offset]
        offset += 1
        return v
    }

    mutating func readUInt16() throws -> UInt16 {
        let b = try readBytes(2)
        return UInt16(b[0]) | (UInt16(b[1]) << 8)
    }

    mutating func readInt32() throws -> Int32 {
        let b = try readBytes(4)
        let u = UInt32(b[0]) | (UInt32(b[1]) << 8) | (UInt32(b[2]) << 16) | (UInt32(b[3]) << 24)
        return Int32(bitPattern: u)
    }

    mutating func readFloat32() throws -> Float {
        Float(bitPattern: UInt32(bitPattern: try readInt32()))
    }

    mutating func readFloats(_ count: Int) throws -> [Float] {
        let byteCount = count * 4
        guard offset + byteCount <= data.count else { throw Body.BodyError.truncated }
        var out = [Float](repeating: 0, count: count)
        data.withUnsafeBytes { raw in
            let src = raw.baseAddress!.advanced(by: offset)
            out.withUnsafeMutableBytes { dst in
                dst.copyMemory(from: UnsafeRawBufferPointer(start: src, count: byteCount))
            }
        }
        offset += byteCount
        return out
    }

    mutating func readInt32Array(_ count: Int) throws -> [Int32] {
        let byteCount = count * 4
        guard offset + byteCount <= data.count else { throw Body.BodyError.truncated }
        var out = [Int32](repeating: 0, count: count)
        data.withUnsafeBytes { raw in
            let src = raw.baseAddress!.advanced(by: offset)
            out.withUnsafeMutableBytes { dst in
                dst.copyMemory(from: UnsafeRawBufferPointer(start: src, count: byteCount))
            }
        }
        offset += byteCount
        return out
    }

    mutating func readShortString() throws -> String {
        let len = Int(try readUInt8())
        let bytes = try readBytes(len)
        return String(bytes: bytes, encoding: .ascii) ?? ""
    }

    /// .NET BinaryReader.ReadString() uses 7-bit encoded length prefix + UTF-8.
    mutating func readDotNetString() throws -> String {
        var len = 0
        var shift = 0
        while true {
            let b = try readUInt8()
            len |= Int(b & 0x7F) << shift
            if (b & 0x80) == 0 { break }
            shift += 7
        }
        let bytes = try readBytes(len)
        return String(bytes: bytes, encoding: .utf8) ?? ""
    }
}
