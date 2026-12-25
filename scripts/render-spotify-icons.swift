#!/usr/bin/swift
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// Vitrine alternate icons. Artwork is rendered at 1024px; iOS applies its own icon mask.
private let canvas: CGFloat = 1024
private func cg(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: r, green: g, blue: b, alpha: a)
}
private func path(_ c: CGContext, _ rect: CGRect, _ fill: CGColor) {
    c.setFillColor(fill); c.fill(rect)
}
private func ellipse(_ c: CGContext, _ rect: CGRect, _ fill: CGColor) {
    c.setFillColor(fill); c.fillEllipse(in: rect)
}
private func strokeEllipse(_ c: CGContext, _ rect: CGRect, _ stroke: CGColor, _ width: CGFloat) {
    c.setStrokeColor(stroke); c.setLineWidth(width); c.strokeEllipse(in: rect)
}
private func linear(_ c: CGContext, _ rect: CGRect, _ colors: [CGColor], _ from: CGPoint, _ to: CGPoint) {
    guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil) else { return }
    c.saveGState(); c.clip(to: rect); c.drawLinearGradient(gradient, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]); c.restoreGState()
}
private func radial(_ c: CGContext, _ center: CGPoint, _ radius: CGFloat, _ colors: [CGColor]) {
    guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil) else { return }
    c.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [.drawsAfterEndLocation])
}
private func line(_ c: CGContext, _ points: [CGPoint], _ color: CGColor, _ width: CGFloat) {
    guard let first = points.first else { return }
    let p = CGMutablePath(); p.move(to: first)
    for point in points.dropFirst() { p.addLine(to: point) }
    c.addPath(p); c.setStrokeColor(color); c.setLineWidth(width); c.setLineCap(.round); c.setLineJoin(.round); c.strokePath()
}
private func ring(_ c: CGContext, center: CGPoint, radius: CGFloat, color: CGColor, width: CGFloat) {
    strokeEllipse(c, CGRect(x: center.x-radius, y: center.y-radius, width: radius*2, height: radius*2), color, width)
}
private func spotifyMark(_ c: CGContext, center: CGPoint, radius: CGFloat, ink: CGColor, widthScale: CGFloat = 1) {
    // Three clean, individually stroked arcs; keep the mark legible at home-screen size.
    let curves: [(CGFloat, CGFloat, CGFloat)] = [(0.57, 0.305, 0.070), (0.43, 0.245, 0.061), (0.30, 0.180, 0.052)]
    c.saveGState(); c.setStrokeColor(ink); c.setLineCap(.round)
    for (offset, half, lineWidth) in curves {
        let y = center.y + offset * radius
        let p = CGMutablePath()
        p.move(to: CGPoint(x: center.x-half*radius, y: y))
        p.addQuadCurve(to: CGPoint(x: center.x+half*radius, y: y),
                       control: CGPoint(x: center.x, y: y + 0.105*radius))
        c.addPath(p); c.setLineWidth(lineWidth*radius*widthScale); c.strokePath()
    }
    c.restoreGState()
}
private func star(_ c: CGContext, _ point: CGPoint, _ radius: CGFloat, _ color: CGColor) {
    line(c, [CGPoint(x:point.x-radius,y:point.y), CGPoint(x:point.x,y:point.y),
             CGPoint(x:point.x+radius,y:point.y)], color, max(2,radius*0.10))
    line(c, [CGPoint(x:point.x,y:point.y-radius), CGPoint(x:point.x,y:point.y+radius)], color, max(2,radius*0.10))
}
// Original mini mascots add personality without replacing or covering the Spotify mark.
private func polygon(_ c: CGContext, _ points: [CGPoint], _ fill: CGColor) {
    guard let first = points.first else { return }
    let p = CGMutablePath(); p.move(to:first)
    for point in points.dropFirst() { p.addLine(to:point) }
    p.closeSubpath(); c.addPath(p); c.setFillColor(fill); c.fillPath()
}
private func drawMascot(_ c: CGContext, style: Int) {
    let center = CGPoint(x:190,y:820)
    let palettes:[(CGColor,CGColor,CGColor)] = [
        (cg(0.08,0.10,0.14),cg(1,0.72,0.30),cg(0.18,0.95,0.52)),
        (cg(0.92,0.95,1),cg(0.40,0.78,1),cg(0.22,0.16,0.45)),
        (cg(0.10,0.13,0.20),cg(0.60,0.78,0.95),cg(0.18,0.95,0.52)),
        (cg(0.04,0.18,0.12),cg(0.25,1,0.65),cg(0.02,0.08,0.06)),
        (cg(0.22,0.06,0.13),cg(1,0.65,0.30),cg(0.12,0.03,0.08)),
        (cg(0.04,0.12,0.22),cg(0.32,0.84,1),cg(0.02,0.06,0.12)),
        (cg(0.30,0.10,0.18),cg(1,0.78,0.82),cg(0.18,0.04,0.10)),
        (cg(0.02,0.12,0.08),cg(0.20,1,0.48),cg(0.01,0.05,0.03)),
        (cg(0.12,0.055,0.025),cg(1,0.72,0.34),cg(0.08,0.025,0.01)),
        (cg(0.90,0.92,0.96),cg(0.40,0.78,1),cg(0.025,0.08,0.16)),
        (cg(0.12,0.045,0.18),cg(0.92,0.55,1),cg(0.025,0.01,0.06)),
        (cg(0.025,0.12,0.16),cg(0.30,0.90,0.88),cg(0.005,0.035,0.05))
    ]
    let p=palettes[style % palettes.count]
    c.saveGState()
    // Small floating mascot medallion.
    ellipse(c,CGRect(x:center.x-100,y:center.y-100,width:200,height:200),cg(0.01,0.02,0.035,0.82))
    ring(c,center:center,radius:96,color:p.1,width:6)
    // Hoodie / shoulders.
    let body=CGMutablePath()
    body.move(to:CGPoint(x:center.x-65,y:center.y-75))
    body.addQuadCurve(to:CGPoint(x:center.x+65,y:center.y-75),control:CGPoint(x:center.x,y:center.y-145))
    body.addLine(to:CGPoint(x:center.x+82,y:center.y-92))
    body.addQuadCurve(to:CGPoint(x:center.x-82,y:center.y-92),control:CGPoint(x:center.x,y:center.y-48))
    body.closeSubpath(); c.addPath(body); c.setFillColor(p.0); c.fillPath()
    // Distinct silhouettes: round bear ears, long bunny ears, or pointed fox/cat ears.
    if style == 8 {
        ellipse(c,CGRect(x:center.x-78,y:center.y+45,width:54,height:54),p.0)
        ellipse(c,CGRect(x:center.x+24,y:center.y+45,width:54,height:54),p.0)
        ellipse(c,CGRect(x:center.x-65,y:center.y+58,width:28,height:28),p.1)
        ellipse(c,CGRect(x:center.x+37,y:center.y+58,width:28,height:28),p.1)
    } else if style == 10 {
        ellipse(c,CGRect(x:center.x-64,y:center.y+48,width:38,height:100),p.0)
        ellipse(c,CGRect(x:center.x+26,y:center.y+48,width:38,height:100),p.0)
        ellipse(c,CGRect(x:center.x-54,y:center.y+65,width:18,height:65),p.1)
        ellipse(c,CGRect(x:center.x+36,y:center.y+65,width:18,height:65),p.1)
    } else {
        polygon(c,[CGPoint(x:center.x-66,y:center.y+35),CGPoint(x:center.x-78,y:center.y+105),CGPoint(x:center.x-18,y:center.y+75)],p.0)
        polygon(c,[CGPoint(x:center.x+66,y:center.y+35),CGPoint(x:center.x+78,y:center.y+105),CGPoint(x:center.x+18,y:center.y+75)],p.0)
        polygon(c,[CGPoint(x:center.x-57,y:center.y+48),CGPoint(x:center.x-65,y:center.y+88),CGPoint(x:center.x-31,y:center.y+68)],p.1)
        polygon(c,[CGPoint(x:center.x+57,y:center.y+48),CGPoint(x:center.x+65,y:center.y+88),CGPoint(x:center.x+31,y:center.y+68)],p.1)
    }
    ellipse(c,CGRect(x:center.x-68,y:center.y-12,width:136,height:126),p.0)
    // Headphone arc and ear cups.
    c.addArc(center:center,radius:78,startAngle:CGFloat.pi*0.10,endAngle:CGFloat.pi*0.90,clockwise:false)
    c.setStrokeColor(p.1); c.setLineWidth(13); c.strokePath()
    ellipse(c,CGRect(x:center.x-88,y:center.y-10,width:27,height:52),p.1)
    ellipse(c,CGRect(x:center.x+61,y:center.y-10,width:27,height:52),p.1)
    // Eyes, nose and tiny smile.
    ellipse(c,CGRect(x:center.x-35,y:center.y+28,width:12,height:16),p.2)
    ellipse(c,CGRect(x:center.x+23,y:center.y+28,width:12,height:16),p.2)
    ellipse(c,CGRect(x:center.x-7,y:center.y+3,width:14,height:9),p.1)
    line(c,[CGPoint(x:center.x,y:center.y+3),CGPoint(x:center.x,y:center.y-8),CGPoint(x:center.x-10,y:center.y-15)],p.1,4)
    line(c,[CGPoint(x:center.x,y:center.y-8),CGPoint(x:center.x+10,y:center.y-15)],p.1,4)
    star(c,CGPoint(x:center.x+88,y:center.y+94),12,p.1)
    c.restoreGState()
}
private func drawCharacter(_ c: CGContext, style: Int) {
    // Character portraits with signature props; Spotify remains the main focal point.
    let x: CGFloat = 190, y: CGFloat = 820
    let dark = cg(0.025,0.035,0.065)
    c.saveGState()
    switch style {
    case 12: // Electric mouse: lightning ears, red cheeks and bolt tail.
        polygon(c,[CGPoint(x:x-45,y:y+55),CGPoint(x:x-88,y:y+145),CGPoint(x:x-22,y:y+110)],cg(1,0.78,0.08))
        polygon(c,[CGPoint(x:x+45,y:y+55),CGPoint(x:x+82,y:y+150),CGPoint(x:x+22,y:y+110)],cg(1,0.78,0.08))
        ellipse(c,CGRect(x:x-68,y:y-12,width:136,height:128),cg(1,0.82,0.12))
        ellipse(c,CGRect(x:x-42,y:y+35,width:13,height:18),dark); ellipse(c,CGRect(x:x+29,y:y+35,width:13,height:18),dark)
        ellipse(c,CGRect(x:x-62,y:y+2,width:25,height:25),cg(1,0.18,0.20)); ellipse(c,CGRect(x:x+37,y:y+2,width:25,height:25),cg(1,0.18,0.20))
        line(c,[CGPoint(x:x+66,y:y-50),CGPoint(x:x+100,y:y-18),CGPoint(x:x+76,y:y-5),CGPoint(x:x+112,y:y+28)],cg(1,0.82,0.12),13)
    case 13: // White bow cat with a heart charm.
        ellipse(c,CGRect(x:x-70,y:y-8,width:140,height:126),cg(0.98,0.97,0.91))
        ellipse(c,CGRect(x:x-42,y:y+35,width:11,height:15),dark); ellipse(c,CGRect(x:x+31,y:y+35,width:11,height:15),dark)
        line(c,[CGPoint(x:x-58,y:y+23),CGPoint(x:x-88,y:y+32)],dark,4); line(c,[CGPoint(x:x-58,y:y+5),CGPoint(x:x-88,y:y+2)],dark,4)
        line(c,[CGPoint(x:x+58,y:y+23),CGPoint(x:x+88,y:y+32)],dark,4); line(c,[CGPoint(x:x+58,y:y+5),CGPoint(x:x+88,y:y+2)],dark,4)
        ellipse(c,CGRect(x:x+24,y:y+83,width:42,height:28),cg(1,0.20,0.42)); ellipse(c,CGRect(x:x+7,y:y+83,width:28,height:28),cg(1,0.20,0.42))
    case 14: // Blue alien with oversized ears and surfboard.
        polygon(c,[CGPoint(x:x-55,y:y+42),CGPoint(x:x-125,y:y+118),CGPoint(x:x-95,y:y-10),CGPoint(x:x-40,y:y+4)],cg(0.10,0.48,0.95))
        polygon(c,[CGPoint(x:x+55,y:y+42),CGPoint(x:x+125,y:y+118),CGPoint(x:x+95,y:y-10),CGPoint(x:x+40,y:y+4)],cg(0.10,0.48,0.95))
        ellipse(c,CGRect(x:x-70,y:y-12,width:140,height:130),cg(0.12,0.55,0.98))
        ellipse(c,CGRect(x:x-44,y:y+37,width:25,height:30),cg(0.98,0.98,1)); ellipse(c,CGRect(x:x+19,y:y+37,width:25,height:30),cg(0.98,0.98,1))
        ellipse(c,CGRect(x:x-35,y:y+45,width:12,height:18),dark); ellipse(c,CGRect(x:x+25,y:y+45,width:12,height:18),dark)
        line(c,[CGPoint(x:x-94,y:y-92),CGPoint(x:x+96,y:y-92)],cg(1,0.36,0.26),12)
    case 15: // Pink round star friend.
        ellipse(c,CGRect(x:x-67,y:y-18,width:134,height:132),cg(1,0.48,0.70))
        ellipse(c,CGRect(x:x-42,y:y+29,width:17,height:24),cg(0.08,0.12,0.25)); ellipse(c,CGRect(x:x+25,y:y+29,width:17,height:24),cg(0.08,0.12,0.25))
        ellipse(c,CGRect(x:x-63,y:y-18,width:38,height:26),cg(0.94,0.20,0.36)); ellipse(c,CGRect(x:x+25,y:y-18,width:38,height:26),cg(0.94,0.20,0.36))
        star(c,CGPoint(x:x+88,y:y+105),27,cg(1,0.86,0.18))
    case 17: // Doraemon: blue robotic cat, white face, red nose, whiskers and bell.
        ellipse(c,CGRect(x:x-78,y:y-30,width:156,height:160),cg(0.06,0.43,0.91))
        ellipse(c,CGRect(x:x-64,y:y-2,width:128,height:108),cg(0.98,0.98,0.96))
        ellipse(c,CGRect(x:x-32,y:y+57,width:18,height:31),cg(0.025,0.035,0.065))
        ellipse(c,CGRect(x:x+14,y:y+57,width:18,height:31),cg(0.025,0.035,0.065))
        ellipse(c,CGRect(x:x-9,y:y+28,width:18,height:18),cg(0.96,0.12,0.16))
        ellipse(c,CGRect(x:x-3,y:y+34,width:5,height:5),cg(1,0.72,0.72))
        ellipse(c,CGRect(x:x-4,y:y+3,width:8,height:5),cg(0.025,0.035,0.065))
        line(c,[CGPoint(x:x-47,y:y+23),CGPoint(x:x-91,y:y+34)],dark,4)
        line(c,[CGPoint(x:x-48,y:y+8),CGPoint(x:x-94,y:y+8)],dark,4)
        line(c,[CGPoint(x:x-46,y:y-8),CGPoint(x:x-88,y:y-20)],dark,4)
        line(c,[CGPoint(x:x+47,y:y+23),CGPoint(x:x+91,y:y+34)],dark,4)
        line(c,[CGPoint(x:x+48,y:y+8),CGPoint(x:x+94,y:y+8)],dark,4)
        line(c,[CGPoint(x:x+46,y:y-8),CGPoint(x:x+88,y:y-20)],dark,4)
        // Red collar and golden bell.
        line(c,[CGPoint(x:x-53,y:y-40),CGPoint(x:x+53,y:y-40)],cg(0.95,0.08,0.12),12)
        ellipse(c,CGRect(x:x-16,y:y-58,width:32,height:32),cg(1,0.76,0.12))
        ellipse(c,CGRect(x:x-4,y:y-50,width:8,height:8),cg(0.45,0.24,0.02))
    default: // Red web-slinging hero mask.
        ellipse(c,CGRect(x:x-68,y:y-12,width:136,height:130),cg(0.86,0.055,0.10))
        for d in stride(from: -48, through: 48, by: 24) {
            line(c,[CGPoint(x:x+CGFloat(d),y:y+108),CGPoint(x:x,y:y+54),CGPoint(x:x-CGFloat(d),y:y-8)],cg(0.16,0.18,0.24,0.75),3)
        }
        line(c,[CGPoint(x:x-58,y:y+55),CGPoint(x:x,y:y+44),CGPoint(x:x+58,y:y+55)],cg(0.16,0.18,0.24,0.75),3)
        polygon(c,[CGPoint(x:x-52,y:y+46),CGPoint(x:x-12,y:y+34),CGPoint(x:x-28,y:y+10)],cg(0.94,0.98,1))
        polygon(c,[CGPoint(x:x+52,y:y+46),CGPoint(x:x+12,y:y+34),CGPoint(x:x+28,y:y+10)],cg(0.94,0.98,1))
    }
    c.addArc(center:CGPoint(x:x,y:y+28),radius:82,startAngle:CGFloat.pi*0.10,endAngle:CGFloat.pi*0.90,clockwise:false)
    c.setStrokeColor(cg(0.18,0.96,0.52)); c.setLineWidth(9); c.strokePath()
    ellipse(c,CGRect(x:x-92,y:y+16,width:20,height:42),cg(0.18,0.96,0.52))
    ellipse(c,CGRect(x:x+72,y:y+16,width:20,height:42),cg(0.18,0.96,0.52))
    c.restoreGState()
}
private func centralBadge(_ c: CGContext, fill: CGColor, edge: CGColor, mark: CGColor, radius: CGFloat = 330) {
    let center = CGPoint(x:512,y:512)
    // Keep each artwork's bespoke outer medallion, but make the Spotify identity
    // unmistakable in every variant: the same vivid Spotify-green roundel and
    // dark three-arc sound mark are always the foreground focal point.
    ellipse(c, CGRect(x:512-radius,y:512-radius,width:radius*2,height:radius*2), fill)
    ring(c, center:center, radius:radius-12, color:edge, width:8)

    let logoRadius = radius * 0.77
    ellipse(c,
            CGRect(x:center.x-logoRadius,y:center.y-logoRadius,width:logoRadius*2,height:logoRadius*2),
            cg(0.12,0.95,0.42))
    ring(c, center:center, radius:logoRadius-5, color:cg(0.015,0.16,0.075,0.72), width:5)
    spotifyMark(c, center:center, radius:logoRadius*0.78, ink:cg(0.005,0.045,0.022), widthScale:1.16)
}
private func render(_ name: String, _ style: Int, to folder: URL) throws {
    guard let c = CGContext(data:nil, width:1024, height:1024, bitsPerComponent:8, bytesPerRow:4096,
                            space:CGColorSpaceCreateDeviceRGB(), bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else {
        throw NSError(domain:"VitrineIcon",code:1)
    }
    let full = CGRect(x:0,y:0,width:1024,height:1024), center = CGPoint(x:512,y:512)
    // Draw in conventional bottom-left Core Graphics coordinates; no baked-in rounded corners.
    switch style {
    case 0: // Obsidian Gold: black glass, warm gold orbit, emerald mark.
        linear(c,full,[cg(0.006,0.012,0.020),cg(0.055,0.065,0.080),cg(0.008,0.014,0.024)],CGPoint(x:80,y:950),CGPoint(x:940,y:40))
        radial(c,CGPoint(x:310,y:760),420,[cg(0.95,0.62,0.20,0.25),cg(0.95,0.62,0.20,0)])
        ring(c,center:center,radius:420,color:cg(0.92,0.68,0.30,0.85),width:5)
        ring(c,center:center,radius:390,color:cg(1,0.90,0.66,0.30),width:2)
        centralBadge(c,fill:cg(0.015,0.055,0.040),edge:cg(0.93,0.70,0.33),mark:cg(0.10,0.95,0.48),radius:320)
        star(c,CGPoint(x:790,y:760),28,cg(1,0.86,0.58)); star(c,CGPoint(x:230,y:300),16,cg(1,0.86,0.58))
    case 1: // Prism: refracted spectral glass facets.
        linear(c,full,[cg(0.015,0.025,0.10),cg(0.12,0.035,0.25),cg(0.015,0.10,0.19)],CGPoint(x:0,y:1024),CGPoint(x:1024,y:0))
        for i in 0..<7 {
            let x = CGFloat(i)*190-180
            let p=CGMutablePath(); p.move(to:CGPoint(x:x,y:0)); p.addLine(to:CGPoint(x:x+430,y:0)); p.addLine(to:CGPoint(x:x+900,y:1024)); p.addLine(to:CGPoint(x:x+470,y:1024)); p.closeSubpath()
            c.addPath(p); c.setFillColor(cg([0.1,0.15,0.1,0.2,0.1,0.15,0.1][i],0.22,0.85,0.13)); c.fillPath()
        }
        ring(c,center:center,radius:410,color:cg(0.64,0.82,1,0.8),width:8)
        centralBadge(c,fill:cg(0.92,0.96,1,0.94),edge:cg(0.38,0.70,1),mark:cg(0.025,0.055,0.12),radius:300)
    case 2: // Vinyl Nocturne: record grooves and emerald label.
        linear(c,full,[cg(0.005,0.008,0.018),cg(0.045,0.055,0.095),cg(0.004,0.008,0.018)],CGPoint(x:0,y:1024),CGPoint(x:1024,y:0))
        for i in 0..<13 { ring(c,center:center,radius:CGFloat(455-i*23),color:cg(0.45,0.55,0.66,0.13+CGFloat(i%3)*0.035),width:3) }
        radial(c,CGPoint(x:360,y:720),520,[cg(0.18,0.32,0.45,0.25),cg(0.1,0.2,0.3,0)])
        centralBadge(c,fill:cg(0.02,0.28,0.15),edge:cg(0.45,0.95,0.70),mark:cg(0.005,0.025,0.015),radius:225)
        ellipse(c,CGRect(x:496,y:496,width:32,height:32),cg(0.82,0.88,0.92))
    case 3: // Cyber Jade: luminous emerald energy portal.
        linear(c,full,[cg(0.004,0.025,0.026),cg(0.005,0.18,0.12),cg(0.005,0.025,0.03)],CGPoint(x:0,y:1024),CGPoint(x:1024,y:0))
        for i in 0..<5 { ring(c,center:center,radius:CGFloat(260+i*48),color:cg(0.08,1,0.55,0.22+CGFloat(4-i)*0.08),width:CGFloat(3+i%2*2)) }
        radial(c,center,360,[cg(0.12,0.95,0.50,0.30),cg(0.02,0.16,0.10,0)])
        centralBadge(c,fill:cg(0.08,0.95,0.43),edge:cg(0.75,1,0.85),mark:cg(0.004,0.055,0.025),radius:285)
    case 4: // Solar Flare: deep plum with a molten amber sun.
        linear(c,full,[cg(0.035,0.008,0.07),cg(0.20,0.025,0.12),cg(0.015,0.012,0.045)],CGPoint(x:0,y:1024),CGPoint(x:1024,y:0))
        radial(c,CGPoint(x:512,y:680),460,[cg(1,0.56,0.15,0.72),cg(0.95,0.15,0.08,0.08),cg(0.95,0.15,0.08,0)])
        for i in 0..<24 {
            let a=CGFloat(i)*CGFloat.pi/12, r:CGFloat=390
            line(c,[CGPoint(x:512+cos(a)*r,y:512+sin(a)*r),CGPoint(x:512+cos(a)*(r+32),y:512+sin(a)*(r+32))],cg(1,0.65,0.28,0.65),5)
        }
        centralBadge(c,fill:cg(0.10,0.035,0.10),edge:cg(1,0.58,0.23),mark:cg(1,0.78,0.38),radius:300)
    case 5: // Deep Ocean: blue-black, concentric sonar and aqua mark.
        linear(c,full,[cg(0.003,0.012,0.045),cg(0.008,0.12,0.25),cg(0.002,0.018,0.07)],CGPoint(x:0,y:1024),CGPoint(x:1024,y:0))
        for i in 0..<8 { ring(c,center:center,radius:CGFloat(180+i*38),color:cg(0.16,0.72,1,0.15+CGFloat(i%2)*0.08),width:4) }
        radial(c,CGPoint(x:700,y:760),420,[cg(0.1,0.7,1,0.20),cg(0.1,0.7,1,0)])
        centralBadge(c,fill:cg(0.02,0.20,0.34),edge:cg(0.32,0.88,1),mark:cg(0.56,0.96,1),radius:270)
    case 8: // Lunar Bear: midnight indigo with warm champagne orbit.
        linear(c,full,[cg(0.012,0.018,0.055),cg(0.12,0.10,0.28),cg(0.015,0.02,0.07)],CGPoint(x:0,y:1024),CGPoint(x:1024,y:0))
        radial(c,CGPoint(x:740,y:760),420,[cg(0.8,0.65,1,0.24),cg(0.8,0.65,1,0)])
        for i in 0..<4 { ring(c,center:center,radius:CGFloat(300+i*34),color:cg(0.8,0.72,1,0.22),width:4) }
        centralBadge(c,fill:cg(0.07,0.055,0.16),edge:cg(0.86,0.76,1),mark:cg(0.005,0.045,0.022),radius:285)
    case 10: // Arctic Bunny: ice blue aurora.
        linear(c,full,[cg(0.005,0.035,0.09),cg(0.02,0.36,0.48),cg(0.04,0.08,0.25)],CGPoint(x:0,y:1024),CGPoint(x:1024,y:0))
        for i in 0..<7 { ring(c,center:center,radius:CGFloat(190+i*35),color:cg(0.38,0.9,1,0.20),width:5) }
        radial(c,CGPoint(x:720,y:720),390,[cg(0.3,0.9,1,0.30),cg(0.3,0.9,1,0)])
        centralBadge(c,fill:cg(0.82,0.94,1),edge:cg(0.35,0.85,1),mark:cg(0.005,0.045,0.022),radius:285)
    case 11: // Cosmic Cat: ultraviolet nebula.
        linear(c,full,[cg(0.025,0.005,0.08),cg(0.22,0.025,0.36),cg(0.015,0.02,0.10)],CGPoint(x:0,y:1024),CGPoint(x:1024,y:0))
        radial(c,CGPoint(x:700,y:760),480,[cg(0.9,0.3,1,0.32),cg(0.9,0.3,1,0)])
        for i in 0..<5 { ring(c,center:center,radius:CGFloat(260+i*36),color:cg(0.85,0.4,1,0.25),width:4) }
        centralBadge(c,fill:cg(0.10,0.025,0.18),edge:cg(0.92,0.55,1),mark:cg(0.005,0.045,0.022),radius:285)
    case 6: // Rose Chrome: metallic rose gradient and porcelain medallion.
        linear(c,full,[cg(0.10,0.025,0.06),cg(0.72,0.30,0.39),cg(0.18,0.035,0.13),cg(0.025,0.012,0.035)],CGPoint(x:100,y:1024),CGPoint(x:920,y:0))
        ring(c,center:center,radius:430,color:cg(1,0.80,0.82,0.85),width:10)
        ring(c,center:center,radius:402,color:cg(1,0.94,0.90,0.35),width:3)
        centralBadge(c,fill:cg(0.96,0.84,0.82),edge:cg(1,1,1),mark:cg(0.18,0.025,0.075),radius:300)
    default: // Pixel Studio: crisp pixel field, large unmistakable Spotify mark.
        path(c,full,cg(0.008,0.035,0.025))
        for row in 0..<16 { for col in 0..<16 {
            if (row+col)%3 == 0 {
                let rect=CGRect(x:CGFloat(col)*64+8,y:CGFloat(row)*64+8,width:48,height:48)
                path(c,rect,cg(0.06,0.35,0.20,0.55))
            }
        }}
        centralBadge(c,fill:cg(0.01,0.10,0.06),edge:cg(0.16,1,0.48),mark:cg(0.005,0.045,0.022),radius:345)
    }
    if style == 8 || style == 10 || style == 11 { drawMascot(c,style:style) }
    else if style >= 12 { drawCharacter(c,style:style) }
    guard let image=c.makeImage() else { throw NSError(domain:"VitrineIcon",code:2) }
    let url=folder.appendingPathComponent(name+".png")
    guard let destination=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil) else { throw NSError(domain:"VitrineIcon",code:3) }
    CGImageDestinationAddImage(destination,image,nil)
    guard CGImageDestinationFinalize(destination) else { throw NSError(domain:"VitrineIcon",code:4) }
}
let folder=URL(fileURLWithPath:CommandLine.arguments.count>1 ? CommandLine.arguments[1] : "icons",isDirectory:true)
try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
let designs:[(String,Int)]=[
    ("Spotify_Lunar_Bear",8),("Spotify_Arctic_Bunny",10),("Spotify_Cosmic_Cat",11),
    ("Spotify_Pikachu_Thunder",12),("Spotify_Hello_Kitty_Bow",13),("Spotify_Stitch_Surf",14),
    ("Spotify_Kirby_Star",15),("Spotify_SpiderMan_Web",16),("Spotify_Doraemon",17)
]
for (name,style) in designs { try render(name,style,to:folder) }
print("Rendered \(designs.count) installable Vitrine alternate icons at 1024x1024.")
