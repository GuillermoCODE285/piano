import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var midi: MIDIManager
    @State private var verRegistro = false

    private var notasOrdenadas: [Int] {
        midi.notasPulsadas.map { Int($0) }.sorted()
    }

    var body: some View {
        VStack(spacing: 20) {
            cabecera

            Spacer()

            Text(notasOrdenadas.isEmpty
                 ? "Toca una tecla"
                 : notasOrdenadas.map { Notas.nombreConOctava($0) }.joined(separator: "  "))
                .font(.system(size: 40, weight: .semibold))
                .foregroundColor(notasOrdenadas.isEmpty ? .textoSecundario : .white)
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .padding(.horizontal)

            Spacer()

            ScrollViewReader { lector in
                ScrollView(.horizontal, showsIndicators: false) {
                    TecladoView(desde: 36, hasta: 96, pulsadas: midi.notasPulsadas)
                }
                // Al abrir, centra el teclado en el Do central (nota 60)
                .onAppear { lector.scrollTo(60, anchor: .center) }
            }
        }
        .padding(.vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.fondo.ignoresSafeArea())
        .sheet(isPresented: $verRegistro) { registro }
    }

    private var cabecera: some View {
        HStack {
            Circle()
                .fill(midi.dispositivos.isEmpty ? Color.textoSecundario : Color.green)
                .frame(width: 10, height: 10)
            Text(midi.dispositivos.isEmpty
                 ? "Conecta el teclado"
                 : midi.dispositivos.joined(separator: ", "))
                .font(.subheadline)
                .foregroundColor(.textoSecundario)
                .lineLimit(1)
            Spacer()
            Button("Registro") { verRegistro = true }
                .font(.subheadline)
                .foregroundColor(.textoSecundario)
        }
        .padding(.horizontal)
    }

    private var registro: some View {
        NavigationView {
            List(midi.registro.reversed(), id: \.self) { linea in
                Text(linea).font(.system(.footnote, design: .monospaced))
            }
            .navigationTitle("Registro")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Reconectar") { midi.conectarFuentes() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Copiar") {
                        UIPasteboard.general.string = midi.registro.joined(separator: "\n")
                    }
                }
            }
        }
    }
}
