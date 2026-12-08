import QuartzCore
import SwiftUI

/// Explica por que una nota no era la buena.
enum Explicador {
    static func motivo(_ tocada: Int, esperadas: Set<Int>, bemol: Bool) -> String {
        let nombre = Notas.nombreConOctava(tocada, bemol: bemol)
        guard let objetivo = esperadas.min(by: { abs($0 - tocada) < abs($1 - tocada) }) else { return "Eso es \(nombre)" }
        let buscada = Notas.nombre(objetivo, bemol: bemol)
        if objetivo % 12 == tocada % 12 {
            return "Es un \(buscada), pero en otra octava"
        }
        let distancia = abs(objetivo - tocada)
        if distancia == 1 && Notas.esNegra(objetivo) && !Notas.esNegra(tocada) {
            return "Te faltó la alteración: era \(buscada)"
        }
        if distancia == 1 && Notas.esNegra(tocada) && !Notas.esNegra(objetivo) {
            return "Sobra la alteración: era \(buscada)"
        }
        if distancia <= 2 {
            return "Casi: has tocado \(Notas.nombre(tocada, bemol: bemol)), la tecla de al lado"
        }
        return "Eso es \(nombre)"
    }
}

/// Una pieza para tocar: sin metronomo (a tu ritmo) o con metronomo (se mide si vas a tiempo).
struct PiezaView: View {
    let pieza: Pieza
    let titulo: String
    let metronomo: Bool
    let ayuda: Ayuda
    /// Teclas que se iluminan en el teclado de abajo.
    @Binding var pista: Set<Int>
    /// Al acabar, con el numero de fallos.
    let alTerminar: (Int) -> Void

    @EnvironmentObject var midi: MIDIManager
    @StateObject private var reloj = Metronomo()

    private enum Fase: Equatable {
        case lista, tocando, terminada(aprobada: Bool)
    }

    private enum Resultado {
        case bien, casi, mal
    }

    @State private var grupos: [Pieza.Grupo] = []
    @State private var actual = 0
    @State private var tocadas: [Int: Set<Int>] = [:]
    @State private var primeraDesviacion: [Int: Double] = [:]
    @State private var resultados: [Int: Resultado] = [:]
    @State private var destellos: [Int: Color] = [:]
    @State private var fallos = 0
    @State private var fallosGrupo = 0
    @State private var fase: Fase = .lista
    @State private var mensaje = ""

