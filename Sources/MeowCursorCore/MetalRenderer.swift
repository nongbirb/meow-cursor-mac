import Foundation
import Metal
import CoreGraphics
import simd

/// Uniform structs shared with Metal shaders.
private struct CatVertUniforms {
    var turn: SIMD2<Float>
    var shift: SIMD2<Float>
}

private struct CatFragUniforms {
    var base: SIMD4<Float>
    var mark: SIMD4<Float>
    var mark2: SIMD4<Float>
    var eye: SIMD4<Float>
    var pattern: Int32
    var bib: Int32
    var _pad0: Int32 = 0
    var _pad1: Int32 = 0
}

private struct BlurUniforms {
    var d: SIMD2<Float>
}

private struct MixUniforms {
    var u: SIMD2<Float>
    var px: SIMD2<Float>
    var ss: Int32
    var inkRim: Int32
    var lod: Float
    var _pad: Float = 0
}

private let metalShaderSource = """
#include <metal_stdlib>
using namespace metal;

constant float S = 0.4539905;
constant float C = 0.8910065;

struct CatVertUniforms {
    float2 turn;
    float2 shift;
};

struct CatFragUniforms {
    float4 base;
    float4 mark;
    float4 mark2;
    float4 eye;
    int pattern;
    int bib;
    int _pad0;
    int _pad1;
};

struct BlurUniforms {
    float2 d;
};

struct MixUniforms {
    float2 u;
    float2 px;
    int ss;
    int inkRim;
    float lod;
    float _pad;
};

struct CatVOut {
    float4 pos [[position]];
    float4 a0;
    float2 a1;
    float far;
};

struct CatFOut {
    float4 color [[color(0)]];
    float far [[color(1)]];
};

static inline float3 skinPos(uint vid, device const float* verts, device const uchar4* boneOf, device const float4* bone, float2 turn) {
    uint baseIdx = vid * 13;
    float4 q = float4(verts[baseIdx], verts[baseIdx + 1], verts[baseIdx + 2], 1.0);
    float4 w = float4(verts[baseIdx + 9], verts[baseIdx + 10], verts[baseIdx + 11], verts[baseIdx + 12]);
    uchar4 b = boneOf[vid];
    float4 r0 = float4(0.0), r1 = float4(0.0), r2 = float4(0.0);
    for (int i = 0; i < 4; i++) {
        uint k = uint(b[i]) * 3;
        r0 += bone[k] * w[i];
        r1 += bone[k + 1] * w[i];
        r2 += bone[k + 2] * w[i];
    }
    float3 v = float3(dot(r0, q), dot(r1, q), dot(r2, q));
    return float3(v.x * turn.x - v.y * turn.y, v.x * turn.y + v.y * turn.x, v.z);
}

static inline float4 placePos(float3 v, float2 shift) {
    float z_gl = (v.y * C - v.z * S) * 0.2;
    return float4((v.x + shift.x) / 1.5, (v.y * S + v.z * C + shift.y + 0.78) / 1.2 - 1.0, z_gl * 0.5 + 0.5, 1.0);
}

vertex CatVOut cat_vertex(
    uint vid [[vertex_id]],
    device const float* verts [[buffer(0)]],
    device const uchar4* boneOf [[buffer(1)]],
    device const float4* bone [[buffer(2)]],
    constant CatVertUniforms& u [[buffer(3)]]
) {
    CatVOut out;
    uint baseIdx = vid * 13;
    float3 v = skinPos(vid, verts, boneOf, bone, u.turn);
    out.a0 = float4(verts[baseIdx + 3], verts[baseIdx + 4], verts[baseIdx + 5], verts[baseIdx + 6]);
    out.a1 = float2(verts[baseIdx + 7], verts[baseIdx + 8]);
    out.far = v.y * C - v.z * S;
    out.pos = placePos(v, u.shift);
    return out;
}

static inline float luma(float3 c) { return dot(c, float3(0.3, 0.59, 0.11)); }
static inline float onField(float v) { return smoothstep(-0.002, 0.002, v); }

fragment CatFOut cat_fragment(CatVOut in [[stage_in]], constant CatFragUniforms& u [[buffer(0)]]) {
    int m = int(in.a1.y + 0.5);
    float3 c = u.base.rgb;
    if (m == 0) {
        if (u.pattern == 1) c = mix(c, u.mark.rgb, onField(in.a0.x));
        else if (u.pattern == 3) c = mix(c, u.mark.rgb, onField(in.a0.w));
        else if (u.pattern == 2) {
            c = mix(c, u.mark.rgb, onField(in.a0.y));
            c = mix(c, u.mark2.rgb, onField(in.a0.z));
        }
        if (u.bib == 1) c = mix(c, float3(1.0, 0.984, 0.957), onField(in.a1.x));
    }
    else if (m == 1) c = u.eye.rgb;
    else if (m == 2) c = float3(0.043, 0.039, 0.043);
    else if (m == 3) c = float3(0.878, 0.282, 0.306);
    else if (m == 4) c = luma(u.base.rgb) < 0.3 ? u.eye.rgb : (luma(u.base.rgb) < 0.4 ? u.base.rgb + 0.353 : float3(0.169, 0.114, 0.086));
    else if (m == 5) c = float3(1.0);
    else if (m == 6) c = float3(0.215, 0.135, 0.095);
    else if (m == 7) c = float3(0.985, 0.785, 0.815);
    else if (m == 8) c = float3(0.975, 0.705, 0.750);
    else if (m == 9) c = float3(0.715, 0.905, 0.992);
    else if (m == 10) c = float3(0.395, 0.695, 0.235);
    else if (m == 11) c = float3(0.165, 0.345, 0.105);
    else if (m == 12) c = float3(0.765, 0.895, 0.675);
    else if (m == 13) c = float3(0.880, 0.295, 0.545);
    else if (m == 14) c = float3(0.968, 0.605, 0.755);
    else if (m == 15) c = float3(0.960, 0.525, 0.655);
    else if (m == 16) c = float3(0.585, 0.215, 0.325);
    else if (m == 17) c = float3(0.860, 0.855, 0.850);
    else if (m == 18) c = float3(0.145, 0.675, 0.475);
    else if (m == 19) c = float3(0.895, 0.485, 0.255);
    else if (m == 20) c = float3(0.285, 0.245, 0.230);
    else if (m == 21) c = float3(0.945, 0.515, 0.465);
    else c = float3(0.365, 0.155, 0.205);

    if (u.pattern == 0 && in.a0.w > 0.5) {
        c = clamp(c * (1.0 + in.a0.x) + max(in.a0.x, 0.0) * 0.25, 0.0, 1.0);
    }
    CatFOut out;
    out.color = float4(c, 1.0);
    out.far = in.far;
    return out;
}

vertex float4 shade_vertex(
    uint vid [[vertex_id]],
    device const float* verts [[buffer(0)]],
    device const uchar4* boneOf [[buffer(1)]],
    device const float4* bone [[buffer(2)]],
    constant CatVertUniforms& u [[buffer(3)]]
) {
    float3 v = skinPos(vid, verts, boneOf, bone, u.turn);
    return placePos(float3(v.x + 0.34 * v.z, v.y + 0.10 * v.z, 0.0), u.shift);
}

fragment float4 shade_fragment() {
    return float4(1.0);
}

struct QuadVOut {
    float4 pos [[position]];
    float2 uv;
};

vertex QuadVOut quad_vertex(uint vid [[vertex_id]]) {
    float2 uv = float2((vid & 1) * 2.0, (vid >> 1) * 2.0);
    QuadVOut out;
    out.uv = uv;
    out.pos = float4(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0, 0.0, 1.0);
    return out;
}

fragment float4 blur_fragment(QuadVOut in [[stage_in]], texture2d<float> t [[texture(0)]], constant BlurUniforms& u [[buffer(0)]]) {
    constexpr sampler s(filter::linear, address::clamp_to_edge);
    float sum = 0.0, n = 0.0;
    for (int i = -9; i <= 9; i++) {
        float g = exp(-float(i * i) / 18.0);
        sum += g * t.sample(s, in.uv + u.d * float(i)).r;
        n += g;
    }
    return float4(sum / n);
}

fragment float4 mix_fragment(
    QuadVOut in [[stage_in]],
    texture2d<float> cat [[texture(0)]],
    texture2d<float> farTex [[texture(1)]],
    texture2d<float> shade [[texture(2)]],
    constant MixUniforms& m [[buffer(0)]]
) {
    constexpr sampler sMip(filter::linear, mip_filter::linear, address::clamp_to_edge);
    constexpr sampler sNear(filter::nearest, address::clamp_to_edge);
    constexpr sampler sLin(filter::linear, address::clamp_to_edge);

    float a = 0.0;
    float3 c = float3(0.0);
    float n = float(m.ss * m.ss);
    float inner = 1.0;
    for (int i = 0; i < 8; i++) {
        float t = float(i) * 0.785398;
        inner = min(inner, cat.sample(sMip, in.uv + m.u * 0.017 * float2(cos(t), sin(t)), level(m.lod)).a);
    }
    for (int y = 0; y < m.ss; y++) {
        for (int x = 0; x < m.ss; x++) {
            float2 q = in.uv + (float2(float(x), float(y)) + 0.5 - float(m.ss) * 0.5) * m.px;
            float4 k = cat.sample(sMip, q, level(0.0));
            if (k.a < 0.5) continue;
            float z = farTex.sample(sNear, q).r;
            float j = 0.0;
            if (inner > 0.01) {
                for (int i = 0; i < 12; i++) {
                    float t = float(i) * 0.523599;
                    float w = farTex.sample(sNear, q + m.u * 0.0085 * float2(cos(t), sin(t))).r;
                    if (w < 50.0) j = max(j, w - z);
                }
            }
            float sVal = smoothstep(0.035, 0.10, j) * inner;
            float3 e = (m.inkRim == 1) ? float3(0.215, 0.135, 0.095) : (luma(k.rgb) < 0.25 ? k.rgb + 0.169 : k.rgb * 0.72);
            c += mix(k.rgb, e, sVal);
            a += 1.0;
        }
    }
    if (a > 0.0) c /= a;
    a /= n;
    float rim = a, ink = a;
    float rr = (m.inkRim == 1) ? 0.048 : 0.0352;
    for (int i = 0; i < 40; i++) {
        float t = float(i) * 0.15708;
        float2 v = float2(cos(t), sin(t)) * m.u;
        rim = max(rim, cat.sample(sMip, in.uv + v * rr, level(m.lod)).a);
        if ((i & 3) == 0) rim = max(rim, cat.sample(sMip, in.uv + v * (rr * 0.55), level(m.lod)).a);
        if (m.inkRim == 1) {
            ink = max(ink, cat.sample(sMip, in.uv + v * 0.0205, level(m.lod)).a);
            if ((i & 3) == 0) ink = max(ink, cat.sample(sMip, in.uv + v * 0.0105, level(m.lod)).a);
        }
    }
    float sh = shade.sample(sLin, in.uv).r * 0.26;
    float3 r = float3(0.21, 0.19, 0.185) * sh * (1.0 - rim) + float3(1.0) * rim;
    float al = sh + rim * (1.0 - sh);
    if (m.inkRim == 1) {
        r = r * (1.0 - ink) + float3(0.215, 0.135, 0.095) * ink;
        al = al * (1.0 - ink) + ink;
    }
    return float4(r * (1.0 - a) + c * a, al * (1.0 - a) + a);
}
"""

