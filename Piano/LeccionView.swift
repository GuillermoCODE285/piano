import SwiftUI

/// Una leccion: explicaciones y ejercicios que se comprueban con el teclado MIDI.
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
                teclado(paso)
            }
        }
        .padding(.top, 6)
        .background(Color.fondo.ignoresSafeArea())
        .onAppear {
            if pasos.isEmpty { pasos = leccion.pasos() }
        }
        .onReceive(midi.pulsaciones) { nota in
            evaluar(Int(nota))
        }
        .task(id: "\(indice)-\(pasos.count)-\(terminada)") {
            await avanceAutomatico()
        }
    }

    /// Las explicaciones pasan solas: 2 s + un cuarto de segundo por palabra (lo que se tarda en leerlas).
    private func avanceAutomatico() async {
        cuentaAtras = 0
        guard !terminada, let paso, case .explicacion(let titulo, let texto) = paso.tipo else { return }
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

    private func contenido(_ paso: Paso) -> some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            Text(titulo(paso))
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)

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
                PentagramaView(clave: paso.clave, notas: paso.notas)
                    .frame(maxWidth: 380, minHeight: 90, idealHeight: 170, maxHeight: 180)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 12)
                    .background(Color.superficie)
                    .cornerRadius(12)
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

    private func teclado(_ paso: Paso) -> some View {
        let blancas = (leccion.desde...leccion.hasta).filter { !Notas.esNegra($0) }.count
        return GeometryReader { geo in
            let ancho = (geo.size.width - 16) / CGFloat(blancas)
            TecladoView(desde: leccion.desde, hasta: leccion.hasta, pulsadas: [],
                        anchoBlanca: ancho, alto: min(150, ancho * 5.5),
                        colores: colores(paso), nombres: !esEjercicio(paso))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: 150)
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

    private func esEjercicio(_ paso: Paso) -> Bool {
        if case .tocar = paso.tipo { return true }
        return false
    }

    private func ayuda(_ paso: Paso) -> Ayuda? {
        if case .tocar(let ayuda) = paso.tipo { return ayuda }
        return nil
    }

    private func titulo(_ paso: Paso) -> String {
        switch paso.tipo {
        case .explicacion(let titulo, _):
            return titulo
        case .tocar(let ayuda):
            if let acorde = paso.acorde {
                switch ayuda {
                case .guiada: return "Toca el acorde de \(acorde)"
                case .pentagrama: return "¿Qué acorde es? Tócalo"
                case .nombre: return "Toca \(acorde)"
                }
            }
            let nota = paso.notas.first ?? 60
            switch ayuda {
            case .guiada: return "Toca \(Notas.nombre(nota))"
            case .pentagrama: return "¿Qué nota es? Tócala"
            case .nombre:
                return paso.octavaExacta ? "Toca \(Notas.nombreConOctava(nota))" : "Toca un \(Notas.nombre(nota)) cualquiera"
            }
        }
    }

    private func muestraPentagrama(_ paso: Paso) -> Bool {
        if let ayuda = ayuda(paso) { return ayuda != .nombre }
        return paso.pentagrama
    }

    private func colores(_ paso: Paso) -> [Int: Color] {
        var c: [Int: Color] = [:]
        let pista = !esEjercicio(paso) || ayuda(paso) == .guiada || fallosPaso >= 2
        if pista {
            for nota in paso.notas { c[nota] = .pista }
        }
        for nota in midi.notasPulsadas { c[Int(nota)] = .acento }
        for (nota, color) in destellos { c[nota] = color }
        return c
    }

    // MARK: - Comprobar lo que tocas

    private func evaluar(_ nota: Int) {
        guard !terminada, !bloqueado, let paso, esEjercicio(paso) else { return }
        let objetivo = paso.notas

        if objetivo.count == 1 {
            let buscada = objetivo[0]
            let bien = paso.octavaExacta ? nota == buscada : nota % 12 == buscada % 12
            if bien { acierto([nota], paso) } else { error(nota, paso) }
            return
        }

        // Acorde: valen en cualquier octava; tienen que sonar todas sus notas y ninguna mas
        let buscadas = Set(objetivo.map { $0 % 12 })
        guard buscadas.contains(nota % 12) else {
            error(nota, paso)
            return
        }
        let suenan = Set(midi.notasPulsadas.map { Int($0) % 12 })
        if suenan == buscadas {
            acierto(midi.notasPulsadas.map { Int($0) }, paso)
        }
    }

    private func claveEstadistica(_ paso: Paso) -> String {
        paso.acorde ?? Notas.nombreConOctava(paso.notas.first ?? 60)
    }

    private func acierto(_ notas: [Int], _ paso: Paso) {
        bloqueado = true
        for nota in notas { destellos[nota] = .green }
        mensaje = ["¡Bien!", "¡Eso es!", "¡Perfecto!"].randomElement() ?? "¡Bien!"
        progreso.anotar(claveEstadistica(paso), acierto: fallosPaso == 0)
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
        mensaje = "Eso es \(Notas.nombreConOctava(nota))" + (fallosPaso >= 2 ? " · mira la tecla marcada" : "")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            if destellos[nota] == .red { destellos[nota] = nil }
        }
    }

    private func avanzar() {
        destellos = [:]
        mensaje = ""
        fallosPaso = 0
        bloqueado = false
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
        terminada = false
    }
}
