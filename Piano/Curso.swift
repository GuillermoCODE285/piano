import Foundation

/// Cuanta ayuda da un ejercicio.
enum Ayuda {
    case guiada      // tecla iluminada + pentagrama
    case pentagrama  // solo la nota en el pentagrama
    case nombre      // solo el nombre ("Toca Do mayor")
}

struct Paso {
    enum Tipo {
        case explicacion(titulo: String, texto: String)
        case tocar(Ayuda)
    }

    var tipo: Tipo
    var notas: [Int] = []
    var clave: Clave = .sol
    var pentagrama = false        // solo en explicaciones: ensenar el pentagrama
    var acorde: String? = nil     // nombre del acorde si son varias notas
    var dedos: String? = nil
    var octavaExacta = true       // en notas sueltas: si vale cualquier octava
}

struct Leccion: Identifiable {
    let id: String
    let titulo: String
    let resumen: String
    /// Teclas que se dibujan (la primera debe ser blanca).
    var desde = 48
    var hasta = 84
    /// Se genera cada vez que empieza la leccion (la practica sale en otro orden).
    let pasos: () -> [Paso]
}

struct Unidad: Identifiable {
    var id: String { titulo }
    let titulo: String
    let lecciones: [Leccion]
}

enum Curso {
    static let unidades: [Unidad] = [
        Unidad(titulo: "Unidad 1 · El teclado", lecciones: [
            Leccion(id: "u1l1", titulo: "Las teclas negras", resumen: "El mapa del teclado y dónde está el Do",
                    desde: 36, hasta: 84, pasos: u1l1),
            Leccion(id: "u1l2", titulo: "El Do central", resumen: "Tu punto de partida y el pentagrama",
                    pasos: u1l2),
            Leccion(id: "u1l3", titulo: "Re y Mi", resumen: "Dos notas nuevas, en el teclado y en la partitura",
                    pasos: u1l3),
        ]),
        Unidad(titulo: "Unidad 2 · Posición de Do", lecciones: [
            Leccion(id: "u2l1", titulo: "Fa y Sol", resumen: "Completa las cinco notas de la mano derecha",
                    pasos: u2l1),
            Leccion(id: "u2l2", titulo: "Los cinco dedos", resumen: "Un dedo para cada tecla",
                    pasos: u2l2),
            Leccion(id: "u2l3", titulo: "Lectura rápida", resumen: "Lee y toca sin ayuda",
                    pasos: u2l3),
        ]),
        Unidad(titulo: "Unidad 3 · Tu primer acorde", lecciones: [
            Leccion(id: "u3l1", titulo: "Do mayor", resumen: "Tres notas a la vez",
                    pasos: u3l1),
            Leccion(id: "u3l2", titulo: "La, Si y Do", resumen: "La octava completa en clave de sol",
                    pasos: u3l2),
            Leccion(id: "u3l3", titulo: "Fa mayor y Sol mayor", resumen: "Los tres acordes de cientos de canciones",
                    pasos: u3l3),
        ]),
        Unidad(titulo: "Unidad 4 · La mano izquierda", lecciones: [
            Leccion(id: "u4l1", titulo: "La clave de fa", resumen: "Do, Re, Mi, Fa y Sol con la izquierda",
                    desde: 36, hasta: 72, pasos: u4l1),
            Leccion(id: "u4l2", titulo: "Acordes con la izquierda", resumen: "Do, Fa y Sol mayor en los graves",
                    desde: 36, hasta: 72, pasos: u4l2),
        ]),
    ]

    static let todas: [Leccion] = unidades.flatMap { $0.lecciones }

    // MARK: - Ayudas para escribir lecciones

    static func explica(_ titulo: String, _ texto: String, notas: [Int] = [],
                        clave: Clave = .sol, pentagrama: Bool = false) -> Paso {
        Paso(tipo: .explicacion(titulo: titulo, texto: texto), notas: notas, clave: clave, pentagrama: pentagrama)
    }

    static func toca(_ nota: Int, _ ayuda: Ayuda, clave: Clave = .sol, dedo: Int? = nil,
                     octavaExacta: Bool = true) -> Paso {
        Paso(tipo: .tocar(ayuda), notas: [nota], clave: clave,
             dedos: dedo.map { "\($0)" }, octavaExacta: octavaExacta)
    }

    static func acorde(_ notas: [Int], _ nombre: String, _ ayuda: Ayuda,
                       clave: Clave = .sol, dedos: String? = nil) -> Paso {
        Paso(tipo: .tocar(ayuda), notas: notas, clave: clave, acorde: nombre, dedos: dedos)
    }

    /// Notas al azar de `grupo`, sin repetir la misma dos veces seguidas.
    static func practica(_ grupo: [Int], veces: Int, _ ayuda: Ayuda = .pentagrama, clave: Clave = .sol) -> [Paso] {
        var pasos: [Paso] = []
        var anterior = -1
        for _ in 0..<veces {
            var nota = grupo.randomElement() ?? 60
            while grupo.count > 1 && nota == anterior { nota = grupo.randomElement() ?? 60 }
            anterior = nota
            pasos.append(toca(nota, ayuda, clave: clave))
        }
        return pasos
    }

