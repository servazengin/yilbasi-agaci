import Cocoa

// Masaüstünün sağ alt köşesinde duran minik, karlı (flok) bir yılbaşı ağacı:
// tepede dev bordo kadife fiyonk ve uzun kuyrukları, kırmızı parlak toplar,
// yoğun sıcak beyaz ışıklar ve dibinde bordo hediye çantaları.
// Pencere masaüstü ikonları seviyesinde durur: masaüstündeyken görünür,
// uygulama pencereleri açıkken onların arkasında kalır.

let W: CGFloat = 130
let H: CGFloat = 205
let S: CGFloat = 2.6   // ekrandaki büyüklük çarpanı
let CX: CGFloat = W / 2

// Her çalıştırmada aynı ağacı çizmek için tohumlu rastgele sayı üreteci
struct SeededRNG: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

typealias RGB = (CGFloat, CGFloat, CGFloat)
func mix(_ a: RGB, _ b: RGB, _ t: CGFloat, alpha: CGFloat = 1) -> NSColor {
    let t = max(0, min(1, t))
    return NSColor(srgbRed: a.0 + (b.0 - a.0) * t, green: a.1 + (b.1 - a.1) * t, blue: a.2 + (b.2 - a.2) * t, alpha: alpha)
}
func rgb(_ c: RGB, _ a: CGFloat = 1) -> NSColor { NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: a) }

// Renkler
let needleDark: RGB = (0.05, 0.22, 0.11)
let needleLight: RGB = (0.27, 0.58, 0.30)
let frost: RGB = (0.95, 0.96, 0.95)
let warm: RGB = (1.0, 0.86, 0.60)
let velvetDeep: RGB = (0.20, 0.01, 0.04)
let velvetMid: RGB = (0.42, 0.03, 0.08)
let velvetHi: RGB = (0.66, 0.10, 0.16)

// MARK: - Ağaç geometrisi

struct Tier { let yBase: CGFloat; let height: CGFloat; let half: CGFloat; let droop: CGFloat
    var yTop: CGFloat { yBase + height }
    // s ∈ [-1,1] yatay, u ∈ [0,1] tepeden tabana
    func point(_ s: CGFloat, _ u: CGFloat) -> CGPoint {
        CGPoint(x: CX + s * half * u, y: yTop - u * height - droop * s * s * u)
    }
}

let treeBase: CGFloat = 30
let tiers: [Tier] = (0..<14).map { i in
    let f = CGFloat(i) / 13
    return Tier(yBase: treeBase + f * 122, height: 32 - f * 14, half: 58 - f * 50, droop: 3 * (1 - f * 0.5))
}
let treeTop: CGFloat = tiers.last!.yTop

func halfWidth(at y: CGFloat) -> CGFloat {
    var w: CGFloat = 3
    for t in tiers where y >= t.yBase - t.droop && y <= t.yTop {
        w = max(w, t.half * min(1, max(0, (t.yTop - y) / t.height)))
    }
    return w
}

// Fiyonk ve kuyrukları
let knot = CGPoint(x: CX, y: treeTop - 2)
struct Tail { let a: CGPoint; let c1: CGPoint; let c2: CGPoint; let b: CGPoint; let w0: CGFloat; let w1: CGFloat }
let tails: [Tail] = [
    // Kısa yan kuyruklar: ince, yumuşak bir kavisle dışa açılır
    Tail(a: CGPoint(x: CX - 2, y: knot.y - 2), c1: CGPoint(x: CX - 12, y: knot.y - 4), c2: CGPoint(x: CX - 15, y: knot.y - 16),
         b: CGPoint(x: CX - 22, y: knot.y - 27), w0: 4, w1: 5.5),
    Tail(a: CGPoint(x: CX + 2, y: knot.y - 2), c1: CGPoint(x: CX + 12, y: knot.y - 5), c2: CGPoint(x: CX + 14, y: knot.y - 17),
         b: CGPoint(x: CX + 21, y: knot.y - 29), w0: 4, w1: 5.5),
    // Uzun ana kuyruklar: ağacın önünden hafif dalgalanarak dökülür
    Tail(a: CGPoint(x: CX - 1.5, y: knot.y - 4), c1: CGPoint(x: CX - 2, y: 120), c2: CGPoint(x: CX - 34, y: 104),
         b: CGPoint(x: CX - 26, y: 48), w0: 4.5, w1: 8),
    Tail(a: CGPoint(x: CX + 1.5, y: knot.y - 4), c1: CGPoint(x: CX + 3, y: 124), c2: CGPoint(x: CX + 32, y: 108),
         b: CGPoint(x: CX + 23, y: 54), w0: 4.5, w1: 8),
]

func bezierPoint(_ p0: CGPoint, _ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint, _ t: CGFloat) -> CGPoint {
    let m = 1 - t
    let a = m * m * m, b = 3 * m * m * t, c = 3 * m * t * t, d = t * t * t
    return CGPoint(x: a * p0.x + b * p1.x + c * p2.x + d * p3.x, y: a * p0.y + b * p1.y + c * p2.y + d * p3.y)
}

// Bir nokta fiyonk ya da kuyrukların arkasında mı? (hareketli ışıklar oraya konmasın)
func isBehindBow(_ p: CGPoint) -> Bool {
    if p.y > knot.y - 16 && abs(p.x - CX) < 38 { return true }
    for t in tails where p.y < t.a.y && p.y > t.b.y - 4 {
        var best: CGFloat = 99
        for k in 0...30 {
            let q = bezierPoint(t.a, t.c1, t.c2, t.b, CGFloat(k) / 30)
            best = min(best, hypot(q.x - p.x, q.y - p.y))
        }
        if best < t.w1 * 0.8 { return true }
    }
    return false
}

// MARK: - Sabit çizim (bir kez çizilip önbelleğe alınır)

