import SwiftUI
import MetalKit
import ImageIO

/// The light's inputs that the prototype sets per frame (core.js: light uniforms) and the fixed values from
/// tokens.json → background.uniforms. `LightConfig` is the one place those fixed values live until Tokens.swift
/// emits a Background block (asked of the lead).
struct LightState: Equatable, Sendable {
    /// The light's clock in seconds (st.time); uT = time × 1.12 + 14 in the light pass, time in the composite.
    var time: Double = 0
    var listen: Double = 0
    var think: Double = 0
    /// The last settle impulse: position in design units and age in s (age < 0: none).
    var settle: SIMD3<Float> = [0, 0, -1]
}

/// The light's fixed values, from Tokens.Background (tokens.json → background). The swell, scale, clock speed,
/// warmth, floor and room colours are the current world's (`World.light`, `World.room`; docs/handoff/WORLDS.md §4.3).
enum LightConfig {
    static let lightRes = Tokens.Background.Passes.lightRes
    /// Q2 pinned (spec §10 #8): min(2, dpr) × 0.75 on a ×3 screen.
    static let q2CompositeScale = Tokens.Background.Passes.compositeScale(dpr: 3, quality: Tokens.Background.QualityRules.start)
    static let fpsCap = Tokens.Background.Passes.fpsCap
}

/// The background: Kil's two passes in an MTKView. Pass 1 renders the caustic light at half the point size into an
/// RGBA8 texture; pass 2 composites room, light, clay tooth and the downward darkening at 1.5 px/pt. Runs at ≤ 30 fps;
/// `still` draws one frame and stops (Gallery, reduced motion, Q0).
struct LightView: UIViewRepresentable {
    var state = LightState()
    var still = false
    /// The quality level (Tokens.Background.quality): fps and composite scale follow it; 0 is still.
    var quality = Tokens.Background.QualityRules.start

    func makeCoordinator() -> LightRenderer { LightRenderer() }

    func makeUIView(context: Context) -> MTKView {
        let v = MTKView(frame: .zero, device: context.coordinator.device)
        v.colorPixelFormat = .bgra8Unorm
        v.framebufferOnly = true
        v.isOpaque = true
        v.contentScaleFactor = LightConfig.q2CompositeScale
        (v.layer as? CAMetalLayer)?.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        v.preferredFramesPerSecond = LightConfig.fpsCap
        v.delegate = context.coordinator
        v.isUserInteractionEnabled = false
        apply(v, context.coordinator, context)
        return v
    }

    func updateUIView(_ v: MTKView, context: Context) { apply(v, context.coordinator, context) }

    private func apply(_ v: MTKView, _ r: LightRenderer, _ context: Context) {
        let q = Tokens.Background.quality[max(0, min(Tokens.Background.quality.count - 1, quality))]
        let still = still || q.fps == 0
        r.state = state
        r.world = context.environment.world
        r.fade = context.environment.worldFade
        r.still = still
        v.preferredFramesPerSecond = min(LightConfig.fpsCap, max(1, q.fps))
        let scale = Tokens.Background.Passes.compositeScale(dpr: 3, quality: quality)
        if v.contentScaleFactor != scale { v.contentScaleFactor = scale }
        v.isPaused = still
        v.enableSetNeedsDisplay = still
        if still { v.setNeedsDisplay() }
    }
}

final class LightRenderer: NSObject, MTKViewDelegate {
    let device = MTLCreateSystemDefaultDevice()
    private var queue: MTLCommandQueue?
    private var lightPipe: MTLRenderPipelineState?
    /// Water's curved light (Worlds step 4), chosen by `world.light.function`.
    private var curvedPipe: MTLRenderPipelineState?
    private var compPipe: MTLRenderPipelineState?
    /// The composite drawn over another (a change of world): blended by its uAlpha.
    private var compBlendPipe: MTLRenderPipelineState?
    private var lightTex: MTLTexture?
    /// The light of the world being left, while a change of world cross-fades two pictures (Worlds step 5).
    private var lightTexFrom: MTLTexture?
    private var tile: MTLTexture?
    var state = LightState()
    /// The current world: its light numbers and room colours (set from the environment on every update).
    var world = World.stone(0)
    /// A change of world in progress: the world left and how far the new picture has come over it (0…1).
    var fade: WorldFade?
    var still = false
    private var start = CACurrentMediaTime()
    /// The eased inputs (LightInputs → these, per frame).
    private var listen = 0.0, think = 0.0, level = 0.0, lastFrame: CFTimeInterval?
    /// Each world's light phase, integrated (phase += dt × speed): a speed change (the fullness moving) never moves
    /// the pattern, as time × speed did. Starts at time × speed, so a still picture is unchanged.
    #if DEBUG
    /// -lightEnvelope: (time, the level asked, the smoothed level, uListen) per frame, for the report's curves.
    nonisolated(unsafe) static var envelope: [[Double]]?
    #endif
    private var phases: [WorldID: Double] = [:], phaseAt: Double?

