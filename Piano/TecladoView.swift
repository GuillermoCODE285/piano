import SwiftUI

/// Teclado de piano que ilumina las notas pulsadas.
struct TecladoView: View {
    /// Primera y ultima nota MIDI (la primera debe ser un Do).
    let desde: Int
    let hasta: Int
    let pulsadas: Set<UInt8>

    var anchoBlanca: CGFloat = 32
    var alto: CGFloat = 170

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
                        .id(nota)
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

    private func teclaBlanca(_ nota: Int) -> some View {
        let pulsada = estaPulsada(nota)
        return ZStack(alignment: .bottom) {
            Rectangle()
                .fill(pulsada ? Color.acento : Color.white)
            Rectangle()
                .stroke(Color.black.opacity(0.35), lineWidth: 1)
            if nota % 12 == 0 {
                Text(anchoBlanca < 18 ? Notas.nombre(nota) : Notas.nombreConOctava(nota))
                    .font(.system(size: min(10, anchoBlanca * 0.55), weight: .medium))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundColor(pulsada ? .white : .gray)
                    .padding(.bottom, 4)
            }
        }
        .frame(width: anchoBlanca, height: alto)
    }

    private func teclaNegra(_ nota: Int) -> some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(estaPulsada(nota) ? Color.acento : Color.black)
            .frame(width: anchoBlanca * 0.6, height: alto * 0.62)
    }

    /// Las teclas negras van sobre la union de la blanca anterior y la siguiente.
    private func posicionNegra(_ nota: Int) -> CGFloat {
        let anterior = blancas.firstIndex(of: nota - 1) ?? 0
        return CGFloat(anterior + 1) * anchoBlanca - anchoBlanca * 0.3
    }
}