func drawStaticTree() {
    var rng = SeededRNG(state: 2026)
    func r(_ a: CGFloat, _ b: CGFloat) -> CGFloat { CGFloat.random(in: a...b, using: &rng) }

    // Zemine düşen yumuşak gölge
    NSGraphicsContext.saveGraphicsState()
    let gs = NSShadow(); gs.shadowBlurRadius = 10; gs.shadowOffset = NSSize(width: 0, height: -3)
    gs.shadowColor = NSColor.black.withAlphaComponent(0.6); gs.set()
    NSColor.black.withAlphaComponent(0.35).setFill()
    NSBezierPath(ovalIn: NSRect(x: CX - 52, y: 8, width: 104, height: 12)).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Gövde
    NSGradient(starting: rgb((0.36, 0.24, 0.15)), ending: rgb((0.14, 0.09, 0.05)))?
        .draw(in: NSBezierPath(rect: NSRect(x: CX - 3.5, y: 16, width: 7, height: 18)), angle: 0)

    // Katmanlar alttan üste
    for tier in tiers {
        let fill = NSBezierPath()
        fill.move(to: CGPoint(x: CX, y: tier.yTop - 1))
        for k in 0...20 { let s = -1 + CGFloat(k) / 10; fill.line(to: tier.point(s * 0.9, 0.92)) }
        fill.close()
        rgb((0.10, 0.16, 0.11)).setFill(); fill.fill()

        let nb = Int(tier.half / 1.6) + 8
        var tips: [CGFloat] = (0..<nb).map { k in -1 + 2 * (CGFloat(k) + r(0.2, 0.8)) / CGFloat(nb) }
        tips.sort { abs($0) > abs($1) }
        for s in tips {
            let tip = tier.point(s, r(0.88, 1.0))
            let start = CGPoint(x: CX + s * 2, y: tip.y + tier.height * (0.25 + 0.3 * abs(s)) * r(0.85, 1.15))
            drawSpray(from: start, to: tip, lit: 0.3 + 0.4 * abs(s) - s * 0.12, rng: &rng)
        }
    }
    drawSpray(from: CGPoint(x: CX, y: treeTop - 6), to: CGPoint(x: CX + 0.5, y: treeTop + 8), lit: 0.6, rng: &rng)

    // İçeriden gelen sıcak ışık parıltısı
    let glowPath = NSBezierPath()
    glowPath.move(to: CGPoint(x: CX, y: treeTop))
    for y in stride(from: treeTop, through: treeBase, by: -2) { glowPath.line(to: CGPoint(x: CX + halfWidth(at: y) * 0.8, y: y)) }
    for y in stride(from: treeBase, through: treeTop, by: 2) { glowPath.line(to: CGPoint(x: CX - halfWidth(at: y) * 0.8, y: y)) }
    glowPath.close()
    NSGradient(colors: [rgb(warm, 0.20), rgb(warm, 0.0)])?
        .draw(in: glowPath, relativeCenterPosition: NSPoint(x: 0, y: -0.2))

    // Yoğun peri ışıkları (sabit olanlar)
    for _ in 0..<420 {
        let tier = tiers[Int(r(0, CGFloat(tiers.count) - 0.01))]
        let p = tier.point(r(-0.95, 0.95), r(0.3, 1.0))
        let a = r(0.45, 1)
        NSGradient(colors: [rgb(warm, 0.35 * a), rgb(warm, 0)])?
            .draw(fromCenter: p, radius: 0, toCenter: p, radius: 2.6, options: [])
        rgb((1, 0.95, 0.82), a).setFill()
        NSBezierPath(ovalIn: NSRect(x: p.x - 0.5, y: p.y - 0.5, width: 1.0, height: 1.0)).fill()
    }

    // Kırmızı toplar: birkaç büyük, orta ve çok sayıda küçük
    var balls: [(CGPoint, CGFloat)] = [
        (CGPoint(x: CX - 2, y: 46), 7.5), (CGPoint(x: CX - 40, y: 48), 6), (CGPoint(x: CX + 30, y: 86), 6),
        (CGPoint(x: CX - 28, y: 98), 5.5), (CGPoint(x: CX + 1, y: 92), 5.2), (CGPoint(x: CX + 2, y: 136), 4.2),
        (CGPoint(x: CX + 36, y: 46), 4.5), (CGPoint(x: CX - 12, y: 120), 3.8),
    ]
    for (count, rmin, rmax) in [(26, 2.4, 3.4), (80, 1.2, 2.1)] as [(Int, CGFloat, CGFloat)] {
        var placed = 0, tries = 0
        while placed < count && tries < 3000 {
            tries += 1
            let y = r(treeBase + 4, treeTop - 6)
            let hw = halfWidth(at: y) * 0.92
            let p = CGPoint(x: CX + r(-hw, hw), y: y)
            let rad = r(rmin, rmax)
            if balls.contains(where: { hypot($0.0.x - p.x, $0.0.y - p.y) < $0.1 + rad + 0.8 }) { continue }
            balls.append((p, rad)); placed += 1
        }
    }
    for (p, rad) in balls.sorted(by: { $0.1 < $1.1 }) { drawBauble(at: p, radius: rad, matte: r(0, 1) < 0.15) }

    // Fiyonk kuyrukları (topların önünde)
    for t in tails { drawTail(t) }
    drawBigBow(at: knot)

    // Ağacın dibindeki hediyeler (arkadan öne)
    let gold: RGB = (0.88, 0.74, 0.50), cream: RGB = (0.96, 0.92, 0.86)
    drawHatBox(NSRect(x: CX - 54, y: 13, width: 14, height: 12), ribbon: gold)
    drawGiftBox(x: CX + 33, y: 12, w: 16, h: 14, d: 5, box: (0.50, 0.04, 0.10), ribbon: gold)
    drawBag3D(x: CX - 40, y: 8, w: 19, h: 21, d: 5, color: (0.52, 0.05, 0.11))
    drawBag3D(x: CX + 7, y: 9, w: 20, h: 25, d: 6, color: (0.44, 0.03, 0.09))
    drawGiftBox(x: CX - 16, y: 4, w: 18, h: 13, d: 5, box: (0.62, 0.07, 0.14), ribbon: gold)
    drawBag3D(x: CX + 21, y: 3, w: 14, h: 15, d: 4, color: (0.66, 0.09, 0.16))
    drawGiftBox(x: CX - 34, y: 3, w: 12, h: 9, d: 4, box: (0.40, 0.02, 0.07), ribbon: cream)
}

