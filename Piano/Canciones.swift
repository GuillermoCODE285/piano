import AudioToolbox
import Foundation

enum Mano {
    case derecha, izquierda
}

struct NotaCancion {
    let nota: Int
    let inicio: Double     // segundos
    let duracion: Double   // segundos
    let mano: Mano
    var fin: Double { inicio + duracion }
}

struct Cancion: Identifiable {
    let id: String
    let titulo: String
    let detalle: String
    let notas: [NotaCancion]
}

// MARK: - Canciones incluidas (libres de derechos)

extension Cancion {
    /// Melodia escrita como (nota, pulsos) seguidos; nota 0 = silencio.
    private static func linea(_ pasos: [(Int, Double)], bpm: Double, mano: Mano) -> [NotaCancion] {
        let pulso = 60 / bpm
        var instante = 0.0
        var notas: [NotaCancion] = []
        for (nota, pulsos) in pasos {
            if nota > 0 {
                notas.append(NotaCancion(nota: nota, inicio: instante * pulso,
                                         duracion: pulsos * pulso * 0.92, mano: mano))
            }
            instante += pulsos
        }
        return notas
    }

    static let incluidas: [Cancion] = [estrellita, martinillo, himno, cumpleanos]

    static let estrellita: Cancion = {
        let frase1: [(Int, Double)] = [(60, 1), (60, 1), (67, 1), (67, 1), (69, 1), (69, 1), (67, 2),
                                       (65, 1), (65, 1), (64, 1), (64, 1), (62, 1), (62, 1), (60, 2)]
        let frase2: [(Int, Double)] = [(67, 1), (67, 1), (65, 1), (65, 1), (64, 1), (64, 1), (62, 2)]
        return Cancion(id: "estrellita", titulo: "Estrellita", detalle: "Mano derecha · posición de Do y La",
                       notas: linea(frase1 + frase2 + frase2 + frase1, bpm: 96, mano: .derecha))
    }()

    static let martinillo: Cancion = {
        let a: [(Int, Double)] = [(60, 1), (62, 1), (64, 1), (60, 1)]
        let b: [(Int, Double)] = [(64, 1), (65, 1), (67, 2)]
        let c: [(Int, Double)] = [(67, 0.5), (69, 0.5), (67, 0.5), (65, 0.5), (64, 1), (60, 1)]
        let d: [(Int, Double)] = [(60, 1), (55, 1), (60, 2)]
        return Cancion(id: "martinillo", titulo: "Martinillo", detalle: "Mano derecha · tradicional",
                       notas: linea(a + a + b + b + c + c + d + d, bpm: 100, mano: .derecha))
    }()

    static let himno: Cancion = {
        let melodia: [(Int, Double)] = [
            (64, 1), (64, 1), (65, 1), (67, 1),  (67, 1), (65, 1), (64, 1), (62, 1),
            (60, 1), (60, 1), (62, 1), (64, 1),  (64, 1.5), (62, 0.5), (62, 2),
            (64, 1), (64, 1), (65, 1), (67, 1),  (67, 1), (65, 1), (64, 1), (62, 1),
            (60, 1), (60, 1), (62, 1), (64, 1),  (62, 1.5), (60, 0.5), (60, 2),
            (62, 1), (62, 1), (64, 1), (60, 1),  (62, 1), (64, 0.5), (65, 0.5), (64, 1), (60, 1),
            (62, 1), (64, 0.5), (65, 0.5), (64, 1), (62, 1),  (60, 1), (62, 1), (55, 2),
            (64, 1), (64, 1), (65, 1), (67, 1),  (67, 1), (65, 1), (64, 1), (62, 1),
            (60, 1), (60, 1), (62, 1), (64, 1),  (62, 1.5), (60, 0.5), (60, 2),
        ]
        // Mano izquierda: una nota grave por compas (Do o Sol)
        let bajos = [48, 43, 48, 43,  48, 43, 48, 48,  43, 48, 43, 43,  48, 43, 48, 48]
        let izquierda = linea(bajos.map { ($0, 4.0) }, bpm: 104, mano: .izquierda)
        return Cancion(id: "himno", titulo: "Himno de la alegría", detalle: "Beethoven · las dos manos",
                       notas: linea(melodia, bpm: 104, mano: .derecha) + izquierda)
    }()

    static let cumpleanos: Cancion = {
        let melodia: [(Int, Double)] = [
            (67, 0.75), (67, 0.25), (69, 1), (67, 1), (72, 1), (71, 2),
            (67, 0.75), (67, 0.25), (69, 1), (67, 1), (74, 1), (72, 2),
            (67, 0.75), (67, 0.25), (79, 1), (76, 1), (72, 1), (71, 1), (69, 2),
            (77, 0.75), (77, 0.25), (76, 1), (72, 1), (74, 1), (72, 3),
        ]
        return Cancion(id: "cumpleanos", titulo: "Cumpleaños feliz", detalle: "Mano derecha · tradicional",
                       notas: linea(melodia, bpm: 90, mano: .derecha))
    }()
}

// MARK: - Archivos MIDI

enum ErrorMIDI: LocalizedError {
    case noSeLee(OSStatus)
    case sinNotas

    var errorDescription: String? {
        switch self {
        case .noSeLee(let codigo): return "No se pudo leer el archivo MIDI (error \(codigo))."
        case .sinNotas: return "El archivo no tiene notas de piano."
        }
    }
}