    static func practicaAcordes(_ acordes: [([Int], String)], veces: Int, _ ayuda: Ayuda,
                                clave: Clave = .sol) -> [Paso] {
        var pasos: [Paso] = []
        var anterior = ""
        for _ in 0..<veces {
            var elegido = acordes.randomElement()!
            while acordes.count > 1 && elegido.1 == anterior { elegido = acordes.randomElement()! }
            anterior = elegido.1
            pasos.append(acorde(elegido.0, elegido.1, ayuda, clave: clave))
        }
        return pasos
    }

    // Acordes
    static let doMayor = [60, 64, 67]
    static let faMayor = [65, 69, 72]
    static let solMayor = [67, 71, 74]

    // MARK: - Unidad 1

    static func u1l1() -> [Paso] {
        var p: [Paso] = [
            explica("El mapa del teclado",
                    "Las teclas negras van en grupos de dos y de tres, y ese dibujo se repite por todo el piano. Es tu mapa: con él encontrarás cualquier nota sin leer nombres."),
            explica("El Do",
                    "Do es la tecla blanca que está justo a la izquierda de cada grupo de dos negras. Como el dibujo se repite, hay un Do en cada grupo.",
                    notas: [36, 48, 60, 72, 84]),
            toca(60, .guiada),
        ]
        for _ in 0..<4 { p.append(toca(60, .nombre, octavaExacta: false)) }
        return p
    }

    static func u1l2() -> [Paso] {
        var p: [Paso] = [
            explica("El Do central",
                    "El Do que queda más o menos en el centro del piano se llama Do central (Do4). Será tu punto de partida: ahí va el pulgar de la mano derecha.",
                    notas: [60]),
            explica("El pentagrama",
                    "La música se escribe sobre cinco líneas: el pentagrama. Cuanto más arriba está una nota, más aguda suena. El símbolo del principio es la clave de sol, la de la mano derecha.",
                    pentagrama: true),
            explica("El Do central en la partitura",
                    "Se escribe debajo del pentagrama, cruzado por una rayita propia (una línea adicional).",
                    notas: [60], pentagrama: true),
            toca(60, .guiada, dedo: 1),
        ]
        p += practica([60], veces: 3)
        return p
    }

    static func u1l3() -> [Paso] {
        var p: [Paso] = [
            explica("Re",
                    "Re es la tecla blanca que queda entre las dos negras. En el pentagrama cuelga justo debajo de la primera línea. Tócalo con el dedo 2 (índice).",
                    notas: [62], pentagrama: true),
            toca(62, .guiada, dedo: 2),
            explica("Mi",
                    "Mi está a la derecha del grupo de dos negras. En el pentagrama va sobre la primera línea. Dedo 3 (corazón).",
                    notas: [64], pentagrama: true),
            toca(64, .guiada, dedo: 3),
            explica("Ahora sin ayuda",
                    "Lee la nota y tócala. Si fallas dos veces, te enseño dónde está."),
        ]
        p += practica([60, 62, 64], veces: 9)
        return p
    }

    // MARK: - Unidad 2

    static func u2l1() -> [Paso] {
        var p: [Paso] = [
            explica("Fa",
                    "Fa es la tecla blanca a la izquierda del grupo de tres negras. En el pentagrama ocupa el primer espacio. Dedo 4 (anular).",
                    notas: [65], pentagrama: true),
            toca(65, .guiada, dedo: 4),
            explica("Sol",
                    "Sol está entre la primera y la segunda negra del grupo de tres. En el pentagrama, sobre la segunda línea: la línea donde se enrosca la clave de sol. Dedo 5 (meñique).",
                    notas: [67], pentagrama: true),
            toca(67, .guiada, dedo: 5),
        ]
        p += practica([60, 62, 64, 65, 67], veces: 10)
        return p
    }

    static func u2l2() -> [Paso] {
        let notas = [60, 62, 64, 65, 67]
        var p: [Paso] = [
            explica("Posición de Do",
                    "Pulgar (1) en Do, índice (2) en Re, corazón (3) en Mi, anular (4) en Fa y meñique (5) en Sol. Cada dedo se queda encima de su tecla: así no tendrás que mirar.",
                    notas: notas),
        ]
        for (i, nota) in notas.enumerated() { p.append(toca(nota, .guiada, dedo: i + 1)) }
        p.append(explica("Ahora de bajada", "Del meñique al pulgar, leyendo el pentagrama."))
        for (i, nota) in notas.enumerated().reversed() { p.append(toca(nota, .pentagrama, dedo: i + 1)) }
        p.append(explica("Otra vez de subida", "Sin mirar los dedos, solo la partitura."))
        for nota in notas { p.append(toca(nota, .pentagrama)) }
        return p
    }

    static func u2l3() -> [Paso] {
        var p: [Paso] = [
            explica("Lectura rápida",
                    "Doce notas seguidas, solo con el pentagrama. Mantén la mano en posición de Do y deja que cada dedo encuentre su tecla."),
        ]
        p += practica([60, 62, 64, 65, 67], veces: 12)
        return p
    }

