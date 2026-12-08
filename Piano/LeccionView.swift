import SwiftUI

/// Una leccion: explicaciones, notas, acordes, piezas y preguntas que se comprueban con el teclado MIDI.
struct LeccionView: View {
    let leccion: Leccion

    @EnvironmentObject var midi: MIDIManager
    @EnvironmentObject var progreso: Progreso
    @Environment(\.dismiss) private var cerrar

    @State private var pasos: [Paso] = []
    @State private var indice = 0
    @State private var fallos = 0
    @State private var fallosPaso = 0
    @State private var destellos: [Int: Color] = [:]
    @State private var mensaje = ""
    @State private var bloqueado = false
    @State private var terminada = false
    @State private var cuentaAtras: CGFloat = 0
    @State private var pistaPieza: Set<Int> = []
    @State private var opcionesMal: Set<Int> = []
    @State private var opcionBien: Int?

    private var paso: Paso? {
        pasos.indices.contains(indice) ? pasos[indice] : nil
    }

    private var estrellas: Int {
        fallos == 0 ? 3 : (fallos <= 3 ? 2 : 1)
    }

    var body: some View {
        VStack(spacing: 10) {
            barra
            if terminada {
                resultado
            } else if let paso {
                contenido(paso)
                    .id(indice)
                teclado(paso)
            }
        }
        .padding(.top, 6)
        .background(Color.fondo.ignoresSafeArea())
        .onAppear {
            if pasos.isEmpty { pasos = leccion.pasos() }
        }
        .onReceive(midi.pulsaciones) { evento in
            evaluar(Int(evento.nota))
        }
        .task(id: "\(indice)-\(pasos.count)-\(terminada)") {
            await alEmpezarPaso()
        }
    }

    /// Las explicaciones pasan solas (2 s + un cuarto de segundo por palabra) y las preguntas de oido suenan.
    private func alEmpezarPaso() async {
        cuentaAtras = 0
        guard !terminada, let paso else { return }
        if case .pregunta(let pregunta) = paso.tipo, !pregunta.sonido.isEmpty {
            try? await Task.sleep(nanoseconds: 400_000_000)
            if !Task.isCancelled { Sintetizador.tocar(pregunta.sonido, separadas: pregunta.separadas) }
            return
        }
        guard case .explicacion(let titulo, let texto) = paso.tipo else { return }
        let palabras = (titulo + " " + texto).split(separator: " ").count
        let segundos = 2.0 + Double(palabras) * 0.25
        withAnimation(.linear(duration: segundos)) { cuentaAtras = 1 }
        let actual = indice
        try? await Task.sleep(nanoseconds: UInt64(segundos * 1_000_000_000))
        if !Task.isCancelled && indice == actual && !terminada { avanzar() }
    }

    // MARK: - Partes de la pantalla

    private var barra: some View {
        HStack(spacing: 14) {
            Button {
                cerrar()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.textoSecundario)
            }
            ProgressView(value: Double(terminada ? pasos.count : indice), total: Double(max(pasos.count, 1)))
                .tint(.acento)
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private func contenido(_ paso: Paso) -> some View {
        switch paso.tipo {
        case .pieza(let pieza, let metronomo, let ayuda):
            VStack {
                Spacer(minLength: 0)
                PiezaView(pieza: pieza, titulo: paso.enunciado ?? "Toca la pieza", metronomo: metronomo, ayuda: ayuda,
                          pista: $pistaPieza) { fallosPieza in
                    fallos += fallosPieza
                    avanzar()
                }
                .padding(.horizontal)
                Spacer(minLength: 0)
            }
        case .pregunta(let pregunta):
            preguntaVista(pregunta, paso)
        default:
            notaOExplicacion(paso)
        }
    }

    private func notaOExplicacion(_ paso: Paso) -> some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            Text(titulo(paso))
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if case .explicacion(_, let texto) = paso.tipo {
                Text(texto)
                    .font(.callout)
                    .foregroundColor(.textoSecundario)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 560)
                    .padding(.horizontal)
            }

            if let dedos = paso.dedos, esEjercicio(paso) {
                Text("Dedo\(dedos.count > 1 ? "s" : "") \(dedos)")
                    .font(.subheadline)
                    .foregroundColor(.textoSecundario)
            }

            if muestraPentagrama(paso) {
                partitura(paso)
            }

            Text(mensaje)
                .font(.subheadline.weight(.medium))
                .foregroundColor(.textoSecundario)
                .frame(height: 20)