// Sap boyunca iğneler; uçları ve üst yüzleri karla kaplı (flok)
func drawSpray(from a: CGPoint, to b: CGPoint, lit: CGFloat, rng: inout SeededRNG) {
    func r(_ x: CGFloat, _ y: CGFloat) -> CGFloat { CGFloat.random(in: x...y, using: &rng) }
    let c = CGPoint(x: (a.x + b.x) / 2, y: max(a.y, b.y) - abs(a.y - b.y) * 0.15 + 1.5)
    let stem: (CGFloat) -> CGPoint = { t in
        let m = 1 - t
        return CGPoint(x: m * m * a.x + 2 * m * t * c.x + t * t * b.x, y: m * m * a.y + 2 * m * t * c.y + t * t * b.y)
    }
    let steps = max(6, Int(hypot(b.x - a.x, b.y - a.y) * 1.5))
    for k in 0...steps {
        let t = CGFloat(k) / CGFloat(steps)
        let p = stem(t), q = stem(min(1, t + 0.03))
        let base = atan2(q.y - p.y, q.x - p.x)
        let nLen = (5.0 - 2.0 * t) * r(0.8, 1.1)
        for side: CGFloat in [1, -1] {
            let ang = base + side * r(0.6, 1.05)
            let e = CGPoint(x: p.x + cos(ang) * nLen, y: p.y + sin(ang) * nLen)
            let up = sin(ang) > 0
            let frostChance = 0.03 + 0.27 * t + (up ? 0.15 : -0.12)
            let color: NSColor
            if r(0, 1) < frostChance {
                color = mix(needleLight, frost, r(0.45, 1), alpha: r(0.85, 1))
            } else {
                color = mix(needleDark, needleLight, lit + 0.3 * t + (up ? 0.1 : -0.15) + r(-0.12, 0.12), alpha: r(0.8, 1))
            }
            color.setStroke()
            let n = NSBezierPath(); n.lineWidth = r(0.7, 1.05); n.lineCapStyle = .round
            n.move(to: p); n.line(to: e); n.stroke()
        }
    }
}

// Parlak (ya da mat) kırmızı top
func drawBauble(at c: CGPoint, radius rad: CGFloat, matte: Bool) {
    let rect = NSRect(x: c.x - rad, y: c.y - rad, width: rad * 2, height: rad * 2)
    let path = NSBezierPath(ovalIn: rect)
    NSGraphicsContext.saveGraphicsState()
    let sh = NSShadow(); sh.shadowBlurRadius = rad * 0.5; sh.shadowOffset = NSSize(width: 0.3, height: -rad * 0.25)
    sh.shadowColor = NSColor.black.withAlphaComponent(0.55); sh.set()
    rgb(velvetDeep).setFill(); path.fill()
    NSGraphicsContext.restoreGraphicsState()
    // Bordo tonlar: mat olanlar kadife gibi, parlaklar cam gibi
    let g = matte
        ? NSGradient(colors: [rgb((0.70, 0.20, 0.27)), rgb((0.50, 0.06, 0.14)), rgb((0.26, 0.01, 0.06))])!
        : NSGradient(colors: [rgb((1.0, 0.70, 0.74)), rgb((0.74, 0.10, 0.22)), rgb((0.46, 0.02, 0.11)), rgb((0.20, 0.0, 0.05))],
                     atLocations: [0, 0.24, 0.66, 1], colorSpace: .sRGB)!
    g.draw(in: path, relativeCenterPosition: NSPoint(x: -0.35, y: 0.4))
    if matte {
        NSColor.white.withAlphaComponent(0.25).setFill()
        NSBezierPath(ovalIn: NSRect(x: c.x - rad * 0.55, y: c.y + rad * 0.2, width: rad * 0.5, height: rad * 0.35)).fill()
    } else {
        // Kenarda ince ışık halkası
        let rim = NSBezierPath(ovalIn: rect.insetBy(dx: rad * 0.06, dy: rad * 0.06)); rim.lineWidth = max(0.3, rad * 0.08)
        rgb((1.0, 0.55, 0.62), 0.35).setStroke(); rim.stroke()
        // Parlak pencere yansıması + küçük ikinci parıltı
        NSGradient(colors: [NSColor.white, NSColor.white.withAlphaComponent(0)])?
            .draw(in: NSBezierPath(ovalIn: NSRect(x: c.x - rad * 0.62, y: c.y + rad * 0.18, width: rad * 0.55, height: rad * 0.42)),
                  relativeCenterPosition: NSPoint(x: -0.2, y: 0.2))
        NSColor.white.withAlphaComponent(0.95).setFill()
        NSBezierPath(ovalIn: NSRect(x: c.x - rad * 0.48, y: c.y + rad * 0.34, width: rad * 0.22, height: rad * 0.16)).fill()
        NSColor.white.withAlphaComponent(0.6).setFill()
        NSBezierPath(ovalIn: NSRect(x: c.x + rad * 0.28, y: c.y + rad * 0.45, width: rad * 0.12, height: rad * 0.1)).fill()
        // Alttan sıcak ışık yansıması
        rgb(warm, 0.45).setFill()
        NSBezierPath(ovalIn: NSRect(x: c.x + rad * 0.0, y: c.y - rad * 0.82, width: rad * 0.6, height: rad * 0.26)).fill()
    }
}

