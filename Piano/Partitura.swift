import CoreText
import SwiftUI

/// Simbolos musicales de la fuente Bravura (SMuFL, licencia SIL OFL).
enum Bravura {
    static let sostenido: UniChar = 0xE262
    static let bemol: UniChar = 0xE260
    static let becuadro: UniChar = 0xE261
    static let puntillo: UniChar = 0xE1E7
    static let cabezaNegra: UniChar = 0xE0A4
    static let cabezaBlanca: UniChar = 0xE0A3
    static let cabezaRedonda: UniChar = 0xE0A2
    static let banderaArriba: UniChar = 0xE240
    static let banderaAbajo: UniChar = 0xE241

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

/// Una nota (o acorde, o silencio) con su duracion en pulsos (negra = 1).
struct Figura {
    var notas: [Int]       // vacio = silencio
    var pulsos: Double
    var dedo: Int? = nil
}

/// Lo que se dibuja: una o dos manos en pentagrama simple o doble.
struct Partitura {
    var derecha: [Figura] = []
    var izquierda: [Figura] = []
    var compas = 4
    var mostrarCompas = true
    var armadura = 0          // -1 = un bemol (Fa mayor), +1 = un sostenido (Sol mayor)
    var bemoles = false       // escribir las negras como bemoles
    var clave: Clave? = nil   // fuerza una sola clave
    var doble: Bool? = nil    // fuerza (o quita) el pentagrama doble

    /// Identificador de cada figura para colorearla: derecha = indice, izquierda = 1000 + indice.
    static let baseIzquierda = 1000

    /// Una sola nota o acorde de redondas, sin compas (para los ejercicios de una nota).
    static func nota(_ notas: [Int], clave: Clave, bemoles: Bool = false, armadura: Int = 0, doble: Bool = false) -> Partitura {
        let figura = Figura(notas: notas, pulsos: 4)
        if doble {
            let arriba = notas.filter { $0 >= 60 }
            let abajo = notas.filter { $0 < 60 }
            return Partitura(derecha: arriba.isEmpty ? [] : [Figura(notas: arriba, pulsos: 4)],
                             izquierda: abajo.isEmpty ? [] : [Figura(notas: abajo, pulsos: 4)],
                             mostrarCompas: false, armadura: armadura, bemoles: bemoles, doble: true)
        }
        return Partitura(derecha: notas.isEmpty ? [] : [figura], mostrarCompas: false,
                         armadura: armadura, bemoles: bemoles, clave: clave)
    }

    /// Varias notas seguidas (redondas, sin compas): para comparar dos notas.
    static func melodia(_ notas: [Int], clave: Clave, bemoles: Bool = false) -> Partitura {
        Partitura(derecha: notas.map { Figura(notas: [$0], pulsos: 4) }, mostrarCompas: false,
                  bemoles: bemoles, clave: clave)
    }
}

struct PartituraView: View {
    let partitura: Partitura
    var colores: [Int: Color] = [:]
    /// Pulso que tiene que verse (elige el trozo de partitura si no cabe entera).
    var actual: Double = 0

    var body: some View {
        Canvas { ctx, size in
            dibujar(&ctx, size)
        }
    }

    private struct Pentagrama {
        let clave: Clave
        let figuras: [Figura]
        let base: Int
        let abajo: CGFloat     // y de la linea de abajo
        let deArriba: Bool     // dedos encima (true) o debajo
    }

