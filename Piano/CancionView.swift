import SwiftUI

extension Color {
    static let manoIzquierda = Color(red: 0x4F / 255, green: 0x8E / 255, blue: 0xF7 / 255)
    static let pistaIzquierda = Color(red: 0xB4 / 255, green: 0xCD / 255, blue: 0xFB / 255)
}

/// Notas que caen hacia las teclas.
struct CancionView: View {
    @EnvironmentObject var midi: MIDIManager
    @Environment(\.dismiss) private var cerrar
    @StateObject private var rep: Reproductor

    init(cancion: Cancion) {
        _rep = StateObject(wrappedValue: Reproductor(cancion: cancion))
    }

    private var blancas: Int {
        (rep.desde...rep.hasta).filter { !Notas.esNegra($0) }.count
    }

    var body: some View {
        VStack(spacing: 6) {
            barra
            GeometryReader { geo in
                let ancho = (geo.size.width - 16) / CGFloat(blancas)
                let altoTeclado = min(130, ancho * 5.5)
                let total = ancho * CGFloat(blancas)
                VStack(spacing: 0) {
                    caida(anchoBlanca: ancho)
                        .frame(width: total, height: max(0, geo.size.height - altoTeclado - 2))
                    Rectangle()
                        .fill(Color.acento)
                        .frame(width: total, height: 2)
                    TecladoView(desde: rep.desde, hasta: rep.hasta, pulsadas: [],
                                anchoBlanca: ancho, alto: altoTeclado, colores: colores())
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 6)
        .background(Color.fondo.ignoresSafeArea())
        .overlay {
            if rep.terminada { resultado }
        }
        .onReceive(midi.pulsaciones) { evento in
            rep.pulsar(Int(evento.nota))
        }
        .onDisappear { rep.pausar() }
    }

    // MARK: - Barra de arriba

    private var barra: some View {
        HStack(spacing: 16) {
            Button { cerrar() } label: {
                Image(systemName: "xmark").font(.system(size: 17, weight: .semibold))
            }
            Text(rep.cancion.titulo)
                .font(.headline)
                .lineLimit(1)
            ProgressView(value: min(max(rep.tiempo, 0), max(rep.duracion, 0.1)), total: max(rep.duracion, 0.1))
                .tint(.acento)
            Text(marcador)
                .font(.footnote.monospacedDigit())
                .foregroundColor(.textoSecundario)
            Button { rep.reiniciar() } label: {
                Image(systemName: "backward.end.fill")
            }
            Button { rep.alternar() } label: {
                Image(systemName: rep.tocando ? "pause.fill" : "play.fill")
                    .font(.system(size: 20))
            }
            ajustes
        }
        .foregroundColor(.white)
        .padding(.horizontal)
    }

    private var marcador: String {
        if rep.modo == .ritmo {
            return "\(rep.acertadas.count)/\(rep.totalActivas)"
        }
        return rep.errores == 0 ? "Sin fallos" : "Fallos: \(rep.errores)"
    }

    private var ajustes: some View {
        Menu {
            Picker("Modo", selection: $rep.modo) {
                ForEach(Reproductor.Modo.allCases) { Text($0.rawValue).tag($0) }
            }
            if rep.tieneDosManos {
                Picker("Mano", selection: $rep.manos) {
                    ForEach(Reproductor.Manos.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            Toggle("Solo melodía", isOn: $rep.soloMelodia)
            Picker("Velocidad", selection: $rep.velocidad) {
                Text("50 %").tag(0.5)
                Text("75 %").tag(0.75)
                Text("100 %").tag(1.0)
            }
        } label: {
            Image(systemName: "slider.horizontal.3")
        }
    }

    // MARK: - Notas cayendo

    private func caida(anchoBlanca: CGFloat) -> some View {
        let t = rep.tiempo
        let notas = rep.notas
        let activas = rep.activas
        let acertadas = rep.acertadas
        let perdidas = rep.perdidas
        let desde = rep.desde
        let hasta = rep.hasta
        // Se ven 3 segundos reales por delante, sea cual sea la velocidad
        let ventana = 3.0 * rep.velocidad

        return Canvas { ctx, size in
            let porSegundo = size.height / ventana

            // Guias en cada Do para orientarse
            var guias = Path()
            for nota in desde...hasta where nota % 12 == 0 {
                let x = TecladoView.marco(nota, desde: desde, anchoBlanca: anchoBlanca).x
                guias.move(to: CGPoint(x: x, y: 0))
                guias.addLine(to: CGPoint(x: x, y: size.height))
            }
            ctx.stroke(guias, with: .color(.white.opacity(0.07)), lineWidth: 1)

            for (i, nota) in notas.enumerated() {
                guard nota.nota >= desde, nota.nota <= hasta else { continue }
                let abajo = size.height - (nota.inicio - t) * porSegundo
                let arriba = abajo - max(nota.duracion * porSegundo, 6)
                if arriba > size.height || abajo < 0 { continue }

                let marco = TecladoView.marco(nota.nota, desde: desde, anchoBlanca: anchoBlanca)
                let rect = CGRect(x: marco.x + 1, y: arriba, width: marco.ancho - 2, height: abajo - arriba)

                let color: Color
                if !activas.contains(i) {
                    color = .white.opacity(0.18)
                } else if acertadas.contains(i) {
                    color = .green
                } else if perdidas.contains(i) {
                    color = .red.opacity(0.6)
                } else {
                    color = nota.mano == .derecha ? .acento : .manoIzquierda
                }
                ctx.fill(Path(roundedRect: rect, cornerRadius: min(5, marco.ancho / 3)), with: .color(color))

                if activas.contains(i), rect.width >= 13, rect.height >= 16 {
                    let texto = Text(Notas.nombre(nota.nota))
                        .font(.system(size: min(11, rect.width * 0.45), weight: .semibold))
                        .foregroundColor(.white)
                    ctx.draw(texto, at: CGPoint(x: rect.midX, y: rect.maxY - 8))
                }
            }

            if rep.alPrincipio {
                ctx.draw(Text("Pulsa ▶ para empezar").font(.title3.weight(.semibold)).foregroundColor(.textoSecundario),
                         at: CGPoint(x: size.width / 2, y: size.height / 2))
            }
        }
    }

    /// Ilumina la tecla de cada nota que toca ahora, lo que pulsas y los fallos.
    private func colores() -> [Int: Color] {
        var c: [Int: Color] = [:]
        let t = rep.tiempo
        for (i, nota) in rep.notas.enumerated() where rep.activas.contains(i) && !rep.acertadas.contains(i) {
            if nota.inicio <= t + 0.03 && t < nota.fin {
                c[nota.nota] = nota.mano == .derecha ? .pista : .pistaIzquierda
            }
        }
        for nota in midi.notasPulsadas { c[Int(nota)] = .acento }
        if let error = rep.errorNota { c[error] = .red }
        return c
    }

    // MARK: - Resultado

    private var resultado: some View {
        VStack(spacing: 14) {
            Text("¡Canción terminada!")
                .font(.title2.weight(.semibold))
            if rep.modo == .ritmo {
                let total = max(rep.totalActivas, 1)
                Text("Aciertos: \(rep.acertadas.count) de \(rep.totalActivas) (\(rep.acertadas.count * 100 / total) %)")
                    .foregroundColor(.textoSecundario)
            } else {
                Text(rep.errores == 0 ? "Sin ningún fallo." : "\(rep.errores) fallo\(rep.errores == 1 ? "" : "s").")
                    .foregroundColor(.textoSecundario)
            }
            HStack(spacing: 12) {
                Button("Repetir") { rep.reiniciar(); rep.empezar() }
                    .buttonStyle(.bordered)
                    .tint(.white)
                Button("Cerrar") { cerrar() }
                    .buttonStyle(.borderedProminent)
                    .tint(.acento)
            }
        }
        .padding(28)
        .background(Color.superficie)
        .cornerRadius(18)
    }
}