// Kadife kuyruk: kenarları koyu, ortası açık; boyunca hafif kıvrımlar
func drawTail(_ t: Tail) {
    let n = 60
    var pts: [CGPoint] = [], nrm: [CGPoint] = [], wid: [CGFloat] = []
    for k in 0...n {
        let u = CGFloat(k) / CGFloat(n)
        let p = bezierPoint(t.a, t.c1, t.c2, t.b, u), q = bezierPoint(t.a, t.c1, t.c2, t.b, min(1, u + 0.01))
        let ang = atan2(q.y - p.y, q.x - p.x) + .pi / 2
        pts.append(p); nrm.append(CGPoint(x: cos(ang), y: sin(ang)))
        // Ortalarında hafif bir burulma (daralma) kumaşın döküldüğünü hissettirir
        wid.append((t.w0 + (t.w1 - t.w0) * u) * (1 - 0.3 * exp(-pow((u - 0.5) / 0.08, 2))))
    }
    let outline = NSBezierPath()
    outline.move(to: CGPoint(x: pts[0].x + nrm[0].x * wid[0] / 2, y: pts[0].y + nrm[0].y * wid[0] / 2))
    for k in 1...n { outline.line(to: CGPoint(x: pts[k].x + nrm[k].x * wid[k] / 2, y: pts[k].y + nrm[k].y * wid[k] / 2)) }
    // V kesik uç
    let tipDir = CGPoint(x: pts[n].x - pts[n - 1].x, y: pts[n].y - pts[n - 1].y)
    let tl = max(0.001, hypot(tipDir.x, tipDir.y))
    outline.line(to: CGPoint(x: pts[n].x - tipDir.x / tl * 3, y: pts[n].y - tipDir.y / tl * 3))
    for k in stride(from: n, through: 0, by: -1) {
        outline.line(to: CGPoint(x: pts[k].x - nrm[k].x * wid[k] / 2, y: pts[k].y - nrm[k].y * wid[k] / 2))
    }
    outline.close()
    NSGraphicsContext.saveGraphicsState()
    let sh = NSShadow(); sh.shadowBlurRadius = 3; sh.shadowOffset = NSSize(width: 1, height: -1.5)
    sh.shadowColor = NSColor.black.withAlphaComponent(0.6); sh.set()
    rgb(velvetDeep).setFill(); outline.fill()
    NSGraphicsContext.restoreGraphicsState()

    // Kadife dokusu: boyuna şeritler halinde boyama
    NSGraphicsContext.saveGraphicsState()
    outline.addClip()
    let bands = 16
    for j in 0..<bands {
        let o = -0.5 + (CGFloat(j) + 0.5) / CGFloat(bands)
        let b = 0.12 + 0.68 * (1 - pow(abs(o) * 2, 2)) - (o > 0 ? 0.08 : 0)   // ışık soldan
        let col = b < 0.5 ? mix(velvetDeep, velvetMid, b * 2) : mix(velvetMid, velvetHi, (b - 0.5) * 2)
        let s = NSBezierPath(); s.lineWidth = t.w1 / CGFloat(bands) + 0.6; s.lineJoinStyle = .round
        s.move(to: CGPoint(x: pts[0].x + nrm[0].x * o * wid[0], y: pts[0].y + nrm[0].y * o * wid[0]))
        for k in 1...n { s.line(to: CGPoint(x: pts[k].x + nrm[k].x * o * wid[k], y: pts[k].y + nrm[k].y * o * wid[k])) }
        col.setStroke(); s.stroke()
    }
    NSGraphicsContext.restoreGraphicsState()
}

// Fiyonk ilmeği (k: büyüklük, lift: yukarı kalkma)
func bowLoop(_ c: CGPoint, _ side: CGFloat, k: CGFloat = 1, lift: CGFloat = 0) -> NSBezierPath {
    func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: c.x + side * x * k, y: c.y + y * k + lift * (x / 22)) }
    let l = NSBezierPath()
    l.move(to: P(2, 2.5))
    l.curve(to: P(22, 10), controlPoint1: P(8, 10), controlPoint2: P(15, 12))
    l.curve(to: P(21, -3.5), controlPoint1: P(25.5, 7.5), controlPoint2: P(25, -0.5))
    l.curve(to: P(2, -2.5), controlPoint1: P(14, -7), controlPoint2: P(6, -3.5))
    l.close()
    return l
}

// Tepedeki dev, katmanlı kadife fiyonk
func drawBigBow(at c: CGPoint) {
    let front = NSGradient(colors: [rgb(velvetHi), rgb(velvetMid), rgb(velvetDeep)], atLocations: [0, 0.55, 1], colorSpace: .sRGB)!
    let back = NSGradient(colors: [rgb(shade(velvetHi, 0.8)), rgb(shade(velvetMid, 0.8)), rgb(velvetDeep)],
                          atLocations: [0, 0.5, 1], colorSpace: .sRGB)!
    func shadowed(_ draw: () -> Void) {
        NSGraphicsContext.saveGraphicsState()
        let sh = NSShadow(); sh.shadowBlurRadius = 4; sh.shadowOffset = NSSize(width: 1, height: -2)
        sh.shadowColor = NSColor.black.withAlphaComponent(0.6); sh.set()
        draw()
        NSGraphicsContext.restoreGraphicsState()
    }
    // Arka sıra: daha büyük, yukarı kalkık ilmekler
    for side: CGFloat in [-1, 1] {
        let l = bowLoop(c, side, k: 1.32, lift: 4)
        shadowed { rgb(velvetDeep).setFill(); l.fill() }
        back.draw(in: l, relativeCenterPosition: NSPoint(x: side * 0.3, y: 0.45))
    }
    // Ön sıra: ana ilmekler
    for side: CGFloat in [-1, 1] {
        let l = bowLoop(c, side, k: 1.15, lift: -1)
        shadowed { rgb(velvetDeep).setFill(); l.fill() }
        front.draw(in: l, relativeCenterPosition: NSPoint(x: side * 0.25, y: 0.35))
        // İlmeğin iç boşluğu (derinlik)
        let inner = bowLoop(CGPoint(x: c.x + side * 3, y: c.y - 0.5), side, k: 0.45)
        NSGradient(colors: [rgb(velvetDeep, 0.85), rgb(velvetDeep, 0)])?.draw(in: inner, angle: side > 0 ? 0 : 180)
        // Üst kenardaki kadife parıltısı
        let rim = NSBezierPath(); rim.lineWidth = 0.9; rim.lineCapStyle = .round
        func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: c.x + side * x * 1.15, y: c.y + y * 1.15 - x / 22) }
        rim.move(to: P(5, 6)); rim.curve(to: P(21, 9.3), controlPoint1: P(9, 10), controlPoint2: P(15, 11))
        rgb((0.85, 0.28, 0.33), 0.55).setStroke(); rim.stroke()
        // Düğüme doğru toplanan kıvrımlar
        for i in 0..<3 {
            let f = NSBezierPath(); f.lineWidth = 0.6; f.lineCapStyle = .round
            let y0 = c.y + 2.5 - CGFloat(i) * 2
            f.move(to: CGPoint(x: c.x + side * 4, y: y0))
            f.curve(to: CGPoint(x: c.x + side * (13 + CGFloat(i) * 2.5), y: y0 + 4 - CGFloat(i) * 3),
                    controlPoint1: CGPoint(x: c.x + side * 7, y: y0 + 2), controlPoint2: CGPoint(x: c.x + side * 10, y: y0 + 3.5))
            rgb(velvetDeep, 0.25).setStroke(); f.stroke()
        }
    }
    // Büyük düğüm
    let kn = NSBezierPath(roundedRect: NSRect(x: c.x - 3.8, y: c.y - 5.5, width: 7.6, height: 11), xRadius: 3, yRadius: 3)
    shadowed { rgb(velvetDeep).setFill(); kn.fill() }
    NSGradient(colors: [rgb(velvetHi), rgb(velvetMid), rgb(velvetDeep)])?.draw(in: kn, angle: -60)
    for dx: CGFloat in [-1.3, 1.2] {
        let f = NSBezierPath(); f.lineWidth = 0.6
        f.move(to: CGPoint(x: c.x + dx, y: c.y + 4.5)); f.curve(to: CGPoint(x: c.x + dx * 0.8, y: c.y - 4.5),
            controlPoint1: CGPoint(x: c.x + dx * 1.4, y: c.y + 2), controlPoint2: CGPoint(x: c.x + dx * 1.3, y: c.y - 2))
        rgb(velvetDeep, 0.45).setStroke(); f.stroke()
    }
}

