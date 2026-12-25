#!/usr/bin/swift
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icons"

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(red: r, green: g, blue: b, alpha: a)
}
func rounded(_ c: CGContext, _ rect: CGRect, _ radius: CGFloat, _ fill: CGColor) {
    c.setFillColor(fill)
    c.addPath(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil))
    c.fillPath()
}
func gradient(_ c: CGContext, _ rect: CGRect, _ colors: [CGColor], _ start: CGPoint, _ end: CGPoint) {
    guard let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil) else { return }
    c.saveGState()
    c.addPath(CGPath(roundedRect: rect, cornerWidth: 250, cornerHeight: 250, transform: nil))
    c.clip()
    c.drawLinearGradient(g, start: start, end: end, options: [])
    c.restoreGState()
}
func spotifyMark(_ c: CGContext, center: CGPoint, radius: CGFloat, ink: CGColor, scale: CGFloat = 1) {
    c.saveGState()
    c.setStrokeColor(ink)
    c.setLineCap(.round)
    let specs: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
        (0.61, 0.34, 0.76, 0.105),
        (0.49, 0.27, 0.64, 0.085),
        (0.37, 0.20, 0.49, 0.070)
    ]
    for (i, spec) in specs.enumerated() {
        let y = center.y + (spec.0 - 0.5) * radius * scale
        let left = center.x - spec.1 * radius * scale
        let right = center.x + spec.1 * radius * scale
        let path = CGMutablePath()
        path.move(to: CGPoint(x: left, y: y))
        path.addQuadCurve(to: CGPoint(x: right, y: y), control: CGPoint(x: center.x, y: y - spec.2 * radius * scale))
        c.addPath(path)
        c.setLineWidth(spec.3 * radius * scale)
        c.strokePath()
    }
    c.restoreGState()
}
func render(_ name: String, _ style: Int) throws {
    let space = CGColorSpaceCreateDeviceRGB()
    guard let c = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else {
        throw NSError(domain: "VitrineIcon", code: 1)
    }
    c.translateBy(x: 0, y: CGFloat(size))
    c.scaleBy(x: 1, y: -1)
    let bounds = CGRect(x: 0, y: 0, width: size, height: size)
    rounded(c, bounds, 220, color(0.015, 0.018, 0.022))
    let center = CGPoint(x: 512, y: 512)
    let disc = CGRect(x: 145, y: 145, width: 734, height: 734)

    switch style {
    case 0: // 20th anniversary: emerald metallic disc
        gradient(c, disc, [color(0.015,0.10,0.055), color(0.03,0.68,0.31), color(0.02,0.22,0.11)], CGPoint(x:200,y:180), CGPoint(x:830,y:850))
        c.setStrokeColor(color(0.48,1,0.70,0.8)); c.setLineWidth(9); c.strokeEllipse(in: disc.insetBy(dx: 28, dy: 28))
        for i in 0..<36 {
            let a = CGFloat(i) * .pi / 18
            c.setStrokeColor(color(0.30,0.95,0.58,0.28)); c.setLineWidth(4)
            c.move(to: center); c.addLine(to: CGPoint(x:512+340*cos(a), y:512+340*sin(a))); c.strokePath()
        }
        spotifyMark(c, center: center, radius: 330, ink: color(0.005,0.025,0.012))
    case 1: // liquid glass
        gradient(c, bounds, [color(0.015,0.07,0.12), color(0.02,0.35,0.44), color(0.04,0.12,0.30)], CGPoint(x:0,y:0), CGPoint(x:1024,y:1024))
        c.setShadow(offset: CGSize(width:0,height:12), blur:45, color:color(0.05,0.85,1,0.8))
        c.setFillColor(color(0.20,0.83,0.91,0.78)); c.fillEllipse(in: disc)
        c.setShadow(offset: .zero, blur:0, color:nil)
        c.setStrokeColor(color(0.88,1,1,0.9)); c.setLineWidth(16); c.strokeEllipse(in: disc.insetBy(dx:8,dy:8))
        spotifyMark(c, center:center, radius:320, ink:color(0.0,0.10,0.12))
    case 2: // neon pulse
        for (r, col, w) in [(440,color(0.88,0.12,1,0.8),22),(390,color(0.18,0.72,1,0.7),12),(340,color(0.75,0.18,1,0.5),8)] as [(CGFloat,CGColor,CGFloat)] {
            c.setStrokeColor(col); c.setLineWidth(w); c.strokeEllipse(in:CGRect(x:512-r,y:512-r,width:r*2,height:r*2))
        }
        c.setFillColor(color(0.025,0.035,0.075)); c.fillEllipse(in:disc)
        spotifyMark(c, center:center, radius:320, ink:color(0.95,0.28,1))
    case 3: // carbon black
        for y in stride(from: 24, to: 1000, by: 28) {
            for x in stride(from: 24, to: 1000, by: 28) {
                c.setFillColor(((x+y)/28)%2 == 0 ? color(0.08,0.09,0.11) : color(0.035,0.04,0.05))
                c.fill(CGRect(x:x,y:y,width:13,height:13))
            }
        }
        c.setFillColor(color(0.008,0.012,0.016)); c.fillEllipse(in:disc)
        c.setStrokeColor(color(0.24,0.29,0.32)); c.setLineWidth(12); c.strokeEllipse(in:disc)
        spotifyMark(c, center:center, radius:320, ink:color(0.11,0.88,0.39))
    case 4: // aurora
        gradient(c, bounds, [color(0.01,0.035,0.10),color(0.0,0.42,0.55),color(0.12,0.08,0.36),color(0.01,0.035,0.10)], CGPoint(x:0,y:0), CGPoint(x:1024,y:1024))
        c.setStrokeColor(color(0.25,0.85,1,0.9)); c.setLineWidth(10); c.strokeEllipse(in:disc.insetBy(dx:12,dy:12))
        c.setFillColor(color(0.015,0.07,0.12,0.88)); c.fillEllipse(in:disc)
        spotifyMark(c, center:center, radius:320, ink:color(0.24,1,0.58))
    default: // retro pixel
        c.setFillColor(color(0.015,0.09,0.025)); c.fill(CGRect(x:145,y:145,width:734,height:734))
        c.setStrokeColor(color(0.12,0.95,0.27)); c.setLineWidth(18); c.stroke(CGRect(x:175,y:175,width:674,height:674))
        for row in 0..<3 {
            let y = CGFloat(360 + row*100)
            let start = CGFloat(285 + row*28), end = CGFloat(740 - row*28)
            for x in stride(from:start, through:end, by:42) {
                c.setFillColor(color(0.15,0.95,0.28)); c.fill(CGRect(x:x,y:y,width:26,height:26))
            }
        }
    }
    guard let image = c.makeImage() else { throw NSError(domain:"VitrineIcon", code:2) }
    let url = URL(fileURLWithPath: output).appendingPathComponent(name + ".png")
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        throw NSError(domain:"VitrineIcon", code:3)
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw NSError(domain:"VitrineIcon", code:4) }
}
try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
try render("Spotify_20th_Anniversary", 0)
try render("Spotify_Liquid_Glass", 1)
try render("Spotify_Neon_Pulse", 2)
try render("Spotify_Carbon_Black", 3)
try render("Spotify_Aurora", 4)
try render("Spotify_Retro_Pixel", 5)
print("Rendered 6 Spotify-style alternate icons into \(output)")