private final class CharacterGPU {
    let body: Body
    let vertBuf: MTLBuffer
    let boneOfBuf: MTLBuffer
    let triBuf: MTLBuffer
    let triCount: Int
    let dittoVertBuf: MTLBuffer?
    let dittoBoneOfBuf: MTLBuffer?
    let dittoTriBuf: MTLBuffer?
    let dittoTriCount: Int

    init?(device: MTLDevice, body: Body) {
        self.body = body
        guard let vb = device.makeBuffer(bytes: body.verts, length: body.verts.count * MemoryLayout<Float>.stride, options: .storageModeShared),
              let bb = device.makeBuffer(bytes: body.boneOf, length: body.boneOf.count, options: .storageModeShared),
              let tb = device.makeBuffer(bytes: body.tris, length: body.tris.count * MemoryLayout<UInt32>.stride, options: .storageModeShared)
        else { return nil }
        self.vertBuf = vb
        self.boneOfBuf = bb
        self.triBuf = tb
        self.triCount = body.tris.count

        if let df = body.buildDittoFaceMesh() {
            self.dittoVertBuf = device.makeBuffer(bytes: df.verts, length: df.verts.count * MemoryLayout<Float>.stride, options: .storageModeShared)
            self.dittoBoneOfBuf = device.makeBuffer(bytes: df.boneOf, length: df.boneOf.count, options: .storageModeShared)
            self.dittoTriBuf = device.makeBuffer(bytes: df.tris, length: df.tris.count * MemoryLayout<UInt32>.stride, options: .storageModeShared)
            self.dittoTriCount = df.tris.count
        } else {
            self.dittoVertBuf = nil
            self.dittoBoneOfBuf = nil
            self.dittoTriBuf = nil
            self.dittoTriCount = 0
        }
    }
}

