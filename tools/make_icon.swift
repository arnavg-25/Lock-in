// Renders the 1024 px app icon: the vault wheel from the Home screen,
// flattened for icon sizes. Run: swift tools/make_icon.swift
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 1024.0
let c = CGPoint(x: size / 2, y: size / 2)

func rgb(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}

// Palette (DESIGN.md)
let vaultBlack: UInt32 = 0x121416
let bottleGreen: UInt32 = 0x1E3A2F
let bottleDeep: UInt32 = 0x18302A
let steel: UInt32 = 0x5B636B
let steelLight: UInt32 = 0xBFC4C8
let verdigris: UInt32 = 0x7FBFAE
let verdigrisDeep: UInt32 = 0x356A5D
let paper: UInt32 = 0xEFE6D2

let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
                    bytesPerRow: 0, space: space,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

func circle(_ r: Double, _ color: CGColor) {
    ctx.setFillColor(color)
    ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
}
func ring(_ r: Double, _ w: Double, _ color: CGColor) {
    ctx.setStrokeColor(color)
    ctx.setLineWidth(w)
    ctx.strokeEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
}
func point(_ angle: Double, _ r: Double) -> CGPoint {
    CGPoint(x: c.x + cos(angle) * r, y: c.y + sin(angle) * r)
}

// Ground: vault black with a faint lift toward the top.
ctx.setFillColor(rgb(vaultBlack))
ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
let lift = CGGradient(colorsSpace: space,
                      colors: [rgb(0x24282B), rgb(vaultBlack)] as CFArray,
                      locations: [0, 1])!
ctx.drawRadialGradient(lift, startCenter: CGPoint(x: c.x, y: size * 0.62), startRadius: 0,
                       endCenter: CGPoint(x: c.x, y: size * 0.62), endRadius: size * 0.7,
                       options: [])

// Door: steel bezel with rivets.
circle(430, rgb(0x2A2F33))
ring(430, 10, rgb(steel))
for i in 0..<24 {
    let p = point(Double(i) / 24 * 2 * .pi, 402)
    ctx.setFillColor(rgb(steel))
    ctx.fillEllipse(in: CGRect(x: p.x - 9, y: p.y - 9, width: 18, height: 18))
}
// Dial face.
circle(372, rgb(steelLight))
circle(362, rgb(bottleGreen))
// Tick ring.
for i in 0..<60 {
    let a = Double(i) / 60 * 2 * .pi
    let long = i % 5 == 0
    ctx.setStrokeColor(rgb(long ? paper : steel))
    ctx.setLineWidth(long ? 14 : 6)
    ctx.setLineCap(.butt)
    ctx.move(to: point(a, long ? 300 : 318))
    ctx.addLine(to: point(a, 340))
    ctx.strokePath()
}
circle(282, rgb(bottleDeep))
ring(282, 6, rgb(verdigrisDeep))

// Wheel: rim, five spokes, knob ends, hub.
ring(212, 34, rgb(verdigris))
ctx.setStrokeColor(rgb(verdigris))
ctx.setLineWidth(38)
ctx.setLineCap(.round)
for i in 0..<5 {
    let a = Double.pi / 2 + Double(i) / 5 * 2 * .pi
    ctx.move(to: c)
    ctx.addLine(to: point(a, 250))
    ctx.strokePath()
}
for i in 0..<5 {
    let a = Double.pi / 2 + Double(i) / 5 * 2 * .pi
    let p = point(a, 250)
    ctx.setFillColor(rgb(verdigris))
    ctx.fillEllipse(in: CGRect(x: p.x - 36, y: p.y - 36, width: 72, height: 72))
    ctx.setFillColor(rgb(verdigrisDeep))
    ctx.fillEllipse(in: CGRect(x: p.x - 14, y: p.y - 14, width: 28, height: 28))
}
circle(92, rgb(verdigris))
circle(62, rgb(vaultBlack))
ctx.setFillColor(rgb(paper))
ctx.fill(CGRect(x: c.x - 10, y: c.y - 36, width: 20, height: 72))

let out = URL(fileURLWithPath: CommandLine.arguments.count > 1
              ? CommandLine.arguments[1]
              : "Deadbolt/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
let dest = CGImageDestinationCreateWithURL(out as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
CGImageDestinationFinalize(dest)
print("wrote \(out.path)")