func shade(_ c: RGB, _ k: CGFloat) -> RGB { (min(1, c.0 * k), min(1, c.1 * k), min(1, c.2 * k)) }
func quad(_ pts: [CGPoint]) -> NSBezierPath {
    let p = NSBezierPath(); p.move(to: pts[0]); for q in pts.dropFirst() { p.line(to: q) }; p.close(); return p
}
func softShadow(_ draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let sh = NSShadow(); sh.shadowBlurRadius = 3; sh.shadowOffset = NSSize(width: 1.5, height: -1.5)
    sh.shadowColor = NSColor.black.withAlphaComponent(0.55); sh.set()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}

// Üç boyutlu hediye çantası: ön yüz, yan körük, içinden taşan kâğıt ve ip saplar (logosuz)
func drawBag3D(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, d: CGFloat, color: RGB) {
    let dy = d * 0.6
    let front = NSBezierPath(rect: NSRect(x: x, y: y, width: w, height: h))
    let side = quad([CGPoint(x: x + w, y: y), CGPoint(x: x + w + d, y: y + dy),
                     CGPoint(x: x + w + d, y: y + h + dy), CGPoint(x: x + w, y: y + h)])
    softShadow { rgb(color).setFill(); front.fill(); side.fill() }

    // Arka sap (içeriden görünen)
    let backHandle = NSBezierPath(); backHandle.lineWidth = 0.8
    backHandle.move(to: CGPoint(x: x + d + w * 0.3, y: y + h + dy))
    backHandle.curve(to: CGPoint(x: x + d + w * 0.7, y: y + h + dy),
                     controlPoint1: CGPoint(x: x + d + w * 0.3, y: y + h + dy + h * 0.4),
                     controlPoint2: CGPoint(x: x + d + w * 0.7, y: y + h + dy + h * 0.4))
    rgb(shade(color, 0.5)).setStroke(); backHandle.stroke()
    // Çantanın içi
    rgb(shade(color, 0.35)).setFill()
    quad([CGPoint(x: x, y: y + h), CGPoint(x: x + w, y: y + h),
          CGPoint(x: x + w + d, y: y + h + dy), CGPoint(x: x + d, y: y + h + dy)]).fill()
    // İçinden taşan krem kâğıt
    let tissue = NSBezierPath()
    tissue.move(to: CGPoint(x: x + w * 0.12, y: y + h))
    tissue.line(to: CGPoint(x: x + w * 0.22, y: y + h + h * 0.28))
    tissue.line(to: CGPoint(x: x + w * 0.42, y: y + h + h * 0.12))
    tissue.line(to: CGPoint(x: x + w * 0.58, y: y + h + h * 0.34))
    tissue.line(to: CGPoint(x: x + w * 0.74, y: y + h + h * 0.1))
    tissue.line(to: CGPoint(x: x + w * 0.9 + d * 0.5, y: y + h + h * 0.24))
    tissue.line(to: CGPoint(x: x + w * 0.92, y: y + h))
    tissue.close()
    NSGradient(colors: [rgb((1, 0.97, 0.94)), rgb((0.88, 0.82, 0.78))])?.draw(in: tissue, angle: -90)
    rgb((0.80, 0.74, 0.70), 0.7).setStroke(); tissue.lineWidth = 0.3; tissue.stroke()

    // Ön yüz: soldan ışık, parlak şerit
    NSGradient(colors: [rgb(shade(color, 1.35)), rgb(color), rgb(shade(color, 0.75))])?.draw(in: front, angle: 0)
    NSColor.white.withAlphaComponent(0.12).setFill()
    NSRect(x: x + w * 0.12, y: y, width: w * 0.1, height: h).fill()
    // Yan körük daha koyu, ortasında katlanma çizgisi
    NSGradient(colors: [rgb(shade(color, 0.55)), rgb(shade(color, 0.4))])?.draw(in: side, angle: 0)
    let fold = NSBezierPath(); fold.lineWidth = 0.4
    fold.move(to: CGPoint(x: x + w + d / 2, y: y + dy / 2 + 2)); fold.line(to: CGPoint(x: x + w + d / 2, y: y + h + dy / 2))
    rgb(shade(color, 0.3)).setStroke(); fold.stroke()
    // Üst kenar kıvrımı
    rgb(shade(color, 0.6)).setFill()
    NSRect(x: x, y: y + h - h * 0.1, width: w, height: 0.5).fill()
    // Ön ip sap
    let handle = NSBezierPath(); handle.lineWidth = 0.9; handle.lineCapStyle = .round
    handle.move(to: CGPoint(x: x + w * 0.3, y: y + h - 1.5))
    handle.curve(to: CGPoint(x: x + w * 0.7, y: y + h - 1.5),
                 controlPoint1: CGPoint(x: x + w * 0.28, y: y + h + h * 0.42),
                 controlPoint2: CGPoint(x: x + w * 0.72, y: y + h + h * 0.42))
    rgb(shade(color, 0.55)).setStroke(); handle.stroke()
    for hx in [x + w * 0.3, x + w * 0.7] {
        rgb((0.9, 0.78, 0.55)).setFill()
        NSBezierPath(ovalIn: NSRect(x: hx - 0.6, y: y + h - 2.1, width: 1.2, height: 1.2)).fill()
    }
}

