import QuartzCore
import SwiftUI

/// Mueve el tiempo de una cancion y comprueba lo que se toca.
final class Reproductor: ObservableObject {
    enum Modo: String, CaseIterable, Identifiable {
        case espera = "Espera"   // se para hasta que tocas la nota
        case ritmo = "Ritmo"     // sigue al ritmo y cuenta aciertos
        var id: String { rawValue }
    }

    enum Manos: String, CaseIterable, Identifiable {
        case derecha = "Derecha", izquierda = "Izquierda", ambas = "Las dos"
        var id: String { rawValue }
    }

    let cancion: Cancion
    /// Teclas que se dibujan (de un Do a un Si, al menos tres octavas).
    let desde: Int
    let hasta: Int

    @Published private(set) var notas: [NotaCancion] = []
    @Published private(set) var tiempo: Double = 0
    @Published private(set) var tocando = false
    @Published private(set) var terminada = false
    @Published private(set) var acertadas: Set<Int> = []
    @Published private(set) var perdidas: Set<Int> = []
    @Published private(set) var errores = 0
    @Published private(set) var errorNota: Int?

    @Published var modo: Modo = .espera { didSet { reiniciar() } }
    @Published var manos: Manos = .derecha { didSet { reiniciar() } }
    @Published var soloMelodia = false { didSet { reiniciar() } }
    @Published var velocidad: Double = 0.75

    /// Segundos de cancion antes de la primera nota.
    let entrada = 2.0
    /// Margen para dar por buena una nota en modo ritmo (segundos reales).
    private let margen = 0.25

    private(set) var activas: Set<Int> = []
    private var ordenActivas: [Int] = []
    private var grupos: [[Int]] = []
    private var siguienteGrupo = 0
    private var siguientePerdida = 0
    private var enlace: CADisplayLink?
    private var ultimo: CFTimeInterval = 0

    var tieneDosManos: Bool {
        cancion.notas.contains { $0.mano == .derecha } && cancion.notas.contains { $0.mano == .izquierda }
    }

    var duracion: Double { notas.map { $0.fin }.max() ?? 0 }
    var totalActivas: Int { ordenActivas.count }
    var alPrincipio: Bool { !tocando && tiempo <= -entrada }

    init(cancion: Cancion) {
        self.cancion = cancion
        let alturas = cancion.notas.map { $0.nota }
        var bajo = ((alturas.min() ?? 60) / 12) * 12
        var alto = ((alturas.max() ?? 71) / 12) * 12 + 11
        while alto - bajo < 35 {
            if bajo >= 36 { bajo -= 12 }
            if alto - bajo < 35 { alto += 12 }
        }
        desde = bajo
        hasta = alto
        if !cancion.notas.contains(where: { $0.mano == .derecha }) { manos = .izquierda }
        reiniciar()
    }

    deinit {
        enlace?.invalidate()
    }

    // MARK: - Control

    func alternar() {
        tocando ? pausar() : empezar()
    }

    func empezar() {
        if terminada { reiniciar() }
        guard enlace == nil else { return }
        ultimo = 0
        let nuevo = CADisplayLink(target: Disparador(self), selector: #selector(Disparador.tic(_:)))
        nuevo.add(to: .main, forMode: .common)
        enlace = nuevo
        tocando = true
    }

    func pausar() {
        enlace?.invalidate()
        enlace = nil
        tocando = false
    }

    func reiniciar() {
        pausar()
        notas = soloMelodia ? melodia(cancion.notas) : cancion.notas
        ordenActivas = notas.indices
            .filter { esActiva(notas[$0]) }
            .sorted { notas[$0].inicio < notas[$1].inicio }
        activas = Set(ordenActivas)

        grupos = []
        for i in ordenActivas {
            if let primero = grupos.last?.first, notas[i].inicio - notas[primero].inicio < 0.04 {
                grupos[grupos.count - 1].append(i)
            } else {
                grupos.append([i])
            }
        }

        siguienteGrupo = 0
        siguientePerdida = 0
        acertadas = []
        perdidas = []
        errores = 0
        errorNota = nil
        terminada = false
        tiempo = -entrada
    }

    private func esActiva(_ nota: NotaCancion) -> Bool {
        if soloMelodia { return nota.mano == .derecha }
        switch manos {
        case .ambas: return true
        case .derecha: return nota.mano == .derecha
        case .izquierda: return nota.mano == .izquierda
        }
    }

    /// Solo la nota mas aguda de cada momento de la mano derecha.
    private func melodia(_ lista: [NotaCancion]) -> [NotaCancion] {
        var resultado: [NotaCancion] = []
        for nota in lista.filter({ $0.mano == .derecha }).sorted(by: { $0.inicio < $1.inicio }) {
            if let ultima = resultado.last, abs(nota.inicio - ultima.inicio) < 0.04 {
                if nota.nota > ultima.nota { resultado[resultado.count - 1] = nota }
            } else {
                resultado.append(nota)
            }
        }
        return resultado
    }

    // MARK: - Tiempo

    fileprivate func tic(_ enlace: CADisplayLink) {
        let ahora = enlace.timestamp
        let dt = ultimo == 0 ? 0 : min(ahora - ultimo, 0.1)
        ultimo = ahora

        var nuevo = tiempo + dt * velocidad
        if modo == .espera, siguienteGrupo < grupos.count {
            let inicio = notas[grupos[siguienteGrupo][0]].inicio
            if nuevo > inicio { nuevo = inicio }
        }
        if modo == .ritmo {
            let limite = margen * velocidad
            while siguientePerdida < ordenActivas.count,
                  notas[ordenActivas[siguientePerdida]].inicio + limite < nuevo {
                let i = ordenActivas[siguientePerdida]
                if !acertadas.contains(i) { perdidas.insert(i) }
                siguientePerdida += 1
            }
        }
        tiempo = nuevo

        if tiempo >= duracion + 0.5 {
            pausar()
            terminada = true
        }
    }

    // MARK: - Teclas

    func pulsar(_ nota: Int) {
        guard tocando else { return }
        switch modo {
        case .espera:
            guard siguienteGrupo < grupos.count else { return }
            let grupo = grupos[siguienteGrupo]
            if let i = grupo.first(where: { notas[$0].nota == nota && !acertadas.contains($0) }) {
                acertadas.insert(i)
                if grupo.allSatisfy({ acertadas.contains($0) }) { siguienteGrupo += 1 }
            } else if !grupo.contains(where: { notas[$0].nota == nota }) {
                fallo(nota)
            }
        case .ritmo:
            let limite = margen * velocidad
            if let i = ordenActivas.first(where: {
                notas[$0].nota == nota && !acertadas.contains($0) && !perdidas.contains($0)
                    && abs(notas[$0].inicio - tiempo) <= limite
            }) {
                acertadas.insert(i)
            } else {
                fallo(nota)
            }
        }
    }

    private func fallo(_ nota: Int) {
        errores += 1
        errorNota = nota
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            if self?.errorNota == nota { self?.errorNota = nil }
        }
    }
}

/// Evita que CADisplayLink retenga al reproductor.
private final class Disparador: NSObject {
    weak var dueno: Reproductor?

    init(_ dueno: Reproductor) {
        self.dueno = dueno
    }

    @objc func tic(_ enlace: CADisplayLink) {
        dueno?.tic(enlace)
    }
}
