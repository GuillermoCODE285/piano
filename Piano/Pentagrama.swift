import CoreText
import SwiftUI

/// Simbolos musicales de la fuente Bravura (SMuFL, licencia SIL OFL).
enum Bravura {
    static let sostenido: UniChar = 0xE262
    static let redonda: UniChar = 0xE0A2

    private static let fuente: CTFont? = {
        guard let url = Bundle.main.url(forResource: "Bravura", withExtension: "otf"),
              let proveedor = CGDataProvider(url: url as CFURL),
              let grafica = CGFont(proveedor) else { return nil }
        return CTFontCreateWithGraphicsFont(grafica, 100, nil, nil)
    }()

    private static var cache: [UniChar: CGPath] = [:]

    private static func camino(_ caracter: UniChar) -> CGPath? {
        if let guardado = cache[caracter] { return guardado }
        guard let fuente else { return nil }
        var letra = caracter
        var glifo = CGGlyph()
        guard CTFontGetGlyphsForCharacters(fuente, &letra, &glifo, 1),
              let camino = CTFontCreatePathForGlyph(fuente, glifo, nil) else { return nil }
        cache[caracter] = camino
        return camino
    }

    /// Forma del simbolo con su origen (linea base, borde izquierdo) en `punto`.
    /// En SMuFL un cuerpo de letra equivale a 4 espacios del pentagrama.
    static func forma(_ caracter: UniChar, en punto: CGPoint, espacio: CGFloat) -> Path? {
        guard let camino = camino(caracter) else { return nil }
        let escala = 4 * espacio / 100
        let transformacion = CGAffineTransform(translationX: punto.x, y: punto.y)
            .scaledBy(x: escala, y: -escala)
        return Path(camino).applying(transformacion)
    }
}

/// Pentagrama con una clave y una o varias notas (redondas) a la vez.
struct PentagramaView: View {
    let clave: Clave
    let notas: [Int]
    var color: Color = .white

    private let colorLineas = Color.white.opacity(0.55)

    var body: some View {
        Canvas { ctx, size in
            // Espacio entre lineas: cabe la clave de sol y hasta dos lineas adicionales arriba y abajo
            let s = min(size.height / 9.5, size.width / 16)
            let abajo = size.height / 2 + 2 * s              // y de la linea de abajo
            let grosor = max(1, s * 0.12)

            var lineas = Path()
            for i in 0..<5 {
                let y = abajo - CGFloat(i) * s
                lineas.move(to: CGPoint(x: 0, y: y))
                lineas.addLine(to: CGPoint(x: size.width, y: y))
            }
            ctx.stroke(lineas, with: .color(colorLineas), lineWidth: grosor)

            let origenClave = CGPoint(x: s * 0.6, y: abajo - CGFloat(clave.lineaDelGlifo) * s)
            if let simbolo = Bravura.forma(clave.glifo, en: origenClave, espacio: s) {
                ctx.fill(simbolo, with: .color(color))
            }

            let ancho = 1.69 * s
            let x = size.width * 0.6 - ancho / 2

            for nota in notas {
                let p = Notas.diatonico(nota) - clave.lineaInferior   // medios espacios desde la linea de abajo
                let y = abajo - CGFloat(p) * s / 2

                var adicionales = Path()
                if p <= -2 {
                    for q in stride(from: -2, through: p, by: -2) {
                        let yq = abajo - CGFloat(q) * s / 2
                        adicionales.move(to: CGPoint(x: x - s * 0.45, y: yq))
                        adicionales.addLine(to: CGPoint(x: x + ancho + s * 0.45, y: yq))
                    }
                }
                if p >= 10 {
                    for q in stride(from: 10, through: p, by: 2) {
                        let yq = abajo - CGFloat(q) * s / 2
                        adicionales.move(to: CGPoint(x: x - s * 0.45, y: yq))
                        adicionales.addLine(to: CGPoint(x: x + ancho + s * 0.45, y: yq))
                    }
                }
                ctx.stroke(adicionales, with: .color(colorLineas), lineWidth: grosor * 1.4)

                if Notas.esNegra(nota),
                   let sostenido = Bravura.forma(Bravura.sostenido, en: CGPoint(x: x - s * 1.4, y: y), espacio: s) {
                    ctx.fill(sostenido, with: .color(color))
                }

                if let cabeza = Bravura.forma(Bravura.redonda, en: CGPoint(x: x, y: y), espacio: s) {
                    ctx.fill(cabeza, with: .color(color))
                } else {
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: y - s / 2, width: ancho, height: s)), with: .color(color))
                }
            }
        }
    }
}