/// Offscreen Metal renderer reproducing LiveCat's exact cel-shaded sticker look (supersampled creases, white rim, optional warm-brown ink rim, blurred floor shadow).
public final class MetalStudio {
    public static let side: Float = 1.5
    public static let up: Float = 1.62
    public static let down: Float = 0.78

    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private let catPipeline: MTLRenderPipelineState
    private let shadePipeline: MTLRenderPipelineState
    private let blurPipeline: MTLRenderPipelineState
    private let mixPipeline: MTLRenderPipelineState
    private let depthState: MTLDepthStencilState

    private var gpuCache: [ObjectIdentifier: CharacterGPU] = [:]
    private let boneBuf: MTLBuffer
    private var rows = [Float](repeating: 0, count: 96 * 4)
    private var dittoPose: [Float] = []

    private var tCat: MTLTexture?
    private var tFar: MTLTexture?
    private var tA: MTLTexture?
    private var tB: MTLTexture?
    private var tDepth: MTLTexture?
    private var tOut: MTLTexture?
    private var outBytes: [UInt8] = []

    private var curW: Int = 0
    private var curH: Int = 0
    private var ss: Int = 4

    public private(set) var ax: Int = 0
    public private(set) var ay: Int = 0
    public private(set) var width: Int = 0
    public private(set) var height: Int = 0

