import SwiftUI

/// Teclado de piano que ilumina las notas pulsadas.
struct TecladoView: View {
    /// Primera y ultima nota MIDI (la primera debe ser una tecla blanca).
    let desde: Int
    let hasta: Int
    let pulsadas: Set<UInt8>

    var anchoBlanca: CGFloat = 32
    var alto: CGFloat = 170
    /// Colores que mandan sobre todo lo demas (pistas, aciertos, fallos).
    var colores: [Int: Color] = [:]
    /// Escribir el nombre en todas las teclas blancas (si no, solo en los Do).
    var nombres = false

    private var blancas: [Int] {
        (desde...hasta).filter { !Notas.esNegra($0) }
    }

    private var negras: [Int] {
        (desde...hasta).filter { Notas.esNegra($0) }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                ForEach(blancas, id: \.self) { nota in
                    teclaBlanca(nota)
                }
            }
            ForEach(negras, id: \.self) { nota in
                teclaNegra(nota)
                    .offset(x: posicionNegra(nota))
            }
        }
        .frame(width: CGFloat(blancas.count) * anchoBlanca, height: alto, alignment: .topLeading)
    }

    private func estaPulsada(_ nota: Int) -> Bool {
        pulsadas.contains(UInt8(nota))
    }

    private func color(_ nota: Int, normal: Color) -> Color {
        if let elegido = colores[nota] { return elegido }
        return estaPulsada(nota) ? .acento : normal
    }

    private func rotulo(_ nota: Int) -> String? {
        if nombres { return Notas.nombre(nota) }
        if nota % 12 == 0 { return anchoBlanca < 18 ? Notas.nombre(nota) : Notas.nombreConOctava(nota) }
        return nil
    }

    private func teclaBlanca(_ nota: Int) -> some View {
        let relleno = color(nota, normal: .white)
        return ZStack(alignment: .bottom) {
            Rectangle()
                .fill(relleno)
            Rectangle()
                .stroke(Color.black.opacity(0.35), lineWidth: 1)
            if let texto = rotulo(nota) {
                Text(texto)
                    .font(.system(size: min(10, anchoBlanca * 0.55), weight: .medium))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundColor(relleno == .white ? .gray : .black.opacity(0.6))
                    .padding(.bottom, 4)
            }
        }
        .frame(width: anchoBlanca, height: alto)
    }

    private func teclaNegra(_ nota: Int) -> some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(color(nota, normal: .black))
            .frame(width: anchoBlanca * 0.6, height: alto * 0.62)
    }

    /// Las teclas negras van sobre la union de la blanca anterior y la siguiente.
    private func posicionNegra(_ nota: Int) -> CGFloat {
        TecladoView.marco(nota, desde: desde, anchoBlanca: anchoBlanca).x
    }

    /// Posicion horizontal y ancho de una tecla, igual que en el dibujo (`desde` debe ser blanca).
    static func marco(_ nota: Int, desde: Int, anchoBlanca: CGFloat) -> (x: CGFloat, ancho: CGFloat) {
        let blancasAntes = Notas.diatonico(nota) - Notas.diatonico(desde)
        if Notas.esNegra(nota) {
            // diatonico() de una negra es el de la blanca de su izquierda, que ya esta antes
            return (CGFloat(blancasAntes + 1) * anchoBlanca - anchoBlanca * 0.3, anchoBlanca * 0.6)
        }
        return (CGFloat(blancasAntes) * anchoBlanca, anchoBlanca)
    }
}
