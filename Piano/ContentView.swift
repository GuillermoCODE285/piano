import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject var midi: MIDIManager
    @StateObject private var metronomo = Metronomo()
    @State private var verRegistro = false
    @State private var bpm: Double = 80
    @State private var compas = 4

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

            controlMetronomo

            Spacer()

            // Las 88 teclas (La0–Do8, 52 blancas) caben siempre en el ancho de la pantalla
            GeometryReader { geo in
                let ancho = (geo.size.width - 16) / 52
                TecladoView(desde: 21, hasta: 108, pulsadas: midi.notasPulsadas,
                            anchoBlanca: ancho, alto: min(170, ancho * 6.5))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 170)
        }
        .padding(.vertical)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.fondo.ignoresSafeArea())
        .onDisappear { metronomo.parar() }
        .navigationTitle("Tocar libre")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $verRegistro) { registro }
    }

    /// Metronomo para practicar por tu cuenta: encender/apagar, velocidad y compas.
    private var controlMetronomo: some View {
        HStack(spacing: 14) {
            Button {
                if metronomo.sonando { metronomo.parar() } else { metronomo.empezar(bpm: bpm, compas: compas) }
            } label: {
                Image(systemName: metronomo.sonando ? "stop.fill" : "metronome")
                    .font(.system(size: 18, weight: .semibold))
                    .frame(width: 36, height: 36)
                    .background(metronomo.sonando ? Color.acento : Color.superficie2)
                    .clipShape(Circle())
            }
            .foregroundColor(.white)

            Stepper(value: $bpm, in: 40...200, step: 4) {
                Text("\(Int(bpm)) bpm").font(.subheadline.monospacedDigit())
            }
            .frame(maxWidth: 200)

            Picker("Compás", selection: $compas) {
                Text("2/4").tag(2)
                Text("3/4").tag(3)
                Text("4/4").tag(4)
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 160)
        }
        .padding(.horizontal)
        .onChange(of: bpm) { _ in reiniciarMetronomo() }
        .onChange(of: compas) { _ in reiniciarMetronomo() }
    }

    private func reiniciarMetronomo() {
        if metronomo.sonando { metronomo.empezar(bpm: bpm, compas: compas) }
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