            if !esEjercicio(paso) {
                // Avanza solo; la barra se va llenando y "Continuar" sirve para no esperar
                VStack(spacing: 6) {
                    Button("Continuar") { avanzar() }
                        .buttonStyle(.borderedProminent)
                        .tint(.acento)
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.superficie2)
                        Capsule().fill(Color.acento).frame(width: 120 * cuentaAtras)
                    }
                    .frame(width: 120, height: 3)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func partitura(_ paso: Paso) -> some View {
        PartituraView(partitura: paso.partitura)
            .frame(maxWidth: paso.melodia ? 420 : 380, minHeight: 90, idealHeight: paso.doble ? 230 : 170,
                   maxHeight: paso.doble ? 240 : 180)
            .padding(.vertical, 6)
            .padding(.horizontal, 12)
            .background(Color.superficie)
            .cornerRadius(12)
    }

    private func preguntaVista(_ pregunta: Pregunta, _ paso: Paso) -> some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            Text(pregunta.texto)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .padding(.horizontal)

            if !paso.notas.isEmpty {
                partitura(paso)
            }

            if !pregunta.sonido.isEmpty {
                Button {
                    Sintetizador.tocar(pregunta.sonido, separadas: pregunta.separadas)
                } label: {
                    Label("Escuchar otra vez", systemImage: "speaker.wave.2.fill")
                }
                .buttonStyle(.bordered)
                .tint(.white)
            }