// Üç boyutlu paket kutusu: kapaklı, kurdeleli, üstünde fiyonk
func drawGiftBox(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, d: CGFloat, box: RGB, ribbon: RGB) {
    let dy = d * 0.6
    let lidH = h * 0.24, ov: CGFloat = 0.8
    let front = NSBezierPath(rect: NSRect(x: x, y: y, width: w, height: h - lidH))
    let side = quad([CGPoint(x: x + w, y: y), CGPoint(x: x + w + d, y: y + dy),
                     CGPoint(x: x + w + d, y: y + h - lidH + dy), CGPoint(x: x + w, y: y + h - lidH)])
    // Kapak
    let ly = y + h - lidH
    let lidFront = NSBezierPath(rect: NSRect(x: x - ov, y: ly, width: w + 2 * ov, height: lidH))
    let lidSide = quad([CGPoint(x: x + w + ov, y: ly), CGPoint(x: x + w + ov + d, y: ly + dy),
                        CGPoint(x: x + w + ov + d, y: ly + lidH + dy), CGPoint(x: x + w + ov, y: ly + lidH)])
    let top = quad([CGPoint(x: x - ov, y: ly + lidH), CGPoint(x: x + w + ov, y: ly + lidH),
                    CGPoint(x: x + w + ov + d, y: ly + lidH + dy), CGPoint(x: x - ov + d, y: ly + lidH + dy)])
    softShadow { rgb(box).setFill(); front.fill(); side.fill(); lidFront.fill(); lidSide.fill(); top.fill() }

    NSGradient(colors: [rgb(shade(box, 1.3)), rgb(box), rgb(shade(box, 0.8))])?.draw(in: front, angle: 0)
    NSGradient(colors: [rgb(shade(box, 0.55)), rgb(shade(box, 0.45))])?.draw(in: side, angle: 0)
    NSGradient(colors: [rgb(shade(box, 1.45)), rgb(shade(box, 1.05))])?.draw(in: lidFront, angle: 0)
    rgb(shade(box, 0.62)).setFill(); lidSide.fill()
    NSGradient(colors: [rgb(shade(box, 1.6)), rgb(shade(box, 1.25))])?.draw(in: top, angle: -30)
    // Kapağın altındaki gölge çizgisi
    rgb(shade(box, 0.45), 0.9).setFill(); NSRect(x: x, y: ly - 0.6, width: w, height: 0.6).fill()

    // Kurdele: önde dikey, yanda yatay, üstte artı
    let rw = max(1.6, w * 0.13)
    let rib = rgb(ribbon), ribDark = rgb(shade(ribbon, 0.72)), ribLight = rgb(shade(ribbon, 1.12))
    ribLight.setFill(); NSRect(x: x + w / 2 - rw / 2, y: y, width: rw, height: h).fill()
    ribDark.setFill()
    quad([CGPoint(x: x + w, y: y + (h - lidH) / 2 - rw / 2), CGPoint(x: x + w + d, y: y + (h - lidH) / 2 - rw / 2 + dy),
          CGPoint(x: x + w + d, y: y + (h - lidH) / 2 + rw / 2 + dy), CGPoint(x: x + w, y: y + (h - lidH) / 2 + rw / 2)]).fill()
    let ty = ly + lidH
    rib.setFill()
    quad([CGPoint(x: x + w / 2 - rw / 2, y: ty), CGPoint(x: x + w / 2 + rw / 2, y: ty),
          CGPoint(x: x + w / 2 + rw / 2 + d, y: ty + dy), CGPoint(x: x + w / 2 - rw / 2 + d, y: ty + dy)]).fill()
    quad([CGPoint(x: x - ov + d / 2, y: ty + dy / 2 - rw * 0.3), CGPoint(x: x + w + ov + d / 2, y: ty + dy / 2 - rw * 0.3),
          CGPoint(x: x + w + ov + d / 2, y: ty + dy / 2 + rw * 0.3), CGPoint(x: x - ov + d / 2, y: ty + dy / 2 + rw * 0.3)]).fill()
    // Fiyonk
    let c = CGPoint(x: x + w / 2 + d / 2, y: ty + dy / 2 + 0.5)
    let s = w / 16
    softShadow {
        for side: CGFloat in [-1, 1] {
            let l = NSBezierPath()
            l.move(to: c)
            l.curve(to: c, controlPoint1: CGPoint(x: c.x + side * 7 * s, y: c.y + 6 * s),
                    controlPoint2: CGPoint(x: c.x + side * 7 * s, y: c.y - 1 * s))
            rib.setFill(); l.fill()
            ribDark.setStroke(); l.lineWidth = 0.3; l.stroke()
        }
    }
    ribLight.setFill(); NSBezierPath(ovalIn: NSRect(x: c.x - 1.1 * s, y: c.y - 0.6 * s, width: 2.2 * s, height: 2.0 * s)).fill()
}

// Yuvarlak şapka kutusu: kapaklı, kurdele bantlı
func drawHatBox(_ rc: NSRect, ribbon: RGB) {
    let lidH = rc.height * 0.35
    let col: RGB = (0.55, 0.06, 0.12)
    let body = NSBezierPath()
    body.appendRect(NSRect(x: rc.minX, y: rc.minY + lidH / 2, width: rc.width, height: rc.height - lidH))
    body.appendOval(in: NSRect(x: rc.minX, y: rc.minY, width: rc.width, height: lidH))
    softShadow { rgb(col).setFill(); body.fill() }
    NSGradient(colors: [rgb(shade(col, 0.7)), rgb(shade(col, 1.35)), rgb(shade(col, 0.65))])?.draw(in: body, angle: 0)
    // Kurdele bandı
    let band = NSBezierPath()
    let by = rc.minY + rc.height * 0.42
    band.appendRect(NSRect(x: rc.minX, y: by, width: rc.width, height: 1.4))
    band.appendOval(in: NSRect(x: rc.minX, y: by - lidH / 2 + 0.7, width: rc.width, height: lidH))
    NSGraphicsContext.saveGraphicsState()
    body.addClip()
    rgb(ribbon).setFill(); NSRect(x: rc.minX, y: by, width: rc.width, height: 1.4).fill()
    NSGraphicsContext.restoreGraphicsState()
    // Kapak
    let rim = NSBezierPath(rect: NSRect(x: rc.minX - 0.6, y: rc.maxY - lidH - 1.6, width: rc.width + 1.2, height: 1.8))
    NSGradient(colors: [rgb(shade(col, 0.8)), rgb(shade(col, 1.4)), rgb(shade(col, 0.75))])?.draw(in: rim, angle: 0)
    let lid = NSBezierPath(ovalIn: NSRect(x: rc.minX - 0.6, y: rc.maxY - lidH, width: rc.width + 1.2, height: lidH))
    NSGradient(colors: [rgb(shade(col, 1.6)), rgb(shade(col, 1.1))])?.draw(in: lid, angle: -90)
}

