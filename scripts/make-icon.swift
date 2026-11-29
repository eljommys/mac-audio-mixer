// Dibuja el icono de la app y lo guarda como PNG de 1024 px.
// Uso: swift scripts/make-icon.swift salida.png
import AppKit

let size: CGFloat = 1024
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let context = NSGraphicsContext.current!.cgContext

// Fondo: el «squircle» de los iconos de macOS, con margen alrededor.
let inset: CGFloat = 100
let body = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

context.saveGState()
context.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: NSColor.black.withAlphaComponent(0.28).cgColor)
NSColor.black.setFill()
shape.fill()
context.restoreGState()

context.saveGState()
shape.addClip()
let gradient = NSGradient(colors: [
    NSColor(calibratedRed: 0.20, green: 0.16, blue: 0.42, alpha: 1),
    NSColor(calibratedRed: 0.36, green: 0.27, blue: 0.86, alpha: 1),
    NSColor(calibratedRed: 0.26, green: 0.62, blue: 0.96, alpha: 1),
])!
gradient.draw(in: body, angle: 65)
// Brillo suave arriba.
NSGradient(colors: [NSColor.white.withAlphaComponent(0.22), NSColor.white.withAlphaComponent(0)])!
    .draw(in: CGRect(x: body.minX, y: body.midY, width: body.width, height: body.height / 2), angle: 270)
context.restoreGState()

// Tres deslizadores verticales a distinta altura.
let positions: [CGFloat] = [0.70, 0.36, 0.56]
let trackWidth: CGFloat = 46
let trackHeight: CGFloat = 470
let spacing: CGFloat = 176
let knob: CGFloat = 128
let startX = size / 2 - spacing
let trackY = (size - trackHeight) / 2

for (index, position) in positions.enumerated() {
    let x = startX + CGFloat(index) * spacing
    let track = CGRect(x: x - trackWidth / 2, y: trackY, width: trackWidth, height: trackHeight)
    NSColor.white.withAlphaComponent(0.28).setFill()
    NSBezierPath(roundedRect: track, xRadius: trackWidth / 2, yRadius: trackWidth / 2).fill()

    let knobY = trackY + trackHeight * position
    let filled = CGRect(x: track.minX, y: trackY, width: trackWidth, height: knobY - trackY)
    NSColor.white.withAlphaComponent(0.92).setFill()
    NSBezierPath(roundedRect: filled, xRadius: trackWidth / 2, yRadius: trackWidth / 2).fill()

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: NSColor.black.withAlphaComponent(0.30).cgColor)
    NSColor.white.setFill()
    NSBezierPath(ovalIn: CGRect(x: x - knob / 2, y: knobY - knob / 2, width: knob, height: knob)).fill()
    context.restoreGState()
}

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output))
