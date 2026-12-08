import AVFoundation
import Combine
import CoreMIDI
import Foundation
import QuartzCore

/// Escucha todos los teclados MIDI conectados y publica las notas que estan pulsadas.
final class MIDIManager: ObservableObject {
    @Published private(set) var notasPulsadas: Set<UInt8> = []
    @Published private(set) var dispositivos: [String] = []
    @Published private(set) var registro: [String] = []

    /// Avisa de cada tecla que se pulsa (en el hilo principal, despues de actualizar `notasPulsadas`).
    /// `instante` va en el reloj de `CACurrentMediaTime()` (el mismo que el metronomo).
    let pulsaciones = PassthroughSubject<(nota: UInt8, instante: Double), Never>()

    private var cliente = MIDIClientRef()
    private var puerto = MIDIPortRef()
    private var conectadas: Set<MIDIEndpointRef> = []

    init() {
        arrancar()
    }

    // MARK: - Conexion

    private func arrancar() {
        let estadoCliente = MIDIClientCreateWithBlock("Piano" as CFString, &cliente) { [weak self] aviso in
            if aviso.pointee.messageID == .msgSetupChanged {
                DispatchQueue.main.async { self?.conectarFuentes() }
            }
        }
        guard estadoCliente == noErr else {
            anotar("No se pudo crear el cliente MIDI (error \(estadoCliente))")
            return
        }

        let estadoPuerto = MIDIInputPortCreateWithProtocol(cliente, "Entrada" as CFString, ._1_0, &puerto) { [weak self] lista, _ in
            self?.procesar(lista)
        }
        guard estadoPuerto == noErr else {
            anotar("No se pudo crear el puerto de entrada (error \(estadoPuerto))")
            return
        }

        anotar("MIDI preparado")
        conectarFuentes()
    }

    /// Conecta cada fuente MIDI nueva y actualiza la lista de dispositivos.
    func conectarFuentes() {
        var actuales: Set<MIDIEndpointRef> = []
        var nombres: [String] = []

        for i in 0..<MIDIGetNumberOfSources() {
            let fuente = MIDIGetSource(i)
            guard fuente != 0 else { continue }
            actuales.insert(fuente)
            nombres.append(nombre(de: fuente))

            if !conectadas.contains(fuente) {
                let estado = MIDIPortConnectSource(puerto, fuente, nil)
                anotar(estado == noErr
                       ? "Conectado: \(nombre(de: fuente))"
                       : "No se pudo conectar \(nombre(de: fuente)) (error \(estado))")
            }
        }

        if actuales.isEmpty && !conectadas.isEmpty {
            anotar("Teclado desconectado")
            notasPulsadas = []
        }
        conectadas = actuales
        dispositivos = nombres
    }

    private func nombre(de objeto: MIDIObjectRef) -> String {
        var valor: Unmanaged<CFString>?
        if MIDIObjectGetStringProperty(objeto, kMIDIPropertyDisplayName, &valor) == noErr,
           let texto = valor?.takeRetainedValue() {
            return texto as String
        }
        return "Dispositivo MIDI"
    }

    // MARK: - Mensajes

    /// Palabras de 32 bits que ocupa cada tipo de mensaje UMP (indice = tipo).
    private static let palabrasPorTipo = [1, 1, 1, 2, 2, 4, 1, 1, 2, 2, 2, 3, 3, 4, 4, 4]

    private func procesar(_ lista: UnsafePointer<MIDIEventList>) {
        var cambios: [(pulsada: Bool, nota: UInt8, instante: Double)] = []
        let ahora = CACurrentMediaTime()

        for paquete in lista.unsafeSequence() {
            // Momento exacto de la tecla (si el teclado no lo da, ahora mismo)
            let marca = paquete.pointee.timeStamp
            let instante = marca == 0 ? ahora : AVAudioTime.seconds(forHostTime: marca)
            let total = min(Int(paquete.pointee.wordCount), 64)
            withUnsafeBytes(of: paquete.pointee.words) { crudo in
                let palabras = crudo.bindMemory(to: UInt32.self)
                var i = 0
                while i < total {
                    let palabra = palabras[i]
                    let tipo = Int(palabra >> 28)
                    // Tipo 2 = mensaje de canal de MIDI 1.0
                    if tipo == 0x2 {
                        let estado = UInt8((palabra >> 16) & 0xF0)
                        let nota = UInt8((palabra >> 8) & 0x7F)
                        let fuerza = UInt8(palabra & 0x7F)
                        if estado == 0x90 && fuerza > 0 {
                            cambios.append((true, nota, instante))
                        } else if estado == 0x80 || estado == 0x90 {
                            cambios.append((false, nota, instante))
                        }
                    }
                    i += MIDIManager.palabrasPorTipo[tipo]
                }
            }
        }

        guard !cambios.isEmpty else { return }
        DispatchQueue.main.async {
            for cambio in cambios {
                if cambio.pulsada {
                    self.notasPulsadas.insert(cambio.nota)
                    self.pulsaciones.send((nota: cambio.nota, instante: cambio.instante))
                } else {
                    self.notasPulsadas.remove(cambio.nota)
                }
            }
        }
    }

    // MARK: - Registro

    private func anotar(_ texto: String) {
        let hora = DateFormatter.localizedString(from: Date(), dateStyle: .none, timeStyle: .medium)
        let linea = "\(hora)  \(texto)"
        if Thread.isMainThread {
            registro.append(linea)
        } else {
            DispatchQueue.main.async { self.registro.append(linea) }
        }
    }
}