    override init() {
        super.init()
        guard let device, let lib = device.makeDefaultLibrary() else { return }
        queue = device.makeCommandQueue()
        func pipe(_ frag: String, _ fmt: MTLPixelFormat, blend: Bool = false) -> MTLRenderPipelineState? {
            let d = MTLRenderPipelineDescriptor()
            d.vertexFunction = lib.makeFunction(name: "lightVertex")
            d.fragmentFunction = lib.makeFunction(name: frag)
            d.colorAttachments[0].pixelFormat = fmt
            if blend {
                let a = d.colorAttachments[0]!
                a.isBlendingEnabled = true
                a.sourceRGBBlendFactor = .sourceAlpha; a.destinationRGBBlendFactor = .oneMinusSourceAlpha
                a.sourceAlphaBlendFactor = .one; a.destinationAlphaBlendFactor = .zero
            }
            return try? device.makeRenderPipelineState(descriptor: d)
        }
        lightPipe = pipe("lightPass", .rgba8Unorm)
        curvedPipe = pipe("lightPassCurved", .rgba8Unorm)
        compPipe = pipe("compositePass", .bgra8Unorm)
        compBlendPipe = pipe("compositePass", .bgra8Unorm, blend: true)
        tile = Self.rawTile(device)
    }

    /// The surface tile, raw: its alpha is data (the speck's hue) and g, b are the sand's grain and specks, so colour
    /// must not be premultiplied by alpha (every Apple loader does that, and the build turns .png resources into
    /// premultiplied CgBI for the device): the PNG ships as `surface_tile_512.rawpng` and its decoded bytes go to the
    /// texture as they are. Its red equals the tooth export's, so the clay floor (uMat 1) is unchanged. If the decode
    /// is not straight 8-bit RGBA, the opaque tooth export (red only) is the fallback, and sand loses its specks.
    static func rawTile(_ device: MTLDevice) -> MTLTexture? {
        if let url = Bundle.main.url(forResource: "surface_tile_512", withExtension: "rawpng"),
           let src = CGImageSourceCreateWithURL(url as CFURL, nil),
           let img = CGImageSourceCreateImageAtIndex(src, 0, [kCGImageSourceShouldCache: false] as CFDictionary),
           img.bitsPerComponent == 8, img.bitsPerPixel == 32, img.alphaInfo == .last,
           img.bitmapInfo.intersection(.byteOrderMask).rawValue == 0 || img.bitmapInfo.contains(.byteOrder32Big),
           let data = img.dataProvider?.data, let bytes = CFDataGetBytePtr(data) {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: img.width, height: img.height, mipmapped: false)
            d.usage = .shaderRead
            if let t = device.makeTexture(descriptor: d) {
                t.replace(region: MTLRegionMake2D(0, 0, img.width, img.height), mipmapLevel: 0, withBytes: bytes, bytesPerRow: img.bytesPerRow)
                return t
            }
        }
        guard let url = Bundle.main.url(forResource: "surface_tile_512_tooth", withExtension: "png") else { return nil }
        return try? MTKTextureLoader(device: device).newTexture(URL: url, options: [.SRGB: false, .generateMipmaps: false])
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { lightTex = nil }

    func draw(in view: MTKView) {
        guard let device, let queue, let lightPipe, let compPipe, let tile,
              let drawable = view.currentDrawable, let pass = view.currentRenderPassDescriptor,
              let cmd = queue.makeCommandBuffer() else { return }
        let pt = view.bounds.size
        guard pt.width > 0, pt.height > 0 else { return }
        // Design units: 390 wide, H = 390 × h / w.
        let span = Tokens.Background.Span.span(pt)
        let lw = max(1, Int(pt.width * LightConfig.lightRes)), lh = max(1, Int(pt.height * LightConfig.lightRes))
        if lightTex?.width != lw || lightTex?.height != lh {
            let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm, width: lw, height: lh, mipmapped: false)
            d.usage = [.renderTarget, .shaderRead]; d.storageMode = .private
            lightTex = device.makeTexture(descriptor: d)
            lightTexFrom = device.makeTexture(descriptor: d)
        }
        guard let lightTex else { return }
        let time = still ? state.time : state.time + (CACurrentMediaTime() - start)
        // Ease toward what LightInputs asks (prototype core.js:1328; the voice level calmer than the rig's).
        let now = CACurrentMediaTime(), dt = min(0.1, now - (lastFrame ?? now)); lastFrame = now
        let tg = LightInputs.shared.targets, L = NativeChoices.Light.self
        listen += (tg.listen - listen) * min(1, dt / L.listenEase)
        think += (tg.think - think) * min(1, dt / L.thinkEase)
        level += (tg.level - level) * min(1, dt / (tg.level > level ? L.levelRise : L.levelFall))
        let uListen = still ? state.listen : max(state.listen, listen * tg.voiceStrength * (L.listenFloor + (1 - L.listenFloor) * level))
        #if DEBUG
        LightRenderer.envelope?.append([now, tg.level, level, uListen])
        #endif
        let uThink = still ? state.think : max(state.think, think)
        var uSet = state.settle, setGain = Tokens.Background.Settle.gain
        if !still, let at = tg.settleAt, now - tg.settleStart < Tokens.Background.Settle.life {
            uSet = [at.x, at.y, Float(now - tg.settleStart)]; setGain = tg.settleGain
        }