    // MARK: - Unidad 3

    static func u3l1() -> [Paso] {
        var p: [Paso] = [
            explica("Qué es un acorde",
                    "Un acorde son varias notas tocadas a la vez. El más importante es Do mayor: Do, Mi y Sol. En la partitura se escriben una encima de otra.",
                    notas: doMayor, pentagrama: true),
            explica("Cómo tocarlo",
                    "Con la mano en posición de Do, baja a la vez los dedos 1, 3 y 5. Las tres teclas tienen que sonar juntas.",
                    notas: doMayor),
            acorde(doMayor, "Do mayor", .guiada, dedos: "1 · 3 · 5"),
            acorde(doMayor, "Do mayor", .pentagrama),
            acorde(doMayor, "Do mayor", .pentagrama),
        ]
        p.append(explica("Solo con el nombre", "Ahora te digo el nombre del acorde y tú lo tocas."))
        p.append(acorde(doMayor, "Do mayor", .nombre))
        p.append(acorde(doMayor, "Do mayor", .nombre))
        return p
    }

    static func u3l2() -> [Paso] {
        var p: [Paso] = [
            explica("Más allá del meñique",
                    "Por encima de Sol siguen La (segundo espacio), Si (tercera línea) y Do (tercer espacio). Ese Do es Do5: una octava por encima del Do central.",
                    notas: [69, 71, 72], pentagrama: true),
            toca(69, .guiada),
            toca(71, .guiada),
            toca(72, .guiada),
        ]
        p += practica([60, 62, 64, 65, 67, 69, 71, 72], veces: 12)
        return p
    }

    static func u3l3() -> [Paso] {
        var p: [Paso] = [
            explica("Fa mayor",
                    "Fa, La y Do. Es el mismo dibujo que Do mayor (una tecla sí, una no, una sí), empezando en Fa.",
                    notas: faMayor, pentagrama: true),
            acorde(faMayor, "Fa mayor", .guiada, dedos: "1 · 3 · 5"),
            explica("Sol mayor",
                    "Sol, Si y Re. Otra vez el mismo dibujo, empezando en Sol.",
                    notas: solMayor, pentagrama: true),
            acorde(solMayor, "Sol mayor", .guiada, dedos: "1 · 3 · 5"),
            explica("Mezcla", "Te digo el nombre y tú lo tocas. Mueve la mano entera de un acorde a otro."),
        ]
        let tres = [(doMayor, "Do mayor"), (faMayor, "Fa mayor"), (solMayor, "Sol mayor")]
        p += practicaAcordes(tres, veces: 6, .nombre)
        p.append(explica("Leyendo acordes", "Ahora los mismos acordes en la partitura."))
        p += practicaAcordes(tres, veces: 4, .pentagrama)
        return p
    }

    // MARK: - Unidad 4

    static func u4l1() -> [Paso] {
        let notas = [48, 50, 52, 53, 55]
        var p: [Paso] = [
            explica("La clave de fa",
                    "La mano izquierda lee en otro pentagrama, con la clave de fa. Sus dos puntos rodean la cuarta línea: esa línea es Fa (Fa3).",
                    notas: [53], clave: .fa, pentagrama: true),
            explica("Do3",
                    "Do3 está una octava por debajo del Do central. En clave de fa va en el segundo espacio. Pon ahí el meñique (5) de la mano izquierda: en las dos manos el pulgar es el 1.",
                    notas: [48], clave: .fa, pentagrama: true),
        ]
        for (i, nota) in notas.enumerated() { p.append(toca(nota, .guiada, clave: .fa, dedo: 5 - i)) }
        p += practica(notas, veces: 10, clave: .fa)
        return p
    }

    static func u4l2() -> [Paso] {
        let doBajo = [48, 52, 55]
        let faBajo = [41, 45, 48]
        let solBajo = [43, 47, 50]
        var p: [Paso] = [
            explica("Do mayor en los graves",
                    "Los acordes son los mismos en la mano izquierda: Do3, Mi3 y Sol3, con los dedos 5, 3 y 1.",
                    notas: doBajo, clave: .fa, pentagrama: true),
            acorde(doBajo, "Do mayor", .guiada, clave: .fa, dedos: "5 · 3 · 1"),
            explica("Fa y Sol mayor",
                    "Baja la mano: Fa mayor (Fa, La, Do) y Sol mayor (Sol, Si, Re), con el mismo dibujo.",
                    notas: faBajo + solBajo),
            acorde(faBajo, "Fa mayor", .guiada, clave: .fa, dedos: "5 · 3 · 1"),
            acorde(solBajo, "Sol mayor", .guiada, clave: .fa, dedos: "5 · 3 · 1"),
        ]
        let tres = [(doBajo, "Do mayor"), (faBajo, "Fa mayor"), (solBajo, "Sol mayor")]
        p += practicaAcordes(tres, veces: 6, .pentagrama, clave: .fa)
        return p
    }
}