    public enum RendererError: Error {
        case noMetalDevice
        case pipelineCreationFailed(String)
    }

    public init() throws {
        guard let dev = MTLCreateSystemDefaultDevice(),
              let q = dev.makeCommandQueue() else {
            throw RendererError.noMetalDevice
        }
        self.device = dev
        self.queue = q

        let lib: MTLLibrary
        do {
            lib = try dev.makeLibrary(source: metalShaderSource, options: nil)
        } catch {
            throw RendererError.pipelineCreationFailed("Shader compile: \(error)")
        }

        // Cat pipeline (RGBA8 + R32Float + Depth32Float)
        let catDesc = MTLRenderPipelineDescriptor()
        catDesc.vertexFunction = lib.makeFunction(name: "cat_vertex")
        catDesc.fragmentFunction = lib.makeFunction(name: "cat_fragment")
        catDesc.colorAttachments[0].pixelFormat = .rgba8Unorm
        catDesc.colorAttachments[1].pixelFormat = .r32Float
        catDesc.depthAttachmentPixelFormat = .depth32Float
        self.catPipeline = try dev.makeRenderPipelineState(descriptor: catDesc)

        // Shade pipeline (R8Unorm)
        let shDesc = MTLRenderPipelineDescriptor()
        shDesc.vertexFunction = lib.makeFunction(name: "shade_vertex")
        shDesc.fragmentFunction = lib.makeFunction(name: "shade_fragment")
        shDesc.colorAttachments[0].pixelFormat = .r8Unorm
        self.shadePipeline = try dev.makeRenderPipelineState(descriptor: shDesc)

        // Blur pipeline (R8Unorm)
        let blDesc = MTLRenderPipelineDescriptor()
        blDesc.vertexFunction = lib.makeFunction(name: "quad_vertex")
        blDesc.fragmentFunction = lib.makeFunction(name: "blur_fragment")
        blDesc.colorAttachments[0].pixelFormat = .r8Unorm
        self.blurPipeline = try dev.makeRenderPipelineState(descriptor: blDesc)

        // Mix pipeline (BGRA8Unorm premultiplied output)
        let mxDesc = MTLRenderPipelineDescriptor()
        mxDesc.vertexFunction = lib.makeFunction(name: "quad_vertex")
        mxDesc.fragmentFunction = lib.makeFunction(name: "mix_fragment")
        mxDesc.colorAttachments[0].pixelFormat = .bgra8Unorm
        self.mixPipeline = try dev.makeRenderPipelineState(descriptor: mxDesc)

        let dsDesc = MTLDepthStencilDescriptor()
        dsDesc.depthCompareFunction = .less
        dsDesc.isDepthWriteEnabled = true
        self.depthState = dev.makeDepthStencilState(descriptor: dsDesc)!

        self.boneBuf = dev.makeBuffer(length: 96 * 4 * MemoryLayout<Float>.stride, options: .storageModeShared)!
    }