extension Cancion {
    /// Lee un .mid. Con varias pistas, la de notas mas agudas es la mano derecha y el resto la izquierda;
    /// con una sola, se reparte por el Do central. Se ignora la bateria (canal 10).
    static func desdeMIDI(_ url: URL) throws -> Cancion {
        let datos = try Data(contentsOf: url)

        var secuenciaOpcional: MusicSequence?
        guard NewMusicSequence(&secuenciaOpcional) == noErr, let secuencia = secuenciaOpcional else {
            throw ErrorMIDI.noSeLee(-1)
        }
        defer { DisposeMusicSequence(secuencia) }

        let estado = MusicSequenceFileLoadData(secuencia, datos as CFData, .midiType, [])
        guard estado == noErr else { throw ErrorMIDI.noSeLee(estado) }

        var numeroPistas: UInt32 = 0
        MusicSequenceGetTrackCount(secuencia, &numeroPistas)

        var porPista: [[(nota: Int, inicio: Double, fin: Double)]] = []
        for indice in 0..<numeroPistas {
            var pistaOpcional: MusicTrack?
            MusicSequenceGetIndTrack(secuencia, indice, &pistaOpcional)
            guard let pista = pistaOpcional else { continue }

            var iteradorOpcional: MusicEventIterator?
            NewMusicEventIterator(pista, &iteradorOpcional)
            guard let iterador = iteradorOpcional else { continue }
            defer { DisposeMusicEventIterator(iterador) }

            var notas: [(nota: Int, inicio: Double, fin: Double)] = []
            var hay: DarwinBoolean = false
            MusicEventIteratorHasCurrentEvent(iterador, &hay)
            while hay.boolValue {
                var instante: MusicTimeStamp = 0
                var tipo: MusicEventType = 0
                var datosEvento: UnsafeRawPointer?
                var tamano: UInt32 = 0
                MusicEventIteratorGetEventInfo(iterador, &instante, &tipo, &datosEvento, &tamano)

                if tipo == MusicEventType(kMusicEventType_MIDINoteMessage), let datosEvento {
                    let mensaje = datosEvento.assumingMemoryBound(to: MIDINoteMessage.self).pointee
                    if mensaje.channel != 9 {
                        var inicio: Float64 = 0
                        var fin: Float64 = 0
                        MusicSequenceGetSecondsForBeats(secuencia, instante, &inicio)
                        MusicSequenceGetSecondsForBeats(secuencia, instante + MusicTimeStamp(mensaje.duration), &fin)
                        notas.append((Int(mensaje.note), inicio, fin))
                    }
                }
                MusicEventIteratorNextEvent(iterador)
                MusicEventIteratorHasCurrentEvent(iterador, &hay)
            }
            if !notas.isEmpty { porPista.append(notas) }
        }

        guard !porPista.isEmpty else { throw ErrorMIDI.sinNotas }

        // Que pista es cada mano
        var resultado: [NotaCancion] = []
        if porPista.count == 1 {
            for n in porPista[0] {
                resultado.append(NotaCancion(nota: n.nota, inicio: n.inicio, duracion: n.fin - n.inicio,
                                             mano: n.nota >= 60 ? .derecha : .izquierda))
            }
        } else {
            let medias = porPista.map { pista in Double(pista.map { $0.nota }.reduce(0, +)) / Double(pista.count) }
            let derecha = medias.firstIndex(of: medias.max() ?? 0) ?? 0
            for (i, pista) in porPista.enumerated() {
                for n in pista {
                    resultado.append(NotaCancion(nota: n.nota, inicio: n.inicio, duracion: n.fin - n.inicio,
                                                 mano: i == derecha ? .derecha : .izquierda))
                }
            }
        }

        // Quitar el silencio del principio y evitar notas demasiado cortas para verse
        let primera = resultado.map { $0.inicio }.min() ?? 0
        let notas = resultado
            .filter { (21...108).contains($0.nota) }
            .map { NotaCancion(nota: $0.nota, inicio: $0.inicio - primera, duracion: max($0.duracion, 0.06), mano: $0.mano) }
            .sorted { $0.inicio < $1.inicio }
        guard !notas.isEmpty else { throw ErrorMIDI.sinNotas }

        let nombre = url.deletingPathExtension().lastPathComponent
        let manos = Set(notas.map { $0.mano == .derecha ? 1 : 2 }).count == 2 ? "las dos manos" : "una mano"
        return Cancion(id: "archivo:" + url.lastPathComponent, titulo: nombre,
                       detalle: "\(notas.count) notas · \(manos)", notas: notas)
    }
}

/// Tus archivos .mid, guardados en la carpeta de la app (visible en Archivos → En mi iPhone → Piano).
final class BibliotecaCanciones: ObservableObject {
    @Published private(set) var archivos: [URL] = []

    private let carpeta = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]

    init() {
        recargar()
    }

    func recargar() {
        let todos = (try? FileManager.default.contentsOfDirectory(at: carpeta, includingPropertiesForKeys: nil)) ?? []
        archivos = todos
            .filter { ["mid", "midi"].contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
    }

    /// Copia los archivos elegidos a la carpeta de la app. Devuelve un texto de error si alguno falla.
    func importar(_ urls: [URL]) -> String? {
        var fallos: [String] = []
        for url in urls {
            let acceso = url.startAccessingSecurityScopedResource()
            defer { if acceso { url.stopAccessingSecurityScopedResource() } }
            let destino = carpeta.appendingPathComponent(url.lastPathComponent)
            do {
                if FileManager.default.fileExists(atPath: destino.path) {
                    try FileManager.default.removeItem(at: destino)
                }
                try FileManager.default.copyItem(at: url, to: destino)
            } catch {
                fallos.append(url.lastPathComponent)
            }
        }
        recargar()
        return fallos.isEmpty ? nil : "No se pudieron añadir: " + fallos.joined(separator: ", ")
    }

    func borrar(_ posiciones: IndexSet) {
        for i in posiciones {
            try? FileManager.default.removeItem(at: archivos[i])
        }
        recargar()
    }
}