func renderStaticImage() -> NSImage {
    let scale: CGFloat = 2.5 * S
    let ctx = CGContext(data: nil, width: Int(W * scale), height: Int(H * scale), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: scale, y: scale)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
    drawStaticTree()
    NSGraphicsContext.restoreGraphicsState()
    return NSImage(cgImage: ctx.makeImage()!, size: NSSize(width: W, height: H))
}

// MARK: - Hareketli katman: parıldayan ışıklar + yağan kar
// Animasyonları Core Animation yürütür; uygulama her karede çizim yapmaz, işlemci neredeyse hiç harcanmaz.

final class TreeView: NSView {
    private let world = CALayer()
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        guard let root = layer else { return }
        // Tüm hareketli katmanlar tasarım ölçüsünde çizilip S kadar büyütülür
        world.anchorPoint = .zero
        world.bounds = CGRect(x: 0, y: 0, width: W, height: H)
        world.position = .zero
        world.transform = CATransform3DMakeScale(S, S, 1)
        root.addSublayer(world)
        let scale = NSScreen.main?.backingScaleFactor ?? 2

        // Işık parıltısı görseli (bir kez çizilir)
        let glow = NSImage(size: NSSize(width: 8, height: 8), flipped: false) { rc in
            let c = CGPoint(x: rc.midX, y: rc.midY)
            NSGradient(colors: [rgb(warm, 0.65), rgb(warm, 0)])?.draw(fromCenter: c, radius: 0, toCenter: c, radius: 4, options: [])
            rgb((1, 0.97, 0.88)).setFill()
            NSBezierPath(ovalIn: NSRect(x: c.x - 0.8, y: c.y - 0.8, width: 1.6, height: 1.6)).fill()
            return true
        }
        let glowCG = glow.cgImage(forProposedRect: nil, context: nil, hints: nil)

        var rng = SeededRNG(state: 77)
        var count = 0
        while count < 45 {
            let tier = tiers[Int.random(in: 0..<tiers.count, using: &rng)]
            let p = tier.point(CGFloat.random(in: -0.9...0.9, using: &rng), CGFloat.random(in: 0.35...0.97, using: &rng))
            if isBehindBow(p) { continue }
            count += 1
            let l = CALayer()
            l.contents = glowCG
            l.contentsScale = scale
            l.frame = CGRect(x: p.x - 4, y: p.y - 4, width: 8, height: 8)
            l.opacity = 0
            let a = CABasicAnimation(keyPath: "opacity")
            a.fromValue = 0; a.toValue = 1
            a.duration = Double.random(in: 0.8...2.0)
            a.autoreverses = true
            a.repeatCount = .infinity
            a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            a.timeOffset = Double.random(in: 0...4)
            l.add(a, forKey: "twinkle")
            world.addSublayer(l)
        }