        // One picture per world: its own light pass (function, numbers) into its texture, then its composite (room,
        // floor, specks). A change of world draws the world left first, then the new one over it at `fade.t`.
        let dtp = max(0, time - (phaseAt ?? time)); phaseAt = time
        var advanced = Set<WorldID>()
        func lightT(_ w: World) -> Float {
            if !advanced.contains(w.id) {
                advanced.insert(w.id)
                phases[w.id] = (phases[w.id] ?? time * w.light.speed) + dtp * w.light.speed
            }
            return Float((phases[w.id] ?? time * w.light.speed) + Tokens.Background.timeOffset)
        }
        func lightPass(_ w: World, into tex: MTLTexture) {
            var lu = LightU(uRes: [Float(lw), Float(lh)], uOrig: [0, 0], uSpan: span,
                            uT: lightT(w), uSw: Float(w.light.swell), uSc: Float(w.light.scale),
                            uListen: Float(uListen), uThink: Float(uThink), uSetGain: setGain, uSet: uSet)
            let lp = MTLRenderPassDescriptor()
            lp.colorAttachments[0].texture = tex
            lp.colorAttachments[0].loadAction = .dontCare
            lp.colorAttachments[0].storeAction = .store
            if let e = cmd.makeRenderCommandEncoder(descriptor: lp) {
                e.setRenderPipelineState(w.light.function == .curved ? (curvedPipe ?? lightPipe) : lightPipe)
                e.setFragmentBytes(&lu, length: MemoryLayout<LightU>.stride, index: 0)
                e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
                e.endEncoding()
            }
        }
        let ds = view.drawableSize
        func c(_ x: RGBA) -> SIMD3<Float> { [Float(x.r), Float(x.g), Float(x.b)] }
        func composite(_ e: MTLRenderCommandEncoder, _ w: World, _ tex: MTLTexture, alpha: Float) {
            let P = w.room
            var cu = CompU(uRes: [Float(ds.width), Float(ds.height)], uOrig: [0, 0], uSpan: span, uT: Tokens.Background.compositeT(time),
                           uMat: w.light.floor.material, uWarm: Float(w.light.warm),
                           cTop: c(P.top), cMid: c(P.mid), cDeep: c(P.deep), cLight0: c(P.light), cGlow: c(P.glow),
                           cSpkA: c(w.material.speckWarm), cSpkB: c(w.material.speckCool), uAlpha: alpha)
            e.setFragmentBytes(&cu, length: MemoryLayout<CompU>.stride, index: 0)
            e.setFragmentTexture(tex, index: 0)
            e.setFragmentTexture(tile, index: 1)
            e.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        }
        let from = fade.flatMap { f in lightTexFrom.map { (f, $0) } }
        if let (f, tex) = from { lightPass(f.from, into: tex) }
        let to = fade?.to ?? world
        lightPass(to, into: lightTex)
        pass.colorAttachments[0].loadAction = .dontCare
        if let e = cmd.makeRenderCommandEncoder(descriptor: pass) {
            if let (f, tex) = from {
                e.setRenderPipelineState(compPipe)
                composite(e, f.from, tex, alpha: 1)
                e.setRenderPipelineState(compBlendPipe ?? compPipe)
                composite(e, to, lightTex, alpha: Float(f.t))
            } else {
                e.setRenderPipelineState(compPipe)
                composite(e, to, lightTex, alpha: 1)
            }
            e.endEncoding()
        }
        cmd.present(drawable)
        #if DEBUG
        // Perf runs: the light pass and the composite share this buffer, so its GPU span is their cost together.
        cmd.addCompletedHandler { b in GPUClock.shared.add((b.gpuEndTime - b.gpuStartTime) * 1000) }
        #endif
        cmd.commit()
    }
}

/// Mirrors of the Metal uniform structs (float2 = 8, float = 4, float3 = 16 with 16-byte alignment).
struct LightU { var uRes, uOrig, uSpan: SIMD2<Float>; var uT, uSw, uSc, uListen, uThink, uSetGain: Float; var uSet: SIMD3<Float> }
struct CompU { var uRes, uOrig, uSpan: SIMD2<Float>; var uT, uMat, uWarm: Float; var cTop, cMid, cDeep, cLight0, cGlow, cSpkA, cSpkB: SIMD3<Float>; var uAlpha: Float = 1 }