    private func dibujar(_ ctx: inout GraphicsContext, _ size: CGSize) {
        let p = partitura
        let hayDerecha = !p.derecha.isEmpty
        let hayIzquierda = !p.izquierda.isEmpty
        let doble = p.doble ?? (hayDerecha && hayIzquierda)

        // Tamano: espacio entre lineas
        let s: CGFloat = doble ? min(size.height / 19, size.width / 20) : min(size.height / 9.5, size.width / 16)
        let colorLineas = Color.white.opacity(0.55)
        let grosor = max(1, s * 0.12)

        var pentagramas: [Pentagrama] = []
        if doble {
            let arriba = (size.height - 13 * s) / 2 + 4 * s
            pentagramas = [
                Pentagrama(clave: .sol, figuras: p.derecha, base: 0, abajo: arriba, deArriba: true),
                Pentagrama(clave: .fa, figuras: p.izquierda, base: Partitura.baseIzquierda, abajo: arriba + 9 * s, deArriba: false),
            ]
        } else {
            let clave = p.clave ?? (hayDerecha || !hayIzquierda ? .sol : .fa)
            pentagramas = [Pentagrama(clave: clave, figuras: hayDerecha ? p.derecha : p.izquierda,
                                      base: hayDerecha ? 0 : Partitura.baseIzquierda,
                                      abajo: size.height / 2 + 2 * s, deArriba: clave == .sol)]
        }

        // Columnas: clave, armadura, compas y despues las notas
        let margen = s * 0.4
        let xClave = margen + s * 0.5
        let xArmadura = xClave + s * 3.2
        let xCompas = xArmadura + CGFloat(abs(p.armadura)) * s * 1.2 + (p.armadura != 0 ? s * 0.3 : 0)
        let xInicio = xCompas + (p.mostrarCompas ? s * 2.6 : s * 0.4)
        let xFin = size.width - margen

        let total = max(pentagramas.map { $0.figuras.reduce(0) { $0 + $1.pulsos } }.max() ?? 0, 0.001)
        let unaFigura = pentagramas.allSatisfy { $0.figuras.count <= 1 }

        // Que trozo se ve (sistemas de varios compases si no cabe todo)
        var desde = 0.0
        var hasta = total
        var anchoPulso: CGFloat
        let disponible = max(xFin - xInicio, 1)
        if p.mostrarCompas {
            let pulsosCompas = Double(p.compas)
            let conCorcheas = pentagramas.contains { $0.figuras.contains { $0.pulsos < 1 } }
            let minimo = s * (conCorcheas ? 4.4 : 3.2)
            let compases = max(1, Int(ceil(total / pulsosCompas - 0.001)))
            let caben = max(1, min(compases, Int(disponible / (minimo * CGFloat(pulsosCompas)))))
            let sistema = Double(caben) * pulsosCompas
            let indice = floor(max(actual, 0) / sistema)
            desde = indice * sistema
            hasta = min(total, desde + sistema)
            anchoPulso = disponible / CGFloat(sistema)
        } else {
            anchoPulso = min(disponible / CGFloat(total), s * 2.2)
        }
        func xDe(_ pulso: Double) -> CGFloat { xInicio + CGFloat(pulso - desde) * anchoPulso }

        // Lineas de los pentagramas
        var lineas = Path()
        for penta in pentagramas {
            for i in 0..<5 {
                let y = penta.abajo - CGFloat(i) * s
                lineas.move(to: CGPoint(x: margen, y: y))
                lineas.addLine(to: CGPoint(x: xFin, y: y))
            }
        }
        if doble, let primero = pentagramas.first, let ultimo = pentagramas.last {
            lineas.move(to: CGPoint(x: margen, y: primero.abajo - 4 * s))
            lineas.addLine(to: CGPoint(x: margen, y: ultimo.abajo))
        }

        // Barras de compas
        if p.mostrarCompas {
            var pulso = desde + Double(p.compas)
            while pulso <= hasta + 0.001 {
                let x = pulso >= total - 0.001 ? xFin : xDe(pulso) - s * 0.2
                lineas.move(to: CGPoint(x: x, y: pentagramas.first!.abajo - 4 * s))
                lineas.addLine(to: CGPoint(x: x, y: pentagramas.last!.abajo))
                pulso += Double(p.compas)
            }
        }
        ctx.stroke(lineas, with: .color(colorLineas), lineWidth: grosor)

        for penta in pentagramas {
            let abajo = penta.abajo
            func y(_ posicion: Int) -> CGFloat { abajo - CGFloat(posicion) * s / 2 }

            relleno(&ctx, penta.clave.glifo, CGPoint(x: xClave, y: abajo - CGFloat(penta.clave.lineaDelGlifo) * s), s, .white)

            if p.armadura != 0 {
                let notaArmadura: Int
                if p.armadura < 0 { notaArmadura = penta.clave == .sol ? 71 : 47 } else { notaArmadura = penta.clave == .sol ? 77 : 53 }
                let posicion = Notas.diatonico(notaArmadura) - penta.clave.lineaInferior
                relleno(&ctx, p.armadura < 0 ? Bravura.bemol : Bravura.sostenido,
                        CGPoint(x: xArmadura, y: y(posicion)), s, .white)
            }

            if p.mostrarCompas {
                relleno(&ctx, UniChar(0xE080 + p.compas), CGPoint(x: xCompas, y: abajo - 3 * s), s, .white)
                relleno(&ctx, UniChar(0xE084), CGPoint(x: xCompas, y: abajo - s), s, .white)
            }

            var pulso = 0.0
            for (i, figura) in penta.figuras.enumerated() {
                defer { pulso += figura.pulsos }
                guard pulso >= desde - 0.001, pulso < hasta - 0.001 else { continue }
                let color = colores[penta.base + i] ?? .white
                let x = unaFigura && !p.mostrarCompas ? size.width * 0.58 - s : xDe(pulso) + s * 0.5

                if figura.notas.isEmpty {
                    dibujarSilencio(&ctx, figura.pulsos, compas: p.compas, x: x, abajo: abajo, s: s, color: color)
                } else {
                    dibujarNotas(&ctx, figura, penta: penta, x: x, s: s, color: color, colorLineas: colorLineas, grosor: grosor)
                }
            }
        }
    }

