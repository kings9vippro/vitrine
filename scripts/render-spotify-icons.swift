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
    guard let image=c.makeImage() else { throw NSError(domain:"VitrineIcon",code:2) }
    let url=folder.appendingPathComponent(name+".png")
    guard let destination=CGImageDestinationCreateWithURL(url as CFURL,UTType.png.identifier as CFString,1,nil) else { throw NSError(domain:"VitrineIcon",code:3) }
    CGImageDestinationAddImage(destination,image,nil)
    guard CGImageDestinationFinalize(destination) else { throw NSError(domain:"VitrineIcon",code:4) }
}
let folder=URL(fileURLWithPath:CommandLine.arguments.count>1 ? CommandLine.arguments[1] : "icons",isDirectory:true)
try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
let designs:[(String,Int)]=[
    ("Spotify_Obsidian_Gold",0),("Spotify_Prism",1),("Spotify_Vinyl_Nocturne",2),
    ("Spotify_Cyber_Jade",3),("Spotify_Solar_Flare",4),("Spotify_Deep_Ocean",5),
    ("Spotify_Rose_Chrome",6),("Spotify_Pixel_Studio",7)
]
for (name,style) in designs { try render(name,style,to:folder) }
print("Rendered \(designs.count) installable Vitrine alternate icons at 1024x1024.")