        // Kar taneleri: yukarıda belirip aşağıda kaybolarak düşer
        for _ in 0..<10 {
            let size = CGFloat.random(in: 1.0...2.0)
            let f = CALayer()
            f.backgroundColor = NSColor.white.cgColor
            f.cornerRadius = size / 2
            f.bounds = CGRect(x: 0, y: 0, width: size, height: size)
            f.opacity = 0
            let x = CGFloat.random(in: 6...(W - 6))
            let dur = Double.random(in: 9...16)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: x, y: H - 2))
            for k in 1...6 {
                let y = H - 2 - CGFloat(k) / 6 * (H - 34)
                path.addLine(to: CGPoint(x: x + sin(CGFloat(k) * 1.3 + x) * 3, y: y))
            }
            let move = CAKeyframeAnimation(keyPath: "position")
            move.path = path
            move.calculationMode = .cubicPaced
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.85, 0.85, 0]
            fade.keyTimes = [0, 0.2, 0.75, 1]
            let g = CAAnimationGroup()
            g.animations = [move, fade]
            g.duration = dur
            g.repeatCount = .infinity
            g.timeOffset = Double.random(in: 0...dur)
            f.add(g, forKey: "fall")
            world.addSublayer(f)
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // Ağaca tıklanınca dokunulan yerden kar dökülür; basılı tutup sürükleyince
    // kar fareyi takip ederek sürükleme yönüne savrulur.
    private var lastDrag: CGPoint?
    private var dragging = false

    private func designPoint(_ event: NSEvent) -> CGPoint {
        let wp = convert(event.locationInWindow, from: nil)
        return CGPoint(x: wp.x / S, y: wp.y / S)
    }

    // Karın savrulabileceği alan: pencerenin biraz içinde biter ki kar kenarda kesik görünmesin.
    // Sınıra yaklaşan kar yavaşlayıp orada durur ve oradan yere süzülür.
    private let snowArea = CGRect(x: 6, y: 0, width: W - 9, height: H - 6)

    private func soften(_ v: CGFloat, _ lo: CGFloat, _ hi: CGFloat) -> CGFloat {
        let band: CGFloat = 14   // sınırdan önceki yumuşak frenleme bölgesi
        if v > hi - band { return hi - band + band * tanh((v - (hi - band)) / band) }
        if v < lo + band { return lo + band - band * tanh(((lo + band) - v) / band) }
        return v
    }
    private func inSnowArea(_ q: CGPoint) -> CGPoint {
        CGPoint(x: soften(q.x, snowArea.minX, snowArea.maxX), y: min(soften(q.y, -100, snowArea.maxY), snowArea.maxY))
    }

    private func isOnTree(_ p: CGPoint) -> Bool {
        p.y > treeBase - 4 && p.y < treeTop + 16 && (abs(p.x - CX) < halfWidth(at: p.y) + 6 || p.y > treeTop - 10)
    }

    override func mouseDown(with event: NSEvent) {
        let p = designPoint(event)
        dragging = isOnTree(p)
        lastDrag = p
        if dragging { spawnSnow(at: p, count: 75, push: .zero, puff: true) }
    }

    override func mouseDragged(with event: NSEvent) {
        guard dragging, let last = lastDrag else { return }
        let raw = designPoint(event)
        // Sınırın dışına çıkınca yeni kar savrulmaz; havadaki kar sınırda kalıp yere düşer
        guard snowArea.contains(raw) else { lastDrag = raw; return }
        let p = raw
        let dx = p.x - last.x, dy = p.y - last.y
        let dist = hypot(dx, dy)
        guard dist >= 3 else { return }   // her küçük kıpırtıda değil, belli aralıklarla
        lastDrag = p
        // Hızlı sürüklemede daha çok ve daha uzağa savrulan kar
        let speed = min(dist, 20)
        let push = CGVector(dx: dx / dist * speed * 1.4, dy: dy / dist * speed * 0.8)
        spawnSnow(at: p, count: Int(8 + speed * 1.2), push: push, puff: false)
    }

    override func mouseUp(with event: NSEvent) {
        dragging = false
        lastDrag = nil
    }

    private func spawnSnow(at p: CGPoint, count: Int, push: CGVector, puff: Bool) {
        let root = world
        let ground: CGFloat = 14
        CATransaction.begin()
        var flakes: [CALayer] = []
        CATransaction.setCompletionBlock { flakes.forEach { $0.removeFromSuperlayer() } }

        if puff {
            // Dokunulan yerde kısa bir kar tozu bulutu
            let cloud = CALayer()
            cloud.bounds = CGRect(x: 0, y: 0, width: 14, height: 14)
            cloud.position = p
            cloud.cornerRadius = 7
            cloud.backgroundColor = NSColor.white.withAlphaComponent(0.55).cgColor
            cloud.opacity = 0
            root.addSublayer(cloud); flakes.append(cloud)
            let grow = CABasicAnimation(keyPath: "transform.scale"); grow.fromValue = 0.3; grow.toValue = 2.2
            let vanish = CAKeyframeAnimation(keyPath: "opacity"); vanish.values = [0, 0.7, 0]; vanish.keyTimes = [0, 0.15, 1]
            let pg = CAAnimationGroup(); pg.animations = [grow, vanish]; pg.duration = 0.7
            pg.fillMode = .both; pg.isRemovedOnCompletion = false
            cloud.add(pg, forKey: "puff")
        }

        let spread: CGFloat = puff ? 16 : 7
        for i in 0..<count {
            let size = i % 9 == 0 ? CGFloat.random(in: 2.4...3.6) : CGFloat.random(in: 0.8...2.2)
            let f = CALayer()
            f.backgroundColor = NSColor(srgbRed: 0.97, green: 0.98, blue: 1, alpha: 1).cgColor
            f.cornerRadius = size / 2
            f.bounds = CGRect(x: 0, y: 0, width: size, height: size)
            f.position = CGPoint(x: -20, y: -20)
            root.addSublayer(f); flakes.append(f)

            // Önce dağılır (sürüklemede sürükleme yönüne savrulur), sonra süzülerek yere düşer
            let k = CGFloat.random(in: 0.5...1.3)
            let start = inSnowArea(CGPoint(x: p.x + .random(in: -4...4), y: p.y + .random(in: -3...3)))
            let pop = inSnowArea(CGPoint(x: start.x + .random(in: -spread...spread) + push.dx * k,
                                         y: start.y + .random(in: 0...(spread * 0.55)) + push.dy * k))
            let end = inSnowArea(CGPoint(x: pop.x + .random(in: -16...16) + push.dx * k * 0.8, y: ground + .random(in: 0...8)))
            let path = CGMutablePath()
            path.move(to: start)
            path.addQuadCurve(to: pop, control: inSnowArea(CGPoint(x: (start.x + pop.x) / 2, y: max(start.y, pop.y) + 3)))
            path.addCurve(to: end, control1: inSnowArea(CGPoint(x: pop.x + .random(in: -6...6), y: pop.y - (pop.y - end.y) * 0.3)),
                          control2: inSnowArea(CGPoint(x: end.x + .random(in: -6...6), y: end.y + (pop.y - end.y) * 0.3)))
            let dur = Double.random(in: 1.4...2.6) * Double(max(0.5, (p.y - ground) / 120))
            let move = CAKeyframeAnimation(keyPath: "position")
            move.path = path
            move.timingFunction = CAMediaTimingFunction(name: .easeIn)
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.05, 0.8, 1]
            let g = CAAnimationGroup()
            g.animations = [move, fade]
            g.duration = dur + 0.3
            g.beginTime = CACurrentMediaTime() + Double(i) * (puff ? 0.006 : 0.003)
            g.fillMode = .both
            g.isRemovedOnCompletion = false
            f.add(g, forKey: "burst")
        }
        CATransaction.commit()
    }

    override func rightMouseDown(with event: NSEvent) {
        let menu = NSMenu()
        menu.addItem(withTitle: "Ağacı Kapat", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }
}

// MARK: - Uygulama

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    let centerFromLeft: CGFloat = 158    // ağacın ortasının ekranın sol kenarına uzaklığı (Dock'a değmez)

    func applicationDidFinishLaunching(_ notification: Notification) {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: W * S, height: H * S),
                          styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        // Sabit ağaç bir kez çizilir; üstteki şeffaf katmanda yalnızca ışıklar ve kar hareket eder
        let frame = NSRect(x: 0, y: 0, width: W * S, height: H * S)
        let container = NSView(frame: frame)
        let treeImage = NSImageView(frame: frame)
        treeImage.image = renderStaticImage()
        treeImage.imageScaling = .scaleAxesIndependently
        container.addSubview(treeImage)
        container.addSubview(TreeView(frame: frame))
        window.contentView = container
        position()
        window.orderFrontRegardless()
        NotificationCenter.default.addObserver(self, selector: #selector(position),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    @objc func position() {
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        // Ekranın en alt kenarından başlar; Dock'un sağında, sağ kenardan taşmadan durur
        let f = screen.frame
        window.setFrameOrigin(NSPoint(x: f.minX + centerFromLeft - W * S / 2, y: f.minY - 2 * S))
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)   // Dock'ta ikon yok
let delegate = AppDelegate()
app.delegate = delegate
app.run()