    private func relleno(_ ctx: inout GraphicsContext, _ glifo: UniChar, _ punto: CGPoint, _ s: CGFloat, _ color: Color) {
        if let forma = Bravura.forma(glifo, en: punto, espacio: s) {
            ctx.fill(forma, with: .color(color))
        }
    }

    private func dibujarSilencio(_ ctx: inout GraphicsContext, _ pulsos: Double, compas: Int, x: CGFloat,
                                 abajo: CGFloat, s: CGFloat, color: Color) {
        let medio = abajo - 2 * s
        if pulsos >= Double(compas) || pulsos >= 4 {
            relleno(&ctx, 0xE4E3, CGPoint(x: x, y: abajo - 3 * s), s, color)          // redonda: cuelga de la 4.a linea
        } else if pulsos >= 2 {
            relleno(&ctx, 0xE4E4, CGPoint(x: x, y: medio), s, color)                   // blanca: sobre la 3.a linea
            if pulsos >= 3 { relleno(&ctx, Bravura.puntillo, CGPoint(x: x + s * 1.5, y: medio - s / 2), s, color) }
        } else if pulsos >= 1 {
            relleno(&ctx, 0xE4E5, CGPoint(x: x, y: medio), s, color)
            if pulsos >= 1.5 { relleno(&ctx, Bravura.puntillo, CGPoint(x: x + s * 1.4, y: medio - s / 2), s, color) }
        } else {
            relleno(&ctx, 0xE4E6, CGPoint(x: x, y: medio), s, color)
        }
    }