    private func fit(nw: Int, nh: Int) {
        if curW == nw && curH == nh && tOut != nil { return }
        curW = nw
        curH = nh
        width = nw
        height = nh
        ss = nw > 450 ? 2 : (nw > 260 ? 3 : 4)
        let W = nw * ss, H = nh * ss

        let catDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: W, height: H, mipmapped: true)
        catDesc.usage = [.renderTarget, .shaderRead]
        catDesc.storageMode = .private
        tCat = device.makeTexture(descriptor: catDesc)

        let farDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r32Float, width: W, height: H, mipmapped: false)
        farDesc.usage = [.renderTarget, .shaderRead]
        farDesc.storageMode = .private
        tFar = device.makeTexture(descriptor: farDesc)

        let depthDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .depth32Float, width: W, height: H, mipmapped: false)
        depthDesc.usage = [.renderTarget]
        depthDesc.storageMode = .private
        tDepth = device.makeTexture(descriptor: depthDesc)

        let shDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r8Unorm, width: nw, height: nh, mipmapped: false)
        shDesc.usage = [.renderTarget, .shaderRead]
        shDesc.storageMode = .private
        tA = device.makeTexture(descriptor: shDesc)
        tB = device.makeTexture(descriptor: shDesc)

        let outDesc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: nw, height: nh, mipmapped: false)
        outDesc.usage = [.renderTarget, .shaderRead]
        outDesc.storageMode = device.hasUnifiedMemory ? .shared : .managed
        tOut = device.makeTexture(descriptor: outDesc)

        outBytes = [UInt8](repeating: 0, count: nw * nh * 4)
    }

    private func gpu(for body: Body) -> CharacterGPU? {
        let key = ObjectIdentifier(body)
        if let existing = gpuCache[key] { return existing }
        guard let created = CharacterGPU(device: device, body: body) else { return nil }
        gpuCache[key] = created
        return created
    }

    private static func rgbVec(_ c: Int) -> SIMD4<Float> {
        SIMD4<Float>(Float((c >> 16) & 255) / 255.0, Float((c >> 8) & 255) / 255.0, Float(c & 255) / 255.0, 1.0)
    }

    /// Renders the posed character into a premultiplied BGRA8 CGImage. AX, AY mark the floor anchor point inside the image.
    public func draw(motion: Motion, coat: Coat, unit: Float, fx: Double, fy: Double, dittoFace: Bool = false) -> CGImage? {
        let body = motion.body
        guard let charGPU = gpu(for: body) else { return nil }

        let nw = max(4, Int(ceil(2 * MetalStudio.side * unit)))
        let nh = max(4, Int(ceil((MetalStudio.up + MetalStudio.down) * unit)))
        fit(nw: nw, nh: nh)
        ax = nw / 2
        ay = Int(round(Double(nh) * Double(MetalStudio.up / (MetalStudio.up + MetalStudio.down))))

        var usePose = motion.pose
        if dittoFace && charGPU.dittoTriCount > 0 {
            if dittoPose.count != usePose.count { dittoPose = usePose }
            else { dittoPose = usePose }
            for i in 0..<body.faceBone.count where body.faceBone[i] {
                let o = i * 10
                dittoPose[o + 7] = 0.0001
                dittoPose[o + 8] = 0.0001
                dittoPose[o + 9] = 0.0001
            }
            usePose = dittoPose
        }
        body.skin(usePose, into: &rows)
        memcpy(boneBuf.contents(), rows, rows.count * MemoryLayout<Float>.stride)

        guard let cmd = queue.makeCommandBuffer(),
              let tCat = tCat, let tFar = tFar, let tDepth = tDepth,
              let tA = tA, let tB = tB, let tOut = tOut else { return nil }

        var vu = CatVertUniforms(
            turn: SIMD2<Float>(Float(cos(motion.angle)), Float(sin(motion.angle))),
            shift: SIMD2<Float>(Float(fx) / unit, -Float(fy) / unit)
        )
        var fu = CatFragUniforms(
            base: MetalStudio.rgbVec(coat.base),
            mark: MetalStudio.rgbVec(coat.mark),
            mark2: MetalStudio.rgbVec(coat.mark2),
            eye: MetalStudio.rgbVec(coat.eye),
            pattern: Int32(coat.pattern.rawValue),
            bib: coat.white ? 1 : 0
        )

        // Pass 1: Cat color + far depth
        let rp1 = MTLRenderPassDescriptor()
        rp1.colorAttachments[0].texture = tCat
        rp1.colorAttachments[0].loadAction = .clear
        rp1.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        rp1.colorAttachments[0].storeAction = .store
        rp1.colorAttachments[1].texture = tFar
        rp1.colorAttachments[1].loadAction = .clear
        rp1.colorAttachments[1].clearColor = MTLClearColor(red: 100, green: 0, blue: 0, alpha: 0)
        rp1.colorAttachments[1].storeAction = .store
        rp1.depthAttachment.texture = tDepth
        rp1.depthAttachment.loadAction = .clear
        rp1.depthAttachment.clearDepth = 1.0
        rp1.depthAttachment.storeAction = .dontCare

        if let enc = cmd.makeRenderCommandEncoder(descriptor: rp1) {
            enc.setRenderPipelineState(catPipeline)
            enc.setDepthStencilState(depthState)
            enc.setVertexBuffer(charGPU.vertBuf, offset: 0, index: 0)
            enc.setVertexBuffer(charGPU.boneOfBuf, offset: 0, index: 1)
            enc.setVertexBuffer(boneBuf, offset: 0, index: 2)
            enc.setVertexBytes(&vu, length: MemoryLayout<CatVertUniforms>.stride, index: 3)
            enc.setFragmentBytes(&fu, length: MemoryLayout<CatFragUniforms>.stride, index: 0)
            enc.drawIndexedPrimitives(type: .triangle, indexCount: charGPU.triCount, indexType: .uint32, indexBuffer: charGPU.triBuf, indexBufferOffset: 0)

            if dittoFace, let dvb = charGPU.dittoVertBuf, let dbb = charGPU.dittoBoneOfBuf, let dtb = charGPU.dittoTriBuf, charGPU.dittoTriCount > 0 {
                enc.setVertexBuffer(dvb, offset: 0, index: 0)
                enc.setVertexBuffer(dbb, offset: 0, index: 1)
                enc.drawIndexedPrimitives(type: .triangle, indexCount: charGPU.dittoTriCount, indexType: .uint32, indexBuffer: dtb, indexBufferOffset: 0)
            }
            enc.endEncoding()
        }

        // Generate mipmaps for tCat
        if let blit = cmd.makeBlitCommandEncoder() {
            blit.generateMipmaps(for: tCat)
            blit.endEncoding()
        }

        // Pass 2: Floor shadow projection into tA
        let rp2 = MTLRenderPassDescriptor()
        rp2.colorAttachments[0].texture = tA
        rp2.colorAttachments[0].loadAction = .clear
        rp2.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        rp2.colorAttachments[0].storeAction = .store
        if let enc = cmd.makeRenderCommandEncoder(descriptor: rp2) {
            enc.setRenderPipelineState(shadePipeline)
            enc.setVertexBuffer(charGPU.vertBuf, offset: 0, index: 0)
            enc.setVertexBuffer(charGPU.boneOfBuf, offset: 0, index: 1)
            enc.setVertexBuffer(boneBuf, offset: 0, index: 2)
            enc.setVertexBytes(&vu, length: MemoryLayout<CatVertUniforms>.stride, index: 3)
            enc.drawIndexedPrimitives(type: .triangle, indexCount: charGPU.triCount, indexType: .uint32, indexBuffer: charGPU.triBuf, indexBufferOffset: 0)
            enc.endEncoding()
        }

        // Pass 3: 2-pass separable Gaussian blur on shadow
        let sBlur = max(0.3, 0.0135 * unit)
        for pass in 0..<2 {
            let rpBlur = MTLRenderPassDescriptor()
            rpBlur.colorAttachments[0].texture = (pass == 0) ? tB : tA
            rpBlur.colorAttachments[0].loadAction = .dontCare
            rpBlur.colorAttachments[0].storeAction = .store
            var bu = BlurUniforms(d: pass == 0 ? SIMD2<Float>(sBlur / Float(nw), 0) : SIMD2<Float>(0, sBlur / Float(nh)))
            if let enc = cmd.makeRenderCommandEncoder(descriptor: rpBlur) {
                enc.setRenderPipelineState(blurPipeline)
                enc.setFragmentTexture(pass == 0 ? tA : tB, index: 0)
                enc.setFragmentBytes(&bu, length: MemoryLayout<BlurUniforms>.stride, index: 0)
                enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
                enc.endEncoding()
            }
        }

        // Pass 4: Mix + outlines + supersampling into tOut
        let rpMix = MTLRenderPassDescriptor()
        rpMix.colorAttachments[0].texture = tOut
        rpMix.colorAttachments[0].loadAction = .clear
        rpMix.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        rpMix.colorAttachments[0].storeAction = .store
        var mu = MixUniforms(
            u: SIMD2<Float>(unit / Float(nw), unit / Float(nh)),
            px: SIMD2<Float>(1.0 / Float(nw * ss), 1.0 / Float(nh * ss)),
            ss: Int32(ss),
            inkRim: body.inkRim ? 1 : 0,
            lod: log2(Float(ss))
        )
        if let enc = cmd.makeRenderCommandEncoder(descriptor: rpMix) {
            enc.setRenderPipelineState(mixPipeline)
            enc.setFragmentTexture(tCat, index: 0)
            enc.setFragmentTexture(tFar, index: 1)
            enc.setFragmentTexture(tA, index: 2)
            enc.setFragmentBytes(&mu, length: MemoryLayout<MixUniforms>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
        }

        if !device.hasUnifiedMemory, let blit = cmd.makeBlitCommandEncoder() {
            blit.synchronize(resource: tOut)
            blit.endEncoding()
        }

        cmd.commit()
        cmd.waitUntilCompleted()

        let bytesPerRow = nw * 4
        tOut.getBytes(&outBytes, bytesPerRow: bytesPerRow, from: MTLRegionMake2D(0, 0, nw, nh), mipmapLevel: 0)

        let data = Data(outBytes)
        guard let provider = CGDataProvider(data: data as CFData) else { return nil }
        let cs = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGBitmapInfo.byteOrder32Little.rawValue | CGImageAlphaInfo.premultipliedFirst.rawValue)
        return CGImage(
            width: nw, height: nh,
            bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: bytesPerRow,
            space: cs, bitmapInfo: bitmapInfo, provider: provider,
            decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }
}
