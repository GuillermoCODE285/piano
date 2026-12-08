import SwiftUI
import UniformTypeIdentifiers

/// Lista de canciones: las incluidas y tus archivos .mid.
struct CancionesView: View {
    @EnvironmentObject var midi: MIDIManager
    @StateObject private var biblioteca = BibliotecaCanciones()
    @State private var abierta: Cancion?
    @State private var importando = false
    @State private var aviso: String?

    var body: some View {
        List {
            Section("Incluidas") {
                ForEach(Cancion.incluidas) { cancion in
                    fila(cancion.titulo, cancion.detalle) { abierta = cancion }
                }
            }

            Section {
                ForEach(biblioteca.archivos, id: \.self) { url in
                    fila(url.deletingPathExtension().lastPathComponent, "Archivo MIDI") { abrir(url) }
                }
                .onDelete { biblioteca.borrar($0) }

                Button {
                    importando = true
                } label: {
                    Label("Añadir archivos .mid", systemImage: "plus")
                }
                .tint(.acento)
            } header: {
                Text("Tus canciones")
            } footer: {
                Text("Se guardan solo en este iPhone. También puedes copiarlas en Archivos → En mi iPhone → Piano. Desliza a la izquierda para borrar.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Color.fondo.ignoresSafeArea())
        .navigationTitle("Canciones")
        .onAppear { biblioteca.recargar() }
        .fileImporter(isPresented: $importando, allowedContentTypes: [.midi], allowsMultipleSelection: true) { resultado in
            switch resultado {
            case .success(let urls): aviso = biblioteca.importar(urls)
            case .failure(let error): aviso = error.localizedDescription
            }
        }
        .alert("Aviso", isPresented: Binding(get: { aviso != nil }, set: { if !$0 { aviso = nil } })) {
            Button("Vale", role: .cancel) {}
        } message: {
            Text(aviso ?? "")
        }
        .fullScreenCover(item: $abierta) { cancion in
            CancionView(cancion: cancion)
                .environmentObject(midi)
        }
    }

    private func fila(_ titulo: String, _ detalle: String, accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            HStack(spacing: 12) {
                Image(systemName: "music.note")
                    .foregroundColor(.acento)
                    .frame(width: 24)
                VStack(alignment: .leading, spacing: 2) {
                    Text(titulo).foregroundColor(.white)
                    Text(detalle).font(.caption).foregroundColor(.textoSecundario)
                }
            }
        }
    }

    private func abrir(_ url: URL) {
        do {
            abierta = try Cancion.desdeMIDI(url)
        } catch {
            aviso = error.localizedDescription
        }
    }
}