            HStack(spacing: 10) {
                ForEach(pregunta.opciones.indices, id: \.self) { i in
                    Button {
                        responder(i, pregunta)
                    } label: {
                        Text(pregunta.opciones[i])
                            .font(.headline)
                            .frame(minWidth: 70)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(opcionBien == i ? .green : (opcionesMal.contains(i) ? .red : Color.superficie2))
                    .disabled(opcionesMal.contains(i) || opcionBien != nil)
                }
            }

            Text(mensaje)
                .font(.subheadline.weight(.medium))
                .foregroundColor(.textoSecundario)
                .frame(height: 20)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func teclado(_ paso: Paso) -> some View {
        let blancas = (leccion.desde...leccion.hasta).filter { !Notas.esNegra($0) }.count
        return GeometryReader { geo in
            let ancho = (geo.size.width - 16) / CGFloat(blancas)
            TecladoView(desde: leccion.desde, hasta: leccion.hasta, pulsadas: [],
                        anchoBlanca: ancho, alto: min(140, ancho * 5.5),
                        colores: colores(paso), nombres: !esEjercicio(paso))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: 140)
        .padding(.bottom, 6)
    }

    private var resultado: some View {
        VStack(spacing: 18) {
            Spacer()
            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: i < estrellas ? "star.fill" : "star")
                        .font(.system(size: 40))
                        .foregroundColor(.yellow)
                }
            }
            Text("¡Lección completada!")
                .font(.title2.weight(.semibold))
            Text(fallos == 0 ? "Sin ningún fallo." : "\(fallos) fallo\(fallos == 1 ? "" : "s").")
                .foregroundColor(.textoSecundario)
            HStack(spacing: 12) {
                Button("Repetir") { reiniciar() }
                    .buttonStyle(.bordered)
                    .tint(.white)
                Button("Continuar") { cerrar() }
                    .buttonStyle(.borderedProminent)
                    .tint(.acento)
            }
            Spacer()
        }
    }

    // MARK: - Textos y colores

    /// Pasos en los que se espera que toques (no avanzan solos).
    private func esEjercicio(_ paso: Paso) -> Bool {
        if case .explicacion = paso.tipo { return false }
        return true
    }

    private func ayuda(_ paso: Paso) -> Ayuda? {
        if case .tocar(let ayuda) = paso.tipo { return ayuda }
        return nil
    }

    private func titulo(_ paso: Paso) -> String {
        if let enunciado = paso.enunciado { return enunciado }
        switch paso.tipo {
        case .explicacion(let titulo, _):
            return titulo
        case .tocar(let ayuda):
            if let acorde = paso.acorde {
                switch ayuda {
                case .guiada: return "Toca \(acorde)"
                case .pentagrama: return paso.acordeExacto ? "Toca estas notas a la vez" : "¿Qué acorde es? Tócalo"
                case .nombre: return "Toca \(acorde)"
                }
            }
            let nota = paso.notas.first ?? 60
            let nombre = Notas.nombre(nota, bemol: paso.bemol)
            switch ayuda {
            case .guiada: return "Toca \(nombre)"
            case .pentagrama: return "¿Qué nota es? Tócala"
            case .nombre:
                return paso.octavaExacta ? "Toca \(Notas.nombreConOctava(nota, bemol: paso.bemol))" : "Toca un \(nombre) cualquiera"
            }
        default:
            return ""
        }
    }

    private func muestraPentagrama(_ paso: Paso) -> Bool {
        if let ayuda = ayuda(paso) { return ayuda != .nombre && !paso.cualquierTecla }
        return paso.pentagrama
    }

    private func colores(_ paso: Paso) -> [Int: Color] {
        var c: [Int: Color] = [:]
        switch paso.tipo {
        case .pieza:
            for nota in pistaPieza { c[nota] = .pista }
        case .pregunta:
            break
        default:
            let pista = !esEjercicio(paso) || ayuda(paso) == .guiada || fallosPaso >= 2
            if pista && !paso.cualquierTecla {
                for nota in paso.notas { c[nota] = .pista }
            }
        }
        for nota in midi.notasPulsadas { c[Int(nota)] = .acento }
        for (nota, color) in destellos { c[nota] = color }
        return c
    }

    // MARK: - Comprobar lo que tocas

    private func evaluar(_ nota: Int) {
        guard !terminada, !bloqueado, let paso, case .tocar = paso.tipo else { return }
        let objetivo = paso.notas

        if paso.cualquierTecla {
            acierto([nota], paso)
            return
        }

        if paso.cualquieraDe {
            if objetivo.contains(where: { $0 % 12 == nota % 12 }) { acierto([nota], paso) } else { error(nota, paso) }
            return
        }

        if objetivo.count == 1 {
            let buscada = objetivo[0]
            let bien = paso.octavaExacta ? nota == buscada : nota % 12 == buscada % 12
            if bien { acierto([nota], paso) } else { error(nota, paso) }
            return
        }

        let suenan = Set(midi.notasPulsadas.map { Int($0) })
        if paso.acordeExacto {
            // Inversiones e intervalos: exactamente esas teclas
            guard objetivo.contains(nota) else { error(nota, paso); return }
            if suenan == Set(objetivo) { acierto(objetivo, paso) }
            return
        }

        // Acorde: vale en cualquier octava; tienen que sonar todas sus notas y ninguna mas
        let buscadas = Set(objetivo.map { $0 % 12 })
        guard buscadas.contains(nota % 12) else { error(nota, paso); return }
        if Set(suenan.map { $0 % 12 }) == buscadas {
            acierto(Array(suenan), paso)
        }
    }

    private func claveEstadistica(_ paso: Paso) -> String {
        paso.acorde ?? Notas.nombreConOctava(paso.notas.first ?? 60, bemol: paso.bemol)
    }

    private func acierto(_ notas: [Int], _ paso: Paso) {
        bloqueado = true
        for nota in notas { destellos[nota] = .green }
        mensaje = ["¡Bien!", "¡Eso es!", "¡Perfecto!"].randomElement() ?? "¡Bien!"
        if !paso.cualquierTecla { progreso.anotar(claveEstadistica(paso), acierto: fallosPaso == 0) }
        let actual = indice
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            if indice == actual && !terminada { avanzar() }
        }
    }

    private func error(_ nota: Int, _ paso: Paso) {
        fallos += 1
        fallosPaso += 1
        if fallosPaso == 1 { progreso.anotar(claveEstadistica(paso), acierto: false) }
        destellos[nota] = .red
        let motivo = Explicador.motivo(nota, esperadas: Set(paso.notas), bemol: paso.bemol)
        let revelar = paso.cualquieraDe || !paso.octavaExacta
        mensaje = (revelar ? "Eso es \(Notas.nombre(nota, bemol: paso.bemol))" : motivo)
            + (fallosPaso >= 2 ? " · mira la tecla marcada" : "")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            if destellos[nota] == .red { destellos[nota] = nil }
        }
    }

    private func responder(_ opcion: Int, _ pregunta: Pregunta) {
        guard opcionBien == nil else { return }
        if opcion == pregunta.correcta {
            opcionBien = opcion
            mensaje = ["¡Bien!", "¡Eso es!", "¡Correcto!"].randomElement() ?? "¡Bien!"
            let actual = indice
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                if indice == actual && !terminada { avanzar() }
            }
        } else {
            fallos += 1
            opcionesMal.insert(opcion)
            mensaje = "No es «\(pregunta.opciones[opcion])». Prueba otra vez."
        }
    }

    private func avanzar() {
        destellos = [:]
        mensaje = ""
        fallosPaso = 0
        bloqueado = false
        pistaPieza = []
        opcionesMal = []
        opcionBien = nil
        if indice + 1 < pasos.count {
            indice += 1
        } else {
            terminada = true
            progreso.completar(leccion.id, estrellas: estrellas)
        }
    }

    private func reiniciar() {
        pasos = leccion.pasos()
        indice = 0
        fallos = 0
        fallosPaso = 0
        destellos = [:]
        mensaje = ""
        bloqueado = false
        pistaPieza = []
        opcionesMal = []
        opcionBien = nil
        terminada = false
    }
}