    private let comprobador = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 8) {
            Text(titulo)
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)

            if ayuda == .nombre {
                Text("De memoria: sin partitura")
                    .font(.subheadline)
                    .foregroundColor(.textoSecundario)
            } else {
                PartituraView(partitura: pieza.partitura, colores: colores, actual: pulsoVisible)
                    .frame(maxWidth: 760, minHeight: 100, idealHeight: pieza.izquierda.isEmpty || pieza.derecha.isEmpty ? 170 : 230,
                           maxHeight: pieza.izquierda.isEmpty || pieza.derecha.isEmpty ? 180 : 250)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .background(Color.superficie)
                    .cornerRadius(12)
            }

            estado
        }
        .frame(maxWidth: .infinity)
        .onAppear(perform: preparar)
        .onDisappear { reloj.parar() }
        .onReceive(midi.pulsaciones) { evento in
            recibir(Int(evento.nota), instante: evento.instante)
        }
        .onReceive(comprobador) { _ in
            if metronomo && fase == .tocando { comprobar(ahora: CACurrentMediaTime()) }
        }
    }

    // MARK: - Partes

    @ViewBuilder
    private var estado: some View {
        switch fase {
        case .lista:
            VStack(spacing: 6) {
                Text("\(pieza.compas)/4 · \(Int(pieza.bpm)) pulsos por minuto. Primero suena un compás de cuenta.")
                    .font(.footnote)
                    .foregroundColor(.textoSecundario)
                Button {
                    empezar()
                } label: {
                    Label("Empezar", systemImage: "metronome")
                }
                .buttonStyle(.borderedProminent)
                .tint(.acento)
            }
        case .tocando:
            if metronomo {
                TimelineView(.animation(minimumInterval: 0.03)) { _ in
                    cuenta
                }
            } else {
                Text(mensaje.isEmpty ? "A tu ritmo" : mensaje)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(.textoSecundario)
                    .frame(height: 22)
            }
        case .terminada(let aprobada):
            VStack(spacing: 8) {
                Text(mensaje)
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(aprobada ? .green : .textoSecundario)
                    .multilineTextAlignment(.center)
                if !aprobada {
                    HStack(spacing: 12) {
                        Button("Repetir") { preparar() }
                            .buttonStyle(.borderedProminent)
                            .tint(.acento)
                        Button("Seguir") { alTerminar(fallos) }
                            .buttonStyle(.bordered)
                            .tint(.white)
                    }
                }
            }
        }
    }

    /// Durante la cuenta, el numero del pulso; despues, un punto que late con el metronomo.
    private var cuenta: some View {
        let pulso = reloj.pulso(en: CACurrentMediaTime())
        let enCuenta = pulso < Double(pieza.compas)
        let numero = Int(floor(max(pulso, 0))) % pieza.compas + 1
        let fraccion = pulso - floor(pulso)
        return HStack(spacing: 10) {
            Circle()
                .fill(numero == 1 ? Color.acento : Color.white)
                .frame(width: 12, height: 12)
                .opacity(pulso < 0 ? 0.2 : max(0.2, 1 - fraccion * 1.6))
            Text(enCuenta ? (pulso < 0 ? "Preparado…" : "\(numero)") : (mensaje.isEmpty ? "Tocando" : mensaje))
                .font(enCuenta ? .title2.weight(.bold) : .subheadline.weight(.medium))
                .foregroundColor(enCuenta ? .white : .textoSecundario)
        }
        .frame(height: 30)
    }

    // MARK: - Colores y pista

    private var colores: [Int: Color] {
        var c: [Int: Color] = [:]
        if actual < grupos.count {
            for f in grupos[actual].figuras { c[f] = .acento }
        }
        for (g, resultado) in resultados {
            let color: Color = resultado == .bien ? .green : (resultado == .casi ? .casi : .red)
            for f in grupos[g].figuras { c[f] = color }
        }
        for (f, color) in destellos { c[f] = color }
        return c
    }

    private var pulsoVisible: Double {
        actual < grupos.count ? grupos[actual].pulso : (grupos.last?.pulso ?? 0)
    }

    private func actualizarPista() {
        guard actual < grupos.count, !pieza.cualquierTecla else { pista = []; return }
        let mostrar = ayuda == .guiada || (!metronomo && fallosGrupo >= 2)
        pista = mostrar ? grupos[actual].notas : []
    }

    // MARK: - Control

    private func preparar() {
        reloj.parar()
        grupos = pieza.grupos()
        actual = 0
        tocadas = [:]
        primeraDesviacion = [:]
        resultados = [:]
        destellos = [:]
        fallos = 0
        fallosGrupo = 0
        mensaje = ""
        fase = metronomo ? .lista : .tocando
        actualizarPista()
    }

    private func empezar() {
        preparar()
        reloj.empezar(bpm: pieza.bpm, compas: pieza.compas)
        fase = .tocando
    }

    private func momento(_ g: Int) -> Double {
        reloj.inicio + (Double(pieza.compas) + grupos[g].pulso) * reloj.intervalo
    }

    private var margen: Double {
        min(0.45 * reloj.intervalo, 0.4)
    }

    private func acepta(_ g: Int, _ nota: Int) -> Bool {
        if pieza.cualquierTecla { return !(tocadas[g]?.contains(-1) ?? false) }
        return grupos[g].notas.contains(nota) && !(tocadas[g]?.contains(nota) ?? false)
    }

    private func completo(_ g: Int) -> Bool {
        let hechas = tocadas[g] ?? []
        return pieza.cualquierTecla ? hechas.contains(-1) : grupos[g].notas.isSubset(of: hechas)
    }

    private func destello(_ g: Int) {
        guard g < grupos.count else { return }
        for f in grupos[g].figuras { destellos[f] = .red }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            for f in grupos[g].figuras where destellos[f] == .red { destellos[f] = nil }
        }
    }

    private func recibir(_ nota: Int, instante: Double) {
        guard fase == .tocando, !grupos.isEmpty else { return }
        if metronomo {
            recibirConMetronomo(nota, instante)
        } else {
            recibirLibre(nota)
        }
    }

    // Sin metronomo: cada grupo en orden, sin prisa
    private func recibirLibre(_ nota: Int) {
        guard actual < grupos.count else { return }
        if acepta(actual, nota) {
            tocadas[actual, default: []].insert(pieza.cualquierTecla ? -1 : nota)
            if completo(actual) {
                resultados[actual] = .bien
                actual += 1
                fallosGrupo = 0
                mensaje = ""
                actualizarPista()
                if actual >= grupos.count { terminar() }
            }
        } else if !grupos[actual].notas.contains(nota) {
            fallos += 1
            fallosGrupo += 1
            destello(actual)
            mensaje = Explicador.motivo(nota, esperadas: grupos[actual].notas, bemol: pieza.bemoles)
            actualizarPista()
        }
    }

    // Con metronomo: la nota vale si llega cerca de su momento
    private func recibirConMetronomo(_ nota: Int, _ instante: Double) {
        var elegido: Int? = nil
        var mejor = Double.infinity
        for g in grupos.indices where resultados[g] == nil {
            let d = instante - momento(g)
            if d < -margen { break }
            if abs(d) <= margen && acepta(g, nota) && abs(d) < abs(mejor) {
                elegido = g
                mejor = d
            }
        }

        guard let g = elegido else {
            // Antes de que empiece la pieza (durante la cuenta) no cuenta como fallo
            if instante < momento(0) - margen { return }
            fallos += 1
            if let pendiente = grupos.indices.first(where: { resultados[$0] == nil }) {
                destello(pendiente)
                let esperadas = grupos[pendiente].notas
                mensaje = esperadas.contains(nota) || pieza.cualquierTecla
                    ? (instante < momento(pendiente) ? "Demasiado pronto" : "Demasiado tarde")
                    : Explicador.motivo(nota, esperadas: esperadas, bemol: pieza.bemoles)
            }
            return
        }

        if primeraDesviacion[g] == nil { primeraDesviacion[g] = mejor }
        tocadas[g, default: []].insert(pieza.cualquierTecla ? -1 : nota)
        if completo(g) {
            let d = primeraDesviacion[g] ?? mejor
            if abs(d) <= 0.12 {
                resultados[g] = .bien
                mensaje = "¡A tiempo!"
            } else if abs(d) <= 0.24 {
                resultados[g] = .casi
                mensaje = d < 0 ? "Un poco pronto" : "Un poco tarde"
            } else {
                resultados[g] = .mal
                fallos += 1
                mensaje = d < 0 ? "Demasiado pronto" : "Demasiado tarde"
            }
            avanzarActual()
        }
    }

    private func avanzarActual() {
        actual = grupos.indices.first(where: { resultados[$0] == nil }) ?? grupos.count
        actualizarPista()
    }

    private func comprobar(ahora: Double) {
        var cambios = false
        for g in grupos.indices where resultados[g] == nil && ahora > momento(g) + margen {
            resultados[g] = .mal
            fallos += 1
            mensaje = "Se te pasó una nota"
            cambios = true
        }
        if cambios { avanzarActual() }
        if let ultimo = grupos.indices.last, ahora > momento(ultimo) + max(reloj.intervalo, margen) + 0.1,
           grupos.indices.allSatisfy({ resultados[$0] != nil }) {
            terminar()
        }
    }

    private func terminar() {
        reloj.parar()
        pista = []
        if !metronomo {
            mensaje = fallos == 0 ? "¡Perfecto!" : "¡Hecho!"
            fase = .terminada(aprobada: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { alTerminar(fallos) }
            return
        }

        let total = max(grupos.count, 1)
        let aTiempo = resultados.values.filter { $0 != .mal }.count
        let desviaciones = Array(primeraDesviacion.values)
        let media = desviaciones.isEmpty ? 0 : desviaciones.reduce(0, +) / Double(desviaciones.count)
        var texto = "\(aTiempo) de \(total) a tiempo."
        if media < -0.05 { texto += " Tiendes a adelantarte." } else if media > 0.05 { texto += " Tiendes a ir un poco tarde." }
        let aprobada = Double(aTiempo) / Double(total) >= 0.75
        mensaje = aprobada ? "¡Bien! " + texto : texto + " Inténtalo otra vez."
        fase = .terminada(aprobada: aprobada)
        if aprobada {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { alTerminar(fallos) }
        }
    }
}