    private func dibujarNotas(_ ctx: inout GraphicsContext, _ figura: Figura, penta: Pentagrama, x: CGFloat,
                              s: CGFloat, color: Color, colorLineas: Color, grosor: CGFloat) {
        let p = partitura
        let abajo = penta.abajo
        func y(_ posicion: Int) -> CGFloat { abajo - CGFloat(posicion) * s / 2 }

        let escritas = figura.notas.map { Notas.ortografia($0, bemol: p.bemoles) }
            .map { (posicion: $0.diatonico - penta.clave.lineaInferior, alteracion: $0.alteracion, letra: $0.diatonico % 7) }
            .sorted { $0.posicion < $1.posicion }
        guard let baja = escritas.first, let alta = escritas.last else { return }

        let pulsos = figura.pulsos
        let redonda = pulsos >= 4
        let hueca = pulsos >= 2
        let conPuntillo = [3.0, 1.5, 0.75].contains(pulsos)
        let corchea = pulsos < 1
        let cabeza = redonda ? Bravura.cabezaRedonda : (hueca ? Bravura.cabezaBlanca : Bravura.cabezaNegra)
        let anchoCabeza = s * (redonda ? 1.69 : 1.18)
        let media = Double(escritas.map { $0.posicion }.reduce(0, +)) / Double(escritas.count)
        let plicaAbajo = media >= 4

        // Lineas adicionales
        var adicionales = Path()
        if baja.posicion <= -2 {
            for q in stride(from: -2, through: baja.posicion, by: -2) {
                adicionales.move(to: CGPoint(x: x - s * 0.45, y: y(q)))
                adicionales.addLine(to: CGPoint(x: x + anchoCabeza + s * 0.45, y: y(q)))
            }
        }
        if alta.posicion >= 10 {
            for q in stride(from: 10, through: alta.posicion, by: 2) {
                adicionales.move(to: CGPoint(x: x - s * 0.45, y: y(q)))
                adicionales.addLine(to: CGPoint(x: x + anchoCabeza + s * 0.45, y: y(q)))
            }
        }
        ctx.stroke(adicionales, with: .color(colorLineas), lineWidth: grosor * 1.4)

        // Cabezas (las segundas se desplazan para no chocar) y alteraciones
        var anterior: Int? = nil
        var desplazadaAnterior = false
        for nota in escritas {
            var xc = x
            if let previa = anterior, nota.posicion - previa == 1, !desplazadaAnterior {
                xc = plicaAbajo ? x - anchoCabeza : x + anchoCabeza
                desplazadaAnterior = true
            } else {
                desplazadaAnterior = false
            }
            anterior = nota.posicion
            relleno(&ctx, cabeza, CGPoint(x: xc, y: y(nota.posicion)), s, color)

            let deArmadura: Int
            if p.armadura < 0 && nota.letra == 6 { deArmadura = -1 } else if p.armadura > 0 && nota.letra == 3 { deArmadura = 1 } else { deArmadura = 0 }
            if nota.alteracion != deArmadura {
                let glifo = nota.alteracion == 0 ? Bravura.becuadro : (nota.alteracion > 0 ? Bravura.sostenido : Bravura.bemol)
                relleno(&ctx, glifo, CGPoint(x: x - s * 1.5, y: y(nota.posicion)), s, color)
            }
            if conPuntillo {
                let yp = y(nota.posicion) - (nota.posicion % 2 == 0 ? s / 2 : 0)
                relleno(&ctx, Bravura.puntillo, CGPoint(x: x + anchoCabeza + s * 0.35, y: yp), s, color)
            }
        }

        // Plica y bandera
        if !redonda {
            let grosorPlica = s * 0.12
            var plica = Path()
            if plicaAbajo {
                let xp = x + grosorPlica / 2
                let fin = y(baja.posicion) + 3.5 * s
                plica.move(to: CGPoint(x: xp, y: y(alta.posicion)))
                plica.addLine(to: CGPoint(x: xp, y: fin))
                ctx.stroke(plica, with: .color(color), lineWidth: grosorPlica)
                if corchea { relleno(&ctx, Bravura.banderaAbajo, CGPoint(x: x, y: fin), s, color) }
            } else {
                let xp = x + anchoCabeza - grosorPlica / 2
                let fin = y(alta.posicion) - 3.5 * s
                plica.move(to: CGPoint(x: xp, y: y(baja.posicion)))
                plica.addLine(to: CGPoint(x: xp, y: fin))
                ctx.stroke(plica, with: .color(color), lineWidth: grosorPlica)
                if corchea { relleno(&ctx, Bravura.banderaArriba, CGPoint(x: xp - grosorPlica / 2, y: fin), s, color) }
            }
        }

        // Dedo
        if let dedo = figura.dedo {
            let yDedo: CGFloat
            if penta.deArriba {
                let tope = min(abajo - 4 * s, y(alta.posicion) - (plicaAbajo || redonda ? 1 : 4) * s)
                yDedo = tope - s * 1.1
            } else {
                let suelo = max(abajo, y(baja.posicion) + (plicaAbajo ? 4 : 1) * s)
                yDedo = suelo + s * 1.1
            }
            ctx.draw(Text("\(dedo)").font(.system(size: s * 1.25, weight: .semibold)).foregroundColor(color.opacity(0.85)),
                     at: CGPoint(x: x + anchoCabeza / 2, y: yDedo))
        }
    }
}
