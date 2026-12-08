import SwiftUI

/// Pantalla principal: el camino de unidades y lecciones.
struct InicioView: View {
    @EnvironmentObject var midi: MIDIManager
    @EnvironmentObject var progreso: Progreso
    @State private var abierta: Leccion?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    estadoTeclado

                    NavigationLink {
                        CancionesView()
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle().fill(Color.manoIzquierda)
                                Image(systemName: "music.note.list")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.white)
                            }
                            .frame(width: 42, height: 42)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Canciones")
                                    .font(.headline)
                                    .foregroundColor(.white)
                                Text("Notas que caen hacia las teclas")
                                    .font(.subheadline)
                                    .foregroundColor(.textoSecundario)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.textoSecundario)
                        }
                        .padding(12)
                        .background(Color.superficie)
                        .cornerRadius(14)
                    }

                    ForEach(Curso.unidades) { unidad in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(unidad.titulo)
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(.textoSecundario)
                            ForEach(unidad.lecciones) { leccion in
                                fila(leccion)
                            }
                        }
                    }

                    Text("Temario inspirado en el de piano-midi (madiers, licencia MIT). Partitura con la fuente Bravura (SIL OFL).")
                        .font(.footnote)
                        .foregroundColor(.textoSecundario)
                }
                .padding()
            }
            .background(Color.fondo.ignoresSafeArea())
            .navigationTitle("Piano")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    NavigationLink("Tocar libre") { ContentView() }
                        .tint(.acento)
                }
            }
        }
        .fullScreenCover(item: $abierta) { leccion in
            LeccionView(leccion: leccion)
                .environmentObject(midi)
                .environmentObject(progreso)
        }
    }

    private var estadoTeclado: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(midi.dispositivos.isEmpty ? Color.textoSecundario : Color.green)
                .frame(width: 8, height: 8)
            Text(midi.dispositivos.isEmpty ? "Conecta el teclado para empezar" : midi.dispositivos.joined(separator: ", "))
                .font(.footnote)
                .foregroundColor(.textoSecundario)
        }
    }

    private func fila(_ leccion: Leccion) -> some View {
        let disponible = progreso.desbloqueada(leccion)
        let estrellas = progreso.estrellas[leccion.id]
        let icono = estrellas != nil ? "checkmark" : (disponible ? "play.fill" : "lock.fill")

        return Button {
            abierta = leccion
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(estrellas != nil ? Color.acento : Color.superficie2)
                    Image(systemName: icono)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                }
                .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 3) {
                    Text(leccion.titulo)
                        .font(.headline)
                        .foregroundColor(.white)
                    Text(leccion.resumen)
                        .font(.subheadline)
                        .foregroundColor(.textoSecundario)
                        .multilineTextAlignment(.leading)
                }

                Spacer()

                if let estrellas {
                    HStack(spacing: 2) {
                        ForEach(0..<3, id: \.self) { i in
                            Image(systemName: i < estrellas ? "star.fill" : "star")
                                .font(.caption)
                                .foregroundColor(.yellow)
                        }
                    }
                }
            }
            .padding(12)
            .background(Color.superficie)
            .cornerRadius(14)
            .opacity(disponible ? 1 : 0.45)
        }
        .disabled(!disponible)
    }
}
