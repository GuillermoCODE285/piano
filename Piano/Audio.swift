import AVFoundation
import QuartzCore

/// Motor de sonido compartido: clics del metronomo y notas para los ejercicios de oido.
final class Audio {
    static let compartido = Audio()

    let motor = AVAudioEngine()
    let clics = AVAudioPlayerNode()
    let notas = AVAudioPlayerNode()
    let formato = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var montado = false

    func preparar() {
        if !montado {
            let sesion = AVAudioSession.sharedInstance()
            try? sesion.setCategory(.playback, options: [.mixWithOthers])
            try? sesion.setActive(true)
            motor.attach(clics)
            motor.attach(notas)
            motor.connect(clics, to: motor.mainMixerNode, format: formato)
            motor.connect(notas, to: motor.mainMixerNode, format: formato)
            montado = true
        }
        if !motor.isRunning { try? motor.start() }
    }

    /// Lo que tarda el sonido en salir por el altavoz o los auriculares.
    var latencia: Double {
        let sesion = AVAudioSession.sharedInstance()
        return sesion.outputLatency + sesion.ioBufferDuration
    }

    func bufferVacio(muestras: Int) -> AVAudioPCMBuffer {
        let buffer = AVAudioPCMBuffer(pcmFormat: formato, frameCapacity: AVAudioFrameCount(muestras))!
        buffer.frameLength = AVAudioFrameCount(muestras)
        let datos = buffer.floatChannelData![0]
        for i in 0..<muestras { datos[i] = 0 }
        return buffer
    }
}

/// Metronomo: un compas de clics que se repite (el primero mas agudo).
/// Todos los tiempos estan en el reloj de `CACurrentMediaTime()`, el mismo que las teclas MIDI.
final class Metronomo: ObservableObject {
    @Published private(set) var sonando = false
    /// Momento en que suena (ya en el altavoz) el primer clic.
    private(set) var inicio: Double = 0
    private(set) var bpm: Double = 60
    private(set) var compas = 4

    var intervalo: Double { 60 / bpm }

    /// Pulso (desde el primer clic, con decimales) en el instante `t`.
    func pulso(en t: Double) -> Double {
        (t - inicio) / intervalo
    }

    @discardableResult
    func empezar(bpm: Double, compas: Int) -> Double {
        let audio = Audio.compartido
        audio.preparar()
        parar()
        self.bpm = bpm
        self.compas = compas

        let frecuenciaMuestreo = audio.formato.sampleRate
        let porPulso = Int(frecuenciaMuestreo * 60 / bpm)
        let buffer = audio.bufferVacio(muestras: porPulso * compas)
        let datos = buffer.floatChannelData![0]
        for k in 0..<compas {
            escribirClic(datos + k * porPulso, hueco: porPulso, fuerte: k == 0, frecuenciaMuestreo: frecuenciaMuestreo)
        }

        let arranque = mach_absolute_time() + AVAudioTime.hostTime(forSeconds: 0.3)
        audio.clics.scheduleBuffer(buffer, at: AVAudioTime(hostTime: arranque), options: .loops)
        audio.clics.play()
        inicio = AVAudioTime.seconds(forHostTime: arranque) + audio.latencia
        sonando = true
        return inicio
    }

    func parar() {
        Audio.compartido.clics.stop()
        sonando = false
    }

    private func escribirClic(_ destino: UnsafeMutablePointer<Float>, hueco: Int, fuerte: Bool, frecuenciaMuestreo: Double) {
        let muestras = min(Int(frecuenciaMuestreo * 0.035), hueco)
        let frecuencia = fuerte ? 1_760.0 : 1_320.0
        let volumen = fuerte ? 0.9 : 0.55
        for i in 0..<muestras {
            let t = Double(i) / frecuenciaMuestreo
            destino[i] = Float(sin(2 * Double.pi * frecuencia * t) * exp(-t * 110) * volumen)
        }
    }
}

/// Toca notas con un sonido sencillo (para los ejercicios de oido).
enum Sintetizador {
    static func tocar(_ notas: [Int], separadas: Bool) {
        let audio = Audio.compartido
        audio.preparar()
        let frecuenciaMuestreo = audio.formato.sampleRate
        let separacion = separadas ? 0.75 : 0
        let duracion = 1.6
        let total = Int(frecuenciaMuestreo * (duracion + separacion * Double(max(notas.count - 1, 0))))
        let buffer = audio.bufferVacio(muestras: total)
        let datos = buffer.floatChannelData![0]
        let volumen = 0.22 / Double(separadas ? 1 : max(notas.count, 1)).squareRoot()

        for (k, nota) in notas.enumerated() {
            let frecuencia = 440 * pow(2, Double(nota - 69) / 12)
            let desplazamiento = Int(Double(k) * separacion * frecuenciaMuestreo)
            for i in 0..<Int(duracion * frecuenciaMuestreo) where desplazamiento + i < total {
                let t = Double(i) / frecuenciaMuestreo
                let envolvente = exp(-t * 2.8) * min(1, t * 300)
                let w = 2 * Double.pi * frecuencia * t
                let onda = sin(w) + 0.5 * sin(2 * w) + 0.25 * sin(3 * w) + 0.12 * sin(4 * w)
                datos[desplazamiento + i] += Float(onda * envolvente * volumen)
            }
        }

        audio.notas.stop()
        audio.notas.scheduleBuffer(buffer, at: nil)
        audio.notas.play()
    }
}
