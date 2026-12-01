// Dibuja el icono de la app (blanco y negro) y lo guarda como PNG de 1024 px.
// Uso: swift scripts/make-icon.swift salida.png [--flat]
//   --flat  sin margen ni sombra: el cuadrado completo, para usos fuera de macOS (web, redes).
import AppKit

let arguments = CommandLine.arguments
let output = arguments.count > 1 ? arguments[1] : "icon.png"
let flat = arguments.contains("--flat")
let size: CGFloat = 1024

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let context = NSGraphicsContext.current!.cgContext

func gray(_ white: CGFloat, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(calibratedWhite: white, alpha: alpha)
}

// Forma: el «squircle» de los iconos de macOS (824 px dentro de 1024, con sombra).
let inset: CGFloat = flat ? 0 : 100
let body = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let radius = flat ? 0 : body.width * 0.225
let shape = NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius)

if !flat {
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -10), blur: 24, color: gray(0, 0.35).cgColor)
    gray(0).setFill()
    shape.fill()
    context.restoreGState()
}

// Fondo negro con un degradado muy sutil y un filo de luz arriba.
context.saveGState()
shape.addClip()
NSGradient(colors: [gray(0.17), gray(0.04)])!.draw(in: body, angle: 270)
NSGradient(colors: [gray(1, 0.10), gray(1, 0)])!
    .draw(in: CGRect(x: body.minX, y: body.maxY - body.height * 0.45, width: body.width, height: body.height * 0.45), angle: 270)
context.restoreGState()
if !flat {
    gray(1, 0.14).setStroke()
    let rim = NSBezierPath(roundedRect: body.insetBy(dx: 1.5, dy: 1.5), xRadius: radius - 1.5, yRadius: radius - 1.5)
    rim.lineWidth = 3
    rim.stroke()
}

// Tres deslizadores verticales a distinta altura: la parte llena en blanco, el resto en gris.
let scale = body.width / 824
let positions: [CGFloat] = [0.68, 0.34, 0.54]
let trackWidth = 40 * scale
let trackHeight = 452 * scale
let spacing = 170 * scale
let knob = 116 * scale
let centerX = body.midX
let trackY = body.midY - trackHeight / 2

for (index, position) in positions.enumerated() {
    let x = centerX + CGFloat(index - 1) * spacing
    let track = CGRect(x: x - trackWidth / 2, y: trackY, width: trackWidth, height: trackHeight)
    gray(1, 0.18).setFill()
    NSBezierPath(roundedRect: track, xRadius: trackWidth / 2, yRadius: trackWidth / 2).fill()

    let knobY = trackY + trackHeight * position
    let filled = CGRect(x: track.minX, y: trackY, width: trackWidth, height: knobY - trackY)
    gray(1, 0.92).setFill()
    NSBezierPath(roundedRect: filled, xRadius: trackWidth / 2, yRadius: trackWidth / 2).fill()

    // Mando: círculo blanco con un aro negro, que lo separa de la barra.
    let knobRect = CGRect(x: x - knob / 2, y: knobY - knob / 2, width: knob, height: knob)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -6 * scale), blur: 16 * scale, color: gray(0, 0.55).cgColor)
    gray(1).setFill()
    NSBezierPath(ovalIn: knobRect).fill()
    context.restoreGState()
    gray(0.06).setStroke()
    let ring = NSBezierPath(ovalIn: knobRect.insetBy(dx: knob * 0.30, dy: knob * 0.30))
    ring.lineWidth = 10 * scale
    ring.stroke()
}

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output))
