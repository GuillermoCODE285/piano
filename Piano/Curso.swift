import Foundation

// Temario inspirado en el de madiers/piano-midi (licencia MIT, https://github.com/madiers/piano-midi),
// adaptado a un teclado de 88 teclas y escrito de nuevo en espanol.

/// Cuanta ayuda da un ejercicio.
enum Ayuda {
    case guiada      // tecla iluminada + partitura
    case pentagrama  // solo la partitura
    case nombre      // solo el nombre / de memoria
}

struct Pregunta {
    var texto: String
    var opciones: [String]
    var correcta: Int
    var sonido: [Int] = []
    var separadas = true
}

/// Varias figuras seguidas para tocar, con o sin metronomo.
struct Pieza {
    var derecha: [Figura] = []
    var izquierda: [Figura] = []
    var compas = 4
    var bpm: Double = 66
    var armadura = 0
    var bemoles = false
    var cualquierTecla = false     // ejercicios de ritmo: vale cualquier tecla

    var partitura: Partitura {
        Partitura(derecha: derecha, izquierda: izquierda, compas: compas, mostrarCompas: true,
                  armadura: armadura, bemoles: bemoles)
    }

    struct Grupo {
        var pulso: Double
        var notas: Set<Int>
        var figuras: [Int]
    }

    /// Lo que hay que tocar a la vez en cada momento, en orden.
    func grupos() -> [Grupo] {
        var lista: [Grupo] = []
        func anadir(_ figuras: [Figura], base: Int) {
            var pulso = 0.0
            for (i, figura) in figuras.enumerated() {
                if !figura.notas.isEmpty {
                    if let k = lista.firstIndex(where: { abs($0.pulso - pulso) < 0.001 }) {
                        lista[k].notas.formUnion(figura.notas)
                        lista[k].figuras.append(base + i)
                    } else {
                        lista.append(Grupo(pulso: pulso, notas: Set(figura.notas), figuras: [base + i]))
                    }
                }
                pulso += figura.pulsos
            }
        }
        anadir(derecha, base: 0)
        anadir(izquierda, base: Partitura.baseIzquierda)
        return lista.sorted { $0.pulso < $1.pulso }
    }
}

struct Paso {
    enum Tipo {
        case explicacion(titulo: String, texto: String)
        case tocar(Ayuda)
        case pieza(Pieza, metronomo: Bool, ayuda: Ayuda)
        case pregunta(Pregunta)
    }

    var tipo: Tipo
    var notas: [Int] = []
    var clave: Clave = .sol
    var pentagrama = false        // en explicaciones y preguntas: ensenar las notas en la partitura
    var acorde: String? = nil     // nombre del acorde si son varias notas
    var dedos: String? = nil
    var octavaExacta = true       // en notas sueltas: si vale cualquier octava
    var enunciado: String? = nil  // texto propio en vez del automatico
    var cualquierTecla = false
    var cualquieraDe = false      // vale cualquiera de `notas` (en cualquier octava)
    var bemol = false             // escribir y nombrar las negras como bemoles
    var armadura = 0
    var doble = false             // pentagrama doble
    var melodia = false           // ensenar `notas` una detras de otra (no a la vez)
    var acordeExacto = false      // en acordes: exactamente esas teclas (inversiones, intervalos)

    /// Lo que se dibuja para este paso.
    var partitura: Partitura {
        if melodia { return .melodia(notas, clave: clave, bemoles: bemol) }
        return .nota(notas, clave: clave, bemoles: bemol, armadura: armadura, doble: doble)
    }
}

struct Leccion: Identifiable {
    let id: String
    let titulo: String
    let resumen: String
    /// Teclas que se dibujan (la primera debe ser blanca).
    var desde = 36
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
    static let todas: [Leccion] = unidades.flatMap { $0.lecciones }

    static let unidades: [Unidad] = [
        Unidad(titulo: "Unidad 1 · Primeros pasos", lecciones: [
            Leccion(id: "postura", titulo: "Antes de empezar", resumen: "Postura, la mano y los números de los dedos", pasos: postura),
            Leccion(id: "u1l1", titulo: "Los grupos de teclas negras", resumen: "El mapa del teclado", pasos: gruposNegras),
            Leccion(id: "do-fa-si", titulo: "Do, Fa y Si por el dibujo", resumen: "Tres notas que se encuentran solas", pasos: doFaSi),
            Leccion(id: "teclas-blancas", titulo: "Todas las teclas blancas", resumen: "Do, Re, Mi, Fa, Sol, La, Si", pasos: teclasBlancas),
            Leccion(id: "octavas", titulo: "Encuentra tu octava", resumen: "Do3, Do4, Do5… y el Do central", pasos: octavas),
        ]),
        Unidad(titulo: "Unidad 2 · Ritmo", lecciones: [
            Leccion(id: "pulso", titulo: "Pulso, compás y 4/4", resumen: "Toca con el metrónomo", desde: 48, hasta: 72, pasos: pulso),
            Leccion(id: "negras", titulo: "Negras y silencios", resumen: "Un pulso tocando, un pulso callado", desde: 48, hasta: 72, pasos: negras),
            Leccion(id: "blancas-redondas", titulo: "Blancas y redondas", resumen: "Notas de dos y cuatro pulsos", desde: 48, hasta: 72, pasos: blancasRedondas),
            Leccion(id: "ritmos-mezclados", titulo: "Ritmos mezclados", resumen: "Todo lo anterior junto", desde: 48, hasta: 72, pasos: ritmosMezclados),
            Leccion(id: "tres-cuartos", titulo: "El compás de 3/4", resumen: "Un-dos-tres, como un vals", desde: 48, hasta: 72, pasos: tresCuartos),
        ]),
        Unidad(titulo: "Unidad 3 · Mano derecha en posición de Do", lecciones: [
            Leccion(id: "primera-pieza", titulo: "Tu primera pieza", resumen: "Una sola nota, con ritmo", desde: 48, hasta: 79, pasos: primeraPieza),
            Leccion(id: "u2l2", titulo: "Posición de Do", resumen: "Un dedo para cada tecla", desde: 48, hasta: 79, pasos: posicionDo),
            Leccion(id: "secuencias-dedos", titulo: "Secuencias de dedos", resumen: "Lee el número de dedo", desde: 48, hasta: 79, pasos: secuenciasDedos),
            Leccion(id: "pasos-saltos", titulo: "Pasos, saltos y repeticiones", resumen: "Cómo se mueven las notas", desde: 48, hasta: 79, pasos: pasosSaltos),
            Leccion(id: "piezas-derecha", titulo: "Piezas con la derecha", resumen: "Martinillo y el Himno de la alegría", desde: 48, hasta: 79, pasos: piezasDerecha),
            Leccion(id: "pieza-tres-cuartos", titulo: "Una pieza en 3/4", resumen: "Un vals sencillo", desde: 48, hasta: 79, pasos: piezaTresCuartos),
        ]),
        Unidad(titulo: "Unidad 4 · Mano izquierda en posición de Do", lecciones: [
            Leccion(id: "u4l1", titulo: "Posición de Do con la izquierda", resumen: "Meñique en Do3", desde: 36, hasta: 67, pasos: posicionIzquierda),
            Leccion(id: "secuencias-izquierda", titulo: "Secuencias con la izquierda", resumen: "Dedos de la mano izquierda", desde: 36, hasta: 67, pasos: secuenciasIzquierda),
            Leccion(id: "piezas-izquierda", titulo: "Piezas con la izquierda", resumen: "La melodía en los graves", desde: 36, hasta: 67, pasos: piezasIzquierda),
            Leccion(id: "manos-turnos", titulo: "Manos por turnos", resumen: "Primero una, luego la otra", desde: 36, hasta: 72, pasos: manosTurnos),
        ]),
        Unidad(titulo: "Unidad 5 · Leer partitura", lecciones: [
            Leccion(id: "lineas-espacios", titulo: "Líneas y espacios", resumen: "Dónde se escriben las notas", desde: 48, hasta: 84, pasos: lineasEspacios),
            Leccion(id: "u1l2", titulo: "Referencia 1: el Do central", resumen: "Tu primera nota de referencia", desde: 48, hasta: 72, pasos: doCentral),
            Leccion(id: "u1l3", titulo: "Do, Re y Mi en clave de sol", resumen: "Leer las tres primeras notas", desde: 48, hasta: 72, pasos: doReMi),
            Leccion(id: "u2l1", titulo: "Referencia 2: el Sol de la clave", resumen: "Fa, Sol y La", desde: 48, hasta: 79, pasos: referenciaSol),
            Leccion(id: "u3l2", titulo: "La octava completa", resumen: "La, Si y Do5", desde: 48, hasta: 84, pasos: octavaCompleta),
            Leccion(id: "referencia-fa", titulo: "Referencia 3: el Fa de la clave de fa", resumen: "Leer en los graves", desde: 36, hasta: 67, pasos: referenciaFa),
            Leccion(id: "dos-claves", titulo: "Las dos claves a la vez", resumen: "Pentagrama doble", desde: 36, hasta: 84, pasos: dosClaves),
            Leccion(id: "piezas-doble", titulo: "Piezas en pentagrama doble", resumen: "Leer y tocar con las dos manos", desde: 36, hasta: 79, pasos: piezasDoble),
        ]),
        Unidad(titulo: "Unidad 6 · Intervalos", lecciones: [
            Leccion(id: "segundas-terceras", titulo: "Segundas y terceras", resumen: "La distancia entre dos notas", desde: 48, hasta: 84, pasos: segundasTerceras),
            Leccion(id: "paso-salto", titulo: "¿Paso o salto?", resumen: "Reconocerlo de un vistazo", desde: 48, hasta: 84, pasos: pasoOSalto),
            Leccion(id: "cuartas-quintas", titulo: "Cuartas y quintas", resumen: "Intervalos más grandes", desde: 48, hasta: 84, pasos: cuartasQuintas),
            Leccion(id: "intervalos-oido", titulo: "Intervalos de oído", resumen: "Escucha y reconoce", desde: 48, hasta: 84, pasos: intervalosOido),
            Leccion(id: "intervalos-armonicos", titulo: "Intervalos armónicos", resumen: "Dos notas a la vez", desde: 48, hasta: 84, pasos: intervalosArmonicos),
        ]),
        Unidad(titulo: "Unidad 7 · Articulación y corcheas", lecciones: [
            Leccion(id: "legato-staccato", titulo: "Legato y staccato", resumen: "Notas unidas y notas sueltas", desde: 48, hasta: 79, pasos: legatoStaccato),
            Leccion(id: "repaso-lectura", titulo: "Repaso de lectura", resumen: "Control: las dos claves", desde: 36, hasta: 84, pasos: repasoLectura),
            Leccion(id: "corcheas", titulo: "Corcheas", resumen: "Dos notas por pulso", desde: 48, hasta: 72, pasos: corcheas),
            Leccion(id: "dos-cuartos", titulo: "El 2/4 y la anacrusa", resumen: "Marchas y canciones que empiezan antes", desde: 48, hasta: 84, pasos: dosCuartos),
            Leccion(id: "todas-figuras", titulo: "Todas las figuras juntas", resumen: "Leer ritmo y notas a la vez", desde: 48, hasta: 79, pasos: todasFiguras),
        ]),
        Unidad(titulo: "Unidad 8 · Manos juntas", lecciones: [
            Leccion(id: "manos-juntas", titulo: "Manos juntas", resumen: "Una nota larga y una melodía", desde: 36, hasta: 79, pasos: manosJuntas),
            Leccion(id: "melodia-acompanamiento", titulo: "Melodía y acompañamiento", resumen: "El Himno con las dos manos", desde: 36, hasta: 79, pasos: melodiaAcompanamiento),
        ]),
        Unidad(titulo: "Unidad 9 · Sostenidos y bemoles", lecciones: [
            Leccion(id: "semitonos", titulo: "Tonos y semitonos", resumen: "Las distancias del piano", desde: 48, hasta: 84, pasos: semitonos),
            Leccion(id: "sostenidos-bemoles", titulo: "Sostenidos y bemoles", resumen: "Los nombres de las teclas negras", desde: 48, hasta: 84, pasos: sostenidosBemoles),
            Leccion(id: "encuentra-negras", titulo: "Encuentra las negras", resumen: "Do♯, Mi♭, Fa♯…", desde: 48, hasta: 84, pasos: encuentraNegras),
            Leccion(id: "becuadros", titulo: "Becuadros", resumen: "Cuánto dura una alteración", desde: 48, hasta: 84, pasos: becuadros),
            Leccion(id: "leer-alteraciones", titulo: "Leer con alteraciones", resumen: "Sostenidos y bemoles en la partitura", desde: 48, hasta: 84, pasos: leerAlteraciones),
            Leccion(id: "piezas-alteraciones", titulo: "Piezas con alteraciones", resumen: "Fa♯ y Si♭ en melodías", desde: 48, hasta: 84, pasos: piezasAlteraciones),
        ]),
        Unidad(titulo: "Unidad 10 · Acordes", lecciones: [
            Leccion(id: "u3l1", titulo: "Qué es una tríada", resumen: "Do mayor: tres notas a la vez", desde: 48, hasta: 84, pasos: triada),
            Leccion(id: "u3l3", titulo: "Do, Fa y Sol mayor", resumen: "El mismo dibujo en tres sitios", desde: 48, hasta: 84, pasos: tresMayores),
            Leccion(id: "mayor-menor", titulo: "Mayor y menor", resumen: "Alegre o triste", desde: 48, hasta: 84, pasos: mayorMenor),
            Leccion(id: "mayor-menor-oido", titulo: "Mayor o menor de oído", resumen: "Escucha y elige", desde: 48, hasta: 84, pasos: mayorMenorOido),
            Leccion(id: "inversiones", titulo: "Inversiones", resumen: "Las mismas notas en otro orden", desde: 48, hasta: 84, pasos: inversiones),
            Leccion(id: "tres-inversiones", titulo: "Las tres inversiones", resumen: "Do, Fa y Sol en todas sus formas", desde: 48, hasta: 84, pasos: tresInversiones),
        ]),
        Unidad(titulo: "Unidad 11 · Progresiones", lecciones: [
            Leccion(id: "u4l2", titulo: "Los tres acordes principales", resumen: "I, IV y V", desde: 36, hasta: 84, pasos: tresPrincipales),
            Leccion(id: "cambios-acorde", titulo: "Cambios de acorde", resumen: "Moviendo la mano lo mínimo", desde: 48, hasta: 79, pasos: cambiosAcorde),
            Leccion(id: "acordes-partidos", titulo: "Acordes partidos", resumen: "Arpegios", desde: 48, hasta: 79, pasos: acordesPartidos),
            Leccion(id: "progresion", titulo: "La progresión", resumen: "I – IV – V – I con la izquierda", desde: 36, hasta: 67, pasos: progresion),
            Leccion(id: "melodia-acordes", titulo: "Melodía con acordes", resumen: "Derecha canta, izquierda acompaña", desde: 36, hasta: 79, pasos: melodiaAcordes),
        ]),
        Unidad(titulo: "Unidad 12 · Escalas", lecciones: [
            Leccion(id: "tetracordos", titulo: "Tetracordos", resumen: "La escala en dos mitades", desde: 48, hasta: 84, pasos: tetracordos),
            Leccion(id: "formula-escala", titulo: "La fórmula de la escala mayor", resumen: "Tono, tono, semitono…", desde: 48, hasta: 84, pasos: formulaEscala),
            Leccion(id: "pulgar-derecha", titulo: "Paso del pulgar (derecha)", resumen: "Ocho notas con cinco dedos", desde: 48, hasta: 84, pasos: pulgarDerecha),
            Leccion(id: "pulgar-izquierda", titulo: "Paso del pulgar (izquierda)", resumen: "La escala en los graves", desde: 36, hasta: 72, pasos: pulgarIzquierda),
            Leccion(id: "regularidad", titulo: "Regularidad", resumen: "Todas las notas iguales", desde: 48, hasta: 84, pasos: regularidad),
            Leccion(id: "escala-manos-juntas", titulo: "Manos juntas, una octava", resumen: "La escala con las dos manos", desde: 36, hasta: 84, pasos: escalaManosJuntas),
            Leccion(id: "dos-octavas", titulo: "Dos octavas con la derecha", resumen: "El pulgar pasa dos veces", desde: 48, hasta: 96, pasos: dosOctavas),
        ]),
        Unidad(titulo: "Unidad 13 · Fa mayor", lecciones: [
            Leccion(id: "armadura-fa", titulo: "El Si bemol y la armadura", resumen: "Un bemol al principio", desde: 48, hasta: 84, pasos: armaduraFa),
            Leccion(id: "posicion-fa", titulo: "Posición de Fa", resumen: "Pulgar en Fa", desde: 48, hasta: 84, pasos: posicionFa),
            Leccion(id: "acordes-fa", titulo: "Acordes principales en Fa", resumen: "Fa, Si♭ y Do mayor", desde: 48, hasta: 84, pasos: acordesFa),
            Leccion(id: "piezas-fa", titulo: "Dos piezas en Fa", resumen: "Con la armadura", desde: 36, hasta: 84, pasos: piezasFa),
        ]),
        Unidad(titulo: "Unidad 14 · Sol mayor", lecciones: [
            Leccion(id: "armadura-sol", titulo: "El Fa sostenido y la armadura", resumen: "Un sostenido al principio", desde: 48, hasta: 84, pasos: armaduraSol),
            Leccion(id: "posicion-sol", titulo: "Posición de Sol", resumen: "Pulgar en Sol", desde: 36, hasta: 84, pasos: posicionSol),
            Leccion(id: "leer-sol", titulo: "Leer en Sol", resumen: "Con un sostenido en la armadura", desde: 36, hasta: 84, pasos: leerSol),
            Leccion(id: "transportar", titulo: "Transportar una pieza", resumen: "El Himno empezando en otra nota", desde: 48, hasta: 84, pasos: transportar),
            Leccion(id: "piezas-sol", titulo: "Dos piezas en Sol", resumen: "Con las dos manos", desde: 36, hasta: 84, pasos: piezasSol),
        ]),
        Unidad(titulo: "Unidad 15 · Repaso final", lecciones: [
            Leccion(id: "tres-piezas", titulo: "Tres piezas", resumen: "Todo lo aprendido", desde: 36, hasta: 84, pasos: tresPiezas),
            Leccion(id: "prueba-lectura", titulo: "Prueba de lectura", resumen: "Veinte notas en las dos claves", desde: 36, hasta: 84, pasos: pruebaLectura),
            Leccion(id: "escalas-memoria", titulo: "Escalas de memoria", resumen: "Do, Fa y Sol mayor sin partitura", desde: 36, hasta: 96, pasos: escalasMemoria),
            Leccion(id: "siguiente", titulo: "¿Y ahora qué?", resumen: "Cómo seguir aprendiendo", pasos: siguiente),
        ]),
    ]

    // MARK: - Ayudas para escribir lecciones

    /// Figuras escritas como texto: "do4/1@1 re4/0.5 -/2 do4+mi4+sol4/4" (nota/pulsos@dedo, "-" = silencio).
    static func f(_ texto: String) -> [Figura] {
        var figuras: [Figura] = []
        for token in texto.split(separator: " ") where token != "|" {
            let conDedo = token.split(separator: "@")
            let dedo = conDedo.count > 1 ? Int(conDedo[1]) : nil
            let partes = conDedo[0].split(separator: "/")
            let pulsos = partes.count > 1 ? (Double(partes[1]) ?? 1) : 1
            let notas = partes[0] == "-" ? [] : partes[0].split(separator: "+").map { Notas.leer($0) }
            figuras.append(Figura(notas: notas, pulsos: pulsos, dedo: dedo))
        }
        return figuras
    }

    static func explica(_ titulo: String, _ texto: String, notas: [Int] = [], clave: Clave = .sol,
                        pentagrama: Bool = false, bemol: Bool = false, armadura: Int = 0) -> Paso {
        Paso(tipo: .explicacion(titulo: titulo, texto: texto), notas: notas, clave: clave,
             pentagrama: pentagrama, bemol: bemol, armadura: armadura)
    }

    static func toca(_ nota: Int, _ ayuda: Ayuda, clave: Clave = .sol, dedo: Int? = nil, octavaExacta: Bool = true,
                     bemol: Bool = false, armadura: Int = 0, doble: Bool = false) -> Paso {
        Paso(tipo: .tocar(ayuda), notas: [nota], clave: clave, dedos: dedo.map { "\($0)" },
             octavaExacta: octavaExacta, bemol: bemol, armadura: armadura, doble: doble)
    }

    /// Nota pedida con un texto propio; vale en cualquier octava salvo que se diga.
    static func pide(_ enunciado: String, _ notas: [Int], octavaExacta: Bool = false, bemol: Bool = false) -> Paso {
        Paso(tipo: .tocar(.nombre), notas: notas, octavaExacta: octavaExacta, enunciado: enunciado,
             cualquieraDe: notas.count > 1, bemol: bemol)
    }

    static func cualquierTecla(_ enunciado: String) -> Paso {
        Paso(tipo: .tocar(.nombre), notas: [60], enunciado: enunciado, cualquierTecla: true)
    }

    static func acorde(_ notas: [Int], _ nombre: String, _ ayuda: Ayuda, clave: Clave = .sol, dedos: String? = nil,
                       exacto: Bool = false, bemol: Bool = false) -> Paso {
        Paso(tipo: .tocar(ayuda), notas: notas, clave: clave, acorde: nombre, dedos: dedos, bemol: bemol, acordeExacto: exacto)
    }

    static func pieza(_ titulo: String, _ derecha: String, izquierda: String = "", compas: Int = 4, bpm: Double = 66,
                      metronomo: Bool = true, ayuda: Ayuda = .pentagrama, armadura: Int = 0, bemoles: Bool = false) -> Paso {
        let p = Pieza(derecha: f(derecha), izquierda: f(izquierda), compas: compas, bpm: bpm,
                      armadura: armadura, bemoles: bemoles)
        return Paso(tipo: .pieza(p, metronomo: metronomo, ayuda: ayuda), enunciado: titulo)
    }

    /// Ritmo para tocar con cualquier tecla (se escribe en Do4).
    static func ritmo(_ titulo: String, _ figuras: String, compas: Int = 4, bpm: Double = 66) -> Paso {
        let p = Pieza(derecha: f(figuras), compas: compas, bpm: bpm, cualquierTecla: true)
        return Paso(tipo: .pieza(p, metronomo: true, ayuda: .pentagrama), enunciado: titulo)
    }

    static func pregunta(_ texto: String, _ opciones: [String], _ correcta: Int, notas: [Int] = [],
                         clave: Clave = .sol, melodia: Bool = false, sonido: [Int] = [], separadas: Bool = true) -> Paso {
        Paso(tipo: .pregunta(Pregunta(texto: texto, opciones: opciones, correcta: correcta, sonido: sonido, separadas: separadas)),
             notas: notas, clave: clave, pentagrama: !notas.isEmpty, melodia: melodia)
    }

    /// Notas al azar de `grupo`, sin repetir la misma dos veces seguidas.
    static func practica(_ grupo: [Int], veces: Int, _ ayuda: Ayuda = .pentagrama, clave: Clave = .sol,
                         octavaExacta: Bool = true, bemol: Bool = false, armadura: Int = 0, doble: Bool = false) -> [Paso] {
        var pasos: [Paso] = []
        var anterior = -1
        for _ in 0..<veces {
            var nota = grupo.randomElement() ?? 60
            while grupo.count > 1 && nota == anterior { nota = grupo.randomElement() ?? 60 }
            anterior = nota
            pasos.append(toca(nota, ayuda, clave: clave, octavaExacta: octavaExacta, bemol: bemol,
                              armadura: armadura, doble: doble))
        }
        return pasos
    }

    static func practicaAcordes(_ acordes: [([Int], String)], veces: Int, _ ayuda: Ayuda, clave: Clave = .sol,
                                exacto: Bool = false, bemol: Bool = false) -> [Paso] {
        var pasos: [Paso] = []
        var anterior = ""
        for _ in 0..<veces {
            var elegido = acordes.randomElement()!
            while acordes.count > 1 && elegido.1 == anterior { elegido = acordes.randomElement()! }
            anterior = elegido.1
            pasos.append(acorde(elegido.0, elegido.1, ayuda, clave: clave, exacto: exacto, bemol: bemol))
        }
        return pasos
    }

    /// Teclas blancas desde Do2 hasta Do7.
    static let blancas: [Int] = (36...96).filter { !Notas.esNegra($0) }

    /// Nota blanca que esta `grados` teclas blancas por encima (grados = intervalo - 1).
    static func subir(_ nota: Int, grados: Int) -> Int {
        guard let i = blancas.firstIndex(of: nota), i + grados < blancas.count else { return nota }
        return blancas[i + grados]
    }

    static let nombresIntervalo = [2: "2ª", 3: "3ª", 4: "4ª", 5: "5ª"]

    /// Preguntas de intervalos con dos notas blancas (vistas o escuchadas).
    static func preguntasIntervalo(_ intervalos: [Int], veces: Int, oido: Bool) -> [Paso] {
        let opciones = intervalos.map { nombresIntervalo[$0] ?? "\($0)ª" }
        var pasos: [Paso] = []
        for _ in 0..<veces {
            let i = Int.random(in: 0..<intervalos.count)
            let base = [60, 62, 64, 65, 67, 69].randomElement()!
            let alta = subir(base, grados: intervalos[i] - 1)
            if oido {
                pasos.append(pregunta("¿Qué intervalo has oído?", opciones, i, sonido: [base, alta]))
            } else {
                pasos.append(pregunta("¿Qué intervalo es?", opciones, i, notas: [base, alta], melodia: true))
            }
        }
        return pasos
    }

    // Acordes
    static let doMayor = [60, 64, 67]
    static let faMayor = [65, 69, 72]
    static let solMayor = [67, 71, 74]
    static let escalaDo = "do4/1@1 re4/1@2 mi4/1@3 fa4/1@1 | sol4/1@2 la4/1@3 si4/1@4 do5/1@5"
    static let escalaDoBajada = "do5/1@5 si4/1@4 la4/1@3 sol4/1@2 | fa4/1@1 mi4/1@3 re4/1@2 do4/1@1"

    // MARK: - Unidad 1 · Primeros pasos

    static func postura() -> [Paso] {
        [
            explica("Siéntate bien",
                    "En el borde de la silla, a una altura en la que los antebrazos queden rectos y los codos un poco por delante del cuerpo. Hombros sueltos y espalda recta."),
            explica("La mano",
                    "Curva los dedos como si sujetaras una naranja pequeña y toca con las yemas, no con los dedos planos. La muñeca, a la altura de las teclas: ni caída ni levantada."),
            explica("Los números de los dedos",
                    "En las partituras cada dedo tiene un número, igual en las dos manos: pulgar 1, índice 2, corazón 3, anular 4 y meñique 5."),
            cualquierTecla("Comprueba el teclado: toca cualquier tecla"),
        ]
    }

    static func gruposNegras() -> [Paso] {
        var p: [Paso] = [
            explica("El mapa del teclado",
                    "Las teclas negras van en grupos de dos y de tres, y ese dibujo se repite por todo el piano. Es tu mapa: con él encontrarás cualquier nota sin leer nombres.",
                    notas: [61, 63, 66, 68, 70]),
            pide("Toca una negra de un grupo de dos", [61, 63]),
            pide("Toca una negra de un grupo de tres", [66, 68, 70]),
            pide("Otra de un grupo de dos, en otra zona del piano", [61, 63]),
            explica("El Do",
                    "Do es la tecla blanca que está justo a la izquierda de cada grupo de dos negras. Como el dibujo se repite, hay un Do en cada grupo.",
                    notas: [36, 48, 60, 72, 84]),
            toca(60, .guiada),
        ]
        for _ in 0..<4 { p.append(toca(60, .nombre, octavaExacta: false)) }
        return p
    }

    static func doFaSi() -> [Paso] {
        var p: [Paso] = [
            explica("Fa y Si",
                    "Fa es la blanca a la izquierda de cada grupo de tres negras, y Si la blanca a su derecha. Con Do, son las tres notas que se encuentran solo mirando el dibujo.",
                    notas: [60, 65, 71]),
            toca(65, .guiada),
            toca(71, .guiada),
        ]
        p += practica([60, 65, 71], veces: 9, .nombre, octavaExacta: false)
        return p
    }

    static func teclasBlancas() -> [Paso] {
        var p: [Paso] = [
            explica("Las demás blancas",
                    "Re va entre las dos negras del grupo de dos, y Mi a su derecha. Sol y La quedan dentro del grupo de tres: Sol entre la primera y la segunda negra, La entre la segunda y la tercera.",
                    notas: [62, 64, 67, 69]),
            toca(62, .guiada), toca(64, .guiada), toca(67, .guiada), toca(69, .guiada),
            explica("El orden", "Las blancas siguen siempre el mismo orden: Do, Re, Mi, Fa, Sol, La, Si… y otra vez Do.",
                    notas: [60, 62, 64, 65, 67, 69, 71]),
        ]
        p += practica([60, 62, 64, 65, 67, 69, 71], veces: 14, .nombre, octavaExacta: false)
        return p
    }

    static func octavas() -> [Paso] {
        var p: [Paso] = [
            explica("Las octavas",
                    "De un Do al siguiente hay una octava. Se numeran: el Do del centro del piano es Do4 (el Do central), el de su izquierda Do3 y el de su derecha Do5.",
                    notas: [48, 60, 72]),
            toca(60, .guiada), toca(72, .guiada), toca(48, .guiada),
            explica("Cada nota, su octava", "Las demás notas toman el número del Do que tienen a su izquierda: el Sol que sigue al Do central es Sol4."),
        ]
        p += practica([60, 72, 48, 65, 55, 69, 52, 74, 43, 77], veces: 10, .nombre)
        return p
    }

    // MARK: - Unidad 2 · Ritmo

    static func pulso() -> [Paso] {
        [
            explica("El pulso",
                    "La música tiene un latido constante: el pulso. El metrónomo lo marca con un clic. El primer clic de cada grupo suena más agudo: es el principio del compás."),
            explica("El compás de 4/4",
                    "El 4/4 del principio de la partitura significa cuatro pulsos por compás. Las barras verticales separan los compases."),
            explica("Cómo funciona",
                    "Pulsa Empezar. Primero suena un compás de cuenta (1, 2, 3, 4) y después empiezas tú. Toca cualquier tecla justo con cada clic."),
            ritmo("Toca con cada clic", "do4/1 do4/1 do4/1 do4/1 | do4/1 do4/1 do4/1 do4/1", bpm: 60),
            ritmo("Un poco más rápido", "do4/1 do4/1 do4/1 do4/1 | do4/1 do4/1 do4/1 do4/1 | do4/1 do4/1 do4/1 do4/1", bpm: 76),
        ]
    }

    static func negras() -> [Paso] {
        [
            explica("La negra", "Esta figura es la negra: dura un pulso. Cuatro negras llenan un compás de 4/4."),
            ritmo("Negras", "do4/1 do4/1 do4/1 do4/1 | do4/1 do4/1 do4/1 do4/1", bpm: 66),
            explica("El silencio", "Un silencio de negra es un pulso sin tocar. Cuenta el pulso igualmente, aunque no toques."),
            ritmo("Negras y silencios", "do4/1 do4/1 do4/1 -/1 | do4/1 -/1 do4/1 -/1", bpm: 66),
            ritmo("Otra vez", "do4/1 -/1 do4/1 do4/1 | -/1 do4/1 do4/1 -/1 | do4/1 do4/1 do4/1 -/1", bpm: 72),
        ]
    }

    static func blancasRedondas() -> [Paso] {
        [
            explica("Blanca y redonda",
                    "La blanca (cabeza hueca con plica) dura dos pulsos y la redonda (sin plica), cuatro: un compás entero. Toca la tecla al principio y mantenla pulsada todo ese tiempo."),
            ritmo("Blancas y una redonda", "do4/2 do4/2 | do4/4", bpm: 66),
            ritmo("Negras y blancas", "do4/1 do4/1 do4/2 | do4/2 do4/1 do4/1 | do4/4", bpm: 66),
            ritmo("Con silencio de blanca", "do4/2 -/2 | do4/1 do4/1 do4/2 | -/2 do4/2 | do4/4", bpm: 72),
        ]
    }

    static func ritmosMezclados() -> [Paso] {
        [
            explica("Leer el ritmo", "Antes de empezar, mira la partitura y cuenta mentalmente 1, 2, 3, 4. Cada figura empieza en un número."),
            ritmo("Ritmo 1", "do4/1 do4/1 do4/2 | do4/2 do4/2 | do4/1 -/1 do4/1 do4/1 | do4/4", bpm: 72),
            ritmo("Ritmo 2", "do4/2 do4/1 do4/1 | -/1 do4/1 do4/2 | do4/1 do4/1 do4/1 do4/1 | do4/2 -/2", bpm: 72),
            ritmo("Ritmo 3", "do4/1 -/1 do4/2 | do4/4 | do4/1 do4/1 -/2 | do4/4", bpm: 80),
        ]
    }

    static func tresCuartos() -> [Paso] {
        [
            explica("El compás de 3/4",
                    "Tres pulsos por compás, como un vals: UN-dos-tres. La blanca con puntillo dura tres pulsos: el puntillo suma la mitad de lo que vale la nota."),
            ritmo("Vals", "do4/1 do4/1 do4/1 | do4/2 do4/1 | do4/1 do4/1 do4/1 | do4/3", compas: 3, bpm: 80),
            ritmo("Vals con silencios", "do4/2 do4/1 | do4/3 | do4/1 -/1 do4/1 | do4/3", compas: 3, bpm: 84),
        ]
    }

    // MARK: - Unidad 3 · Mano derecha

    static func primeraPieza() -> [Paso] {
        [
            explica("Una sola nota",
                    "Tu primera pieza usa solo el Do central con el pulgar (dedo 1). Ahora la nota importa: tiene que ser el Do4.",
                    notas: [60], pentagrama: true),
            pieza("Primera pieza", "do4/1@1 do4/1 do4/2 | do4/1 do4/1 do4/2 | do4/1 do4/1 do4/1 do4/1 | do4/4", bpm: 66),
        ]
    }

    static func posicionDo() -> [Paso] {
        let notas = [60, 62, 64, 65, 67]
        var p: [Paso] = [
            explica("Posición de Do",
                    "Pulgar (1) en Do, índice (2) en Re, corazón (3) en Mi, anular (4) en Fa y meñique (5) en Sol. Cada dedo se queda encima de su tecla: así no tendrás que mirar.",
                    notas: notas),
        ]
        for (i, nota) in notas.enumerated() { p.append(toca(nota, .guiada, dedo: i + 1)) }
        p.append(explica("Ahora de bajada", "Del meñique al pulgar, leyendo la partitura."))
        for (i, nota) in notas.enumerated().reversed() { p.append(toca(nota, .pentagrama, dedo: i + 1)) }
        p.append(pieza("Sube y baja", "do4/1@1 re4/1@2 mi4/1@3 fa4/1@4 | sol4/1@5 fa4/1@4 mi4/1@3 re4/1@2 | do4/4@1", metronomo: false))
        return p
    }

    static func secuenciasDedos() -> [Paso] {
        [
            explica("Leer los dedos",
                    "El número encima de cada nota es el dedo. Toca a tu ritmo, sin metrónomo: lo importante es usar el dedo correcto."),
            pieza("Secuencia 1", "do4/1@1 re4/1@2 mi4/1@3 re4/1@2 | do4/4@1", metronomo: false),
            pieza("Secuencia 2", "do4/1@1 mi4/1@3 sol4/1@5 mi4/1@3 | do4/4@1", metronomo: false),
            pieza("Secuencia 3", "mi4/1@3 fa4/1@4 sol4/2@5 | sol4/1@5 fa4/1@4 mi4/2@3 | re4/1@2 mi4/1@3 do4/2@1", metronomo: false),
            pieza("Secuencia 4", "sol4/1@5 mi4/1@3 fa4/1@4 re4/1@2 | mi4/1@3 do4/1@1 re4/2@2 | do4/4@1", metronomo: false),
        ]
    }

    static func pasosSaltos() -> [Paso] {
        var p: [Paso] = [
            explica("Cómo se mueven las notas",
                    "Si la siguiente nota está en la línea o el espacio de al lado, es un paso: la tecla vecina. Si salta de línea a línea o de espacio a espacio, es un salto: te saltas una tecla. Si está a la misma altura, se repite."),
        ]
        let parejas: [([Int], Int)] = [([60, 62], 0), ([64, 67], 1), ([65, 65], 2), ([62, 64], 0), ([60, 64], 1), ([67, 67], 2), ([65, 62], 1), ([67, 65], 1), ([64, 65], 0)]
        for (notas, correcta) in parejas.shuffled() {
            p.append(pregunta("¿Paso, salto o repetición?", ["Paso", "Salto", "Repetición"], correcta, notas: notas, melodia: true))
        }
        p.append(pieza("Pasos y saltos", "do4/1@1 re4/1 mi4/1 do4/1 | mi4/1 sol4/1 sol4/2 | sol4/1 fa4/1 mi4/1 re4/1 | do4/4", metronomo: false))
        return p
    }

    static func piezasDerecha() -> [Paso] {
        [
            pieza("Martinillo", "do4/1@1 re4/1 mi4/1 do4/1 | do4/1 re4/1 mi4/1 do4/1 | mi4/1@3 fa4/1 sol4/2 | mi4/1 fa4/1 sol4/2", metronomo: false),
            pieza("Martinillo, con metrónomo", "do4/1@1 re4/1 mi4/1 do4/1 | do4/1 re4/1 mi4/1 do4/1 | mi4/1@3 fa4/1 sol4/2 | mi4/1 fa4/1 sol4/2", bpm: 72),
            pieza("Himno de la alegría", "mi4/1@3 mi4/1 fa4/1 sol4/1 | sol4/1 fa4/1 mi4/1 re4/1 | do4/1 do4/1 re4/1 mi4/1 | mi4/1.5 re4/0.5 re4/2", metronomo: false),
            pieza("Himno, con metrónomo", "mi4/1@3 mi4/1 fa4/1 sol4/1 | sol4/1 fa4/1 mi4/1 re4/1 | do4/1 do4/1 re4/1 mi4/1 | re4/1.5 do4/0.5 do4/2", bpm: 66),
        ]
    }

    static func piezaTresCuartos() -> [Paso] {
        [
            explica("Vals en Do", "Cuenta UN-dos-tres y acentúa un poco el primer pulso de cada compás."),
            pieza("Vals", "do4/1@1 mi4/1@3 sol4/1@5 | sol4/3 | fa4/1@4 mi4/1 re4/1 | do4/3@1 | mi4/1@3 re4/1 mi4/1 | fa4/2@4 mi4/1 | re4/1@2 mi4/1 re4/1 | do4/3@1",
                  compas: 3, metronomo: false),
            pieza("Vals, con metrónomo", "do4/1@1 mi4/1@3 sol4/1@5 | sol4/3 | fa4/1@4 mi4/1 re4/1 | do4/3@1 | mi4/1@3 re4/1 mi4/1 | fa4/2@4 mi4/1 | re4/1@2 mi4/1 re4/1 | do4/3@1",
                  compas: 3, bpm: 84),
        ]
    }

    // MARK: - Unidad 4 · Mano izquierda

    static func posicionIzquierda() -> [Paso] {
        let notas = [48, 50, 52, 53, 55]
        var p: [Paso] = [
            explica("La clave de fa",
                    "La mano izquierda lee en otro pentagrama, con la clave de fa. Ya la estudiarás a fondo; de momento, fíjate en dónde va cada nota.",
                    notas: [53], clave: .fa, pentagrama: true),
            explica("Posición de Do con la izquierda",
                    "Meñique (5) en Do3, una octava por debajo del Do central; el anular (4) en Re, el corazón (3) en Mi, el índice (2) en Fa y el pulgar (1) en Sol.",
                    notas: notas),
        ]
        for (i, nota) in notas.enumerated() { p.append(toca(nota, .guiada, clave: .fa, dedo: 5 - i)) }
        p += practica(notas, veces: 8, clave: .fa)
        return p
    }

    static func secuenciasIzquierda() -> [Paso] {
        [
            pieza("Secuencia 1", "", izquierda: "do3/1@5 re3/1@4 mi3/1@3 re3/1@4 | do3/4@5", metronomo: false),
            pieza("Secuencia 2", "", izquierda: "sol3/1@1 fa3/1@2 mi3/1@3 re3/1@4 | do3/4@5", metronomo: false),
            pieza("Secuencia 3", "", izquierda: "do3/1@5 mi3/1@3 sol3/2@1 | mi3/1@3 re3/1@4 do3/2@5", metronomo: false),
            pieza("Secuencia 4", "", izquierda: "do3/1@5 re3/1 mi3/1 fa3/1 | sol3/1@1 mi3/1 do3/2@5", metronomo: false),
        ]
    }

    static func piezasIzquierda() -> [Paso] {
        [
            pieza("Himno en los graves", "", izquierda: "mi3/1@3 mi3/1 fa3/1 sol3/1 | sol3/1 fa3/1 mi3/1 re3/1 | do3/1 do3/1 re3/1 mi3/1 | mi3/1.5 re3/0.5 re3/2",
                  metronomo: false),
            pieza("Himno, con metrónomo", "", izquierda: "mi3/1@3 mi3/1 fa3/1 sol3/1 | sol3/1 fa3/1 mi3/1 re3/1 | do3/1 do3/1 re3/1 mi3/1 | re3/1.5 do3/0.5 do3/2",
                  bpm: 60),
            pieza("Martinillo en los graves", "", izquierda: "do3/1@5 re3/1 mi3/1 do3/1 | do3/1 re3/1 mi3/1 do3/1 | mi3/1@3 fa3/1 sol3/2 | mi3/1 fa3/1 sol3/2",
                  bpm: 66),
        ]
    }

    static func manosTurnos() -> [Paso] {
        [
            explica("Pentagrama doble",
                    "Cuando tocan las dos manos se usan dos pentagramas unidos: arriba la clave de sol (derecha) y abajo la de fa (izquierda). Aquí las manos se turnan: mientras una toca, la otra descansa."),
            pieza("Pregunta y respuesta", "do4/1@1 re4/1 mi4/2 | -/4 | mi4/1 re4/1 do4/2 | -/4",
                  izquierda: "-/4 | do3/1@5 re3/1 mi3/2 | -/4 | mi3/1 re3/1 do3/2", metronomo: false),
            pieza("Con metrónomo", "do4/1@1 re4/1 mi4/2 | -/4 | mi4/1 re4/1 do4/2 | -/4",
                  izquierda: "-/4 | do3/1@5 re3/1 mi3/2 | -/4 | mi3/1 re3/1 do3/2", bpm: 60),
            pieza("Eco", "sol4/1@5 fa4/1 mi4/1 re4/1 | -/4 | do4/4@1 | -/4",
                  izquierda: "-/4 | sol3/1@1 fa3/1 mi3/1 re3/1 | -/4 | do3/4@5", bpm: 66),
        ]
    }

    // MARK: - Unidad 5 · Leer partitura

    static func lineasEspacios() -> [Paso] {
        var p: [Paso] = [
            explica("Líneas y espacios",
                    "Las notas se escriben en las cinco líneas del pentagrama o en los cuatro espacios que hay entre ellas. Cuanto más arriba, más aguda. Las notas que no caben llevan líneas adicionales cortas.",
                    notas: [64, 65], pentagrama: true),
        ]
        let notas = [64, 65, 67, 69, 71, 72, 74, 76, 77, 62]
        for nota in notas.shuffled() {
            let posicion = Notas.diatonico(nota) - Clave.sol.lineaInferior
            p.append(pregunta("¿Está en una línea o en un espacio?", ["Línea", "Espacio"], posicion % 2 == 0 ? 0 : 1,
                              notas: [nota]))
        }
        return p
    }

    static func doCentral() -> [Paso] {
        var p: [Paso] = [
            explica("El Do central",
                    "Se escribe debajo del pentagrama de clave de sol, cruzado por una rayita propia (una línea adicional). Es tu primera nota de referencia.",
                    notas: [60], pentagrama: true),
        ]
        let candidatas: [(Int, Int)] = [(60, 0), (62, 1), (60, 0), (64, 1), (57, 1), (60, 0)]
        for (nota, correcta) in candidatas.shuffled() {
            p.append(pregunta("¿Es el Do central?", ["Sí", "No"], correcta, notas: [nota]))
        }
        p.append(toca(60, .guiada, dedo: 1))
        p += practica([60], veces: 2)
        return p
    }

    static func doReMi() -> [Paso] {
        var p: [Paso] = [
            explica("Re",
                    "Re cuelga justo debajo de la primera línea. En el teclado, es la blanca que queda entre las dos negras. Dedo 2.",
                    notas: [62], pentagrama: true),
            toca(62, .guiada, dedo: 2),
            explica("Mi",
                    "Mi va sobre la primera línea. En el teclado, a la derecha del grupo de dos negras. Dedo 3.",
                    notas: [64], pentagrama: true),
            toca(64, .guiada, dedo: 3),
            explica("Ahora sin ayuda", "Lee la nota y tócala. Si fallas dos veces, te enseño dónde está."),
        ]
        p += practica([60, 62, 64], veces: 9)
        return p
    }

    static func referenciaSol() -> [Paso] {
        var p: [Paso] = [
            explica("El Sol de la clave",
                    "La clave de sol se enrosca en la segunda línea: esa línea es Sol4. Un paso abajo está Fa (primer espacio) y un paso arriba, La (segundo espacio).",
                    notas: [67], pentagrama: true),
            toca(67, .guiada, dedo: 5),
            toca(65, .guiada, dedo: 4),
            toca(69, .guiada),
        ]
        p += practica([60, 62, 64, 65, 67, 69], veces: 12)
        return p
    }

    static func octavaCompleta() -> [Paso] {
        var p: [Paso] = [
            explica("Hasta el Do5",
                    "Por encima de La siguen Si (tercera línea) y Do (tercer espacio). Ese Do es Do5: una octava por encima del Do central.",
                    notas: [71, 72], pentagrama: true),
            toca(71, .guiada),
            toca(72, .guiada),
        ]
        p += practica([60, 62, 64, 65, 67, 69, 71, 72], veces: 14)
        return p
    }

    static func referenciaFa() -> [Paso] {
        var p: [Paso] = [
            explica("El Fa de la clave de fa",
                    "Los dos puntos de la clave de fa rodean la cuarta línea: esa línea es Fa3. Un paso abajo, Mi3; un paso arriba, Sol3. Y Do3 está en el segundo espacio.",
                    notas: [53], clave: .fa, pentagrama: true),
            toca(53, .guiada, clave: .fa),
            toca(52, .guiada, clave: .fa),
            toca(55, .guiada, clave: .fa),
            toca(48, .guiada, clave: .fa),
            explica("El Do central, otra vez", "En clave de fa, el Do central se escribe encima del pentagrama, con una línea adicional.",
                    notas: [60], clave: .fa, pentagrama: true),
        ]
        p += practica([48, 50, 52, 53, 55, 57, 59, 60], veces: 12, clave: .fa)
        return p
    }

    static func dosClaves() -> [Paso] {
        var p: [Paso] = [
            explica("Las dos a la vez",
                    "Ahora la nota puede salir en cualquiera de los dos pentagramas. Mira primero la clave y luego busca la referencia más cercana: Do central, Sol de la clave de sol o Fa de la clave de fa."),
        ]
        p += practica([48, 50, 52, 53, 55, 57, 59, 60, 62, 64, 65, 67, 69, 71, 72], veces: 14, doble: true)
        return p
    }

    static func piezasDoble() -> [Paso] {
        [
            pieza("Escalera", "-/4 | do4/1@1 re4/1 mi4/1 fa4/1 | sol4/4@5 | -/4",
                  izquierda: "sol3/1@1 fa3/1 mi3/1 re3/1 | -/4 | -/4 | do3/4@5", metronomo: false),
            pieza("Escalera, con metrónomo", "-/4 | do4/1@1 re4/1 mi4/1 fa4/1 | sol4/4@5 | -/4",
                  izquierda: "sol3/1@1 fa3/1 mi3/1 re3/1 | -/4 | -/4 | do3/4@5", bpm: 60),
            pieza("Conversación", "mi4/1@3 re4/1 do4/2 | -/4 | sol4/1@5 fa4/1 mi4/2 | -/4",
                  izquierda: "-/4 | do3/1@5 mi3/1 sol3/2 | -/4 | sol3/1@1 mi3/1 do3/2", bpm: 66),
        ]
    }

    // MARK: - Unidad 6 · Intervalos

    static func segundasTerceras() -> [Paso] {
        var p: [Paso] = [
            explica("Intervalos",
                    "Un intervalo es la distancia entre dos notas. Se cuentan las dos notas y las de en medio: de Do a Re hay una segunda; de Do a Mi, una tercera (Do, Re, Mi).",
                    notas: [60, 64]),
            explica("En la partitura",
                    "Una segunda va de línea a espacio: las notas casi se tocan. Una tercera va de línea a línea o de espacio a espacio."),
        ]
        p += preguntasIntervalo([2, 3], veces: 8, oido: false)
        p.append(pide("Toca la nota una tercera por encima de Re (Re, Mi…)", [65]))
        p.append(pide("Toca la nota una segunda por encima de Sol", [69]))
        p.append(pide("Toca la nota una tercera por encima de La", [72]))
        return p
    }

    static func pasoOSalto() -> [Paso] {
        var p: [Paso] = []
        for _ in 0..<10 {
            let intervalo = [2, 2, 3, 3, 4].randomElement()!
            let base = [60, 62, 64, 65, 67].randomElement()!
            let otra = subir(base, grados: intervalo - 1)
            let notas = Bool.random() ? [base, otra] : [otra, base]
            p.append(pregunta("¿Paso o salto?", ["Paso", "Salto"], intervalo == 2 ? 0 : 1, notas: notas, melodia: true))
        }
        return p
    }

    static func cuartasQuintas() -> [Paso] {
        var p: [Paso] = [
            explica("Cuarta y quinta",
                    "De Do a Fa hay una cuarta (Do, Re, Mi, Fa) y de Do a Sol, una quinta. En la posición de Do, la quinta va del pulgar al meñique.",
                    notas: [60, 65, 67]),
        ]
        p += preguntasIntervalo([2, 3, 4, 5], veces: 10, oido: false)
        p.append(pide("Toca la nota una quinta por encima de Re", [69]))
        p.append(pide("Toca la nota una cuarta por encima de Sol", [72]))
        return p
    }

    static func intervalosOido() -> [Paso] {
        var p: [Paso] = [
            explica("Escuchar intervalos",
                    "Oirás dos notas, una detrás de otra. Cuanto más lejos están, más se nota el salto. Un truco: la quinta suena como el principio de «Estrellita» (Do… Sol). Puedes volver a escucharlas."),
        ]
        p += preguntasIntervalo([2, 3, 5], veces: 6, oido: true)
        p += preguntasIntervalo([2, 3, 4, 5], veces: 6, oido: true)
        return p
    }

    static func intervalosArmonicos() -> [Paso] {
        var p: [Paso] = [
            explica("Intervalos armónicos",
                    "Si las dos notas suenan a la vez, el intervalo es armónico y se escriben una encima de otra. En las segundas, una cabeza se desplaza a un lado porque no caben juntas.",
                    notas: [60, 64], pentagrama: true),
        ]
        let parejas = [[60, 64], [62, 65], [60, 67], [64, 67], [60, 62], [65, 69], [62, 67], [64, 69]]
        for notas in parejas.shuffled() {
            p.append(acorde(notas, Notas.nombre(notas[0]) + " y " + Notas.nombre(notas[1]), .pentagrama, exacto: true))
        }
        return p
    }

    // MARK: - Unidad 7 · Articulación y corcheas

    static func legatoStaccato() -> [Paso] {
        [
            explica("Legato", "Legato: las notas van unidas, sin silencio entre ellas. Suelta cada tecla justo cuando bajas la siguiente."),
            pieza("Legato", "do4/1@1 re4/1 mi4/1 fa4/1 | sol4/2@5 mi4/2@3 | do4/4@1", metronomo: false),
            explica("Staccato", "Staccato (un punto encima o debajo de la nota): notas cortas y separadas, como si la tecla quemara. Prueba la misma melodía así."),
            pieza("Staccato", "do4/1@1 re4/1 mi4/1 fa4/1 | sol4/2@5 mi4/2@3 | do4/4@1", metronomo: false),
        ]
    }

    static func repasoLectura() -> [Paso] {
        var p: [Paso] = [explica("Control de lectura", "Dieciséis notas en las dos claves. Tómate tu tiempo: lo importante es acertar.")]
        p += practica([48, 50, 52, 53, 55, 57, 59, 60, 62, 64, 65, 67, 69, 71, 72], veces: 16, doble: true)
        return p
    }

    static func corcheas() -> [Paso] {
        [
            explica("La corchea",
                    "La corchea dura medio pulso: caben dos en cada clic. Cuenta «1 y 2 y 3 y 4 y»: la primera corchea va con el número y la segunda con la «y»."),
            ritmo("Corcheas", "do4/1 do4/1 do4/0.5 do4/0.5 do4/1 | do4/0.5 do4/0.5 do4/0.5 do4/0.5 do4/2", bpm: 60),
            ritmo("Más corcheas", "do4/0.5 do4/0.5 do4/1 do4/0.5 do4/0.5 do4/1 | do4/1 do4/0.5 do4/0.5 do4/2", bpm: 66),
            ritmo("Negra con puntillo", "do4/1.5 do4/0.5 do4/1 do4/1 | do4/1.5 do4/0.5 do4/2", bpm: 66),
        ]
    }

    static func dosCuartos() -> [Paso] {
        [
            explica("El compás de 2/4", "Dos pulsos por compás, como una marcha: UN-dos."),
            ritmo("Marcha", "do4/1 do4/1 | do4/2 | do4/0.5 do4/0.5 do4/1 | do4/2", compas: 2, bpm: 80),
            explica("La anacrusa",
                    "Algunas canciones empiezan antes del primer pulso fuerte, con una o varias notas de entrada: la anacrusa. «Cumpleaños feliz» empieza así."),
            pieza("Cumpleaños feliz", "-/2 sol4/0.5 sol4/0.5 | la4/1 sol4/1 do5/1 | si4/2 sol4/0.5 sol4/0.5 | la4/1 sol4/1 re5/1 | do5/3",
                  compas: 3, metronomo: false),
            pieza("Cumpleaños feliz, con metrónomo", "-/2 sol4/0.5 sol4/0.5 | la4/1 sol4/1 do5/1 | si4/2 sol4/0.5 sol4/0.5 | la4/1 sol4/1 re5/1 | do5/3",
                  compas: 3, bpm: 80),
        ]
    }

    static func todasFiguras() -> [Paso] {
        [
            pieza("Lectura 1", "do4/1@1 re4/0.5 mi4/0.5 fa4/1 sol4/1 | sol4/2 mi4/2 | fa4/0.5 fa4/0.5 re4/1 mi4/0.5 mi4/0.5 do4/1 | re4/1 re4/1 do4/2",
                  metronomo: false),
            pieza("Lectura 1, con metrónomo", "do4/1@1 re4/0.5 mi4/0.5 fa4/1 sol4/1 | sol4/2 mi4/2 | fa4/0.5 fa4/0.5 re4/1 mi4/0.5 mi4/0.5 do4/1 | re4/1 re4/1 do4/2",
                  bpm: 60),
            pieza("Lectura 2", "sol4/1.5@5 fa4/0.5 mi4/1 re4/1 | do4/2 -/2 | mi4/0.5 fa4/0.5 sol4/1 mi4/1 do4/1 | re4/4", bpm: 60),
        ]
    }

    // MARK: - Unidad 8 · Manos juntas

    static func manosJuntas() -> [Paso] {
        [
            explica("Las dos a la vez",
                    "Empieza con algo fácil: la izquierda mantiene una nota larga mientras la derecha se mueve. Lee los dos pentagramas a la vez, de izquierda a derecha."),
            pieza("Nota larga", "do4/1@1 re4/1 mi4/1 fa4/1 | sol4/4@5", izquierda: "do3/4@5 | do3/4", metronomo: false),
            pieza("Nota larga, con metrónomo", "do4/1@1 re4/1 mi4/1 fa4/1 | sol4/4@5", izquierda: "do3/4@5 | do3/4", bpm: 56),
            pieza("Dos bajos", "mi4/1@3 re4/1 do4/2 | re4/1 mi4/1 do4/2", izquierda: "do3/2@5 sol2/2@1 | sol2/2 do3/2", metronomo: false),
            pieza("Dos bajos, con metrónomo", "mi4/1@3 re4/1 do4/2 | re4/1 mi4/1 do4/2", izquierda: "do3/2@5 sol2/2@1 | sol2/2 do3/2", bpm: 60),
        ]
    }

    static func melodiaAcompanamiento() -> [Paso] {
        let derecha = "mi4/1@3 mi4/1 fa4/1 sol4/1 | sol4/1 fa4/1 mi4/1 re4/1 | do4/1 do4/1 re4/1 mi4/1 | mi4/1.5 re4/0.5 re4/2"
        let izquierda = "do3/4@5 | sol2/4@1 | do3/4 | sol2/4"
        return [
            explica("Melodía y acompañamiento",
                    "La derecha canta la melodía y la izquierda la acompaña con notas graves. Es la forma más habitual de tocar canciones."),
            pieza("Himno con bajos", derecha, izquierda: izquierda, metronomo: false),
            pieza("Himno con bajos, con metrónomo", derecha, izquierda: izquierda, bpm: 60),
        ]
    }

    // MARK: - Unidad 9 · Sostenidos y bemoles

    static func semitonos() -> [Paso] {
        [
            explica("Semitono",
                    "Un semitono es la distancia más pequeña del piano: de una tecla a la de al lado, sea blanca o negra. Mi–Fa y Si–Do son semitonos entre dos blancas, porque no hay negra en medio.",
                    notas: [64, 65, 71, 72]),
            explica("Tono", "Un tono son dos semitonos: de Do a Re hay un tono, con la negra en medio.", notas: [60, 61, 62]),
            pide("Toca la tecla que está un semitono por encima de Mi", [65]),
            pide("Toca la tecla un semitono por encima de Do", [61]),
            pide("Toca la tecla un tono por encima de Fa", [67]),
            pide("Toca la tecla un semitono por encima de Si", [72]),
            pide("Toca la tecla un semitono por debajo de Re", [61]),
            pide("Toca la tecla un tono por encima de Mi", [66]),
        ]
    }

    static func sostenidosBemoles() -> [Paso] {
        [
            explica("Sostenido ♯", "El sostenido sube la nota un semitono: Fa♯ es la negra a la derecha de Fa.",
                    notas: [66], pentagrama: true),
            toca(66, .guiada),
            explica("Bemol ♭", "El bemol la baja un semitono: Si♭ es la negra a la izquierda de Si.",
                    notas: [70], pentagrama: true, bemol: true),
            toca(70, .guiada, bemol: true),
            explica("Dos nombres", "Cada negra tiene dos nombres: Do♯ es la misma tecla que Re♭, y Fa♯ la misma que Sol♭.",
                    notas: [61]),
            toca(61, .guiada),
            toca(63, .guiada, bemol: true),
            toca(68, .guiada),
        ]
    }

    static func encuentraNegras() -> [Paso] {
        var p: [Paso] = [explica("Encuentra las negras", "Te digo el nombre y tú buscas la tecla, en cualquier octava.")]
        let negras: [(Int, Bool)] = [(61, false), (63, true), (66, false), (68, false), (70, true), (63, false), (61, true), (68, true), (70, false), (66, true)]
        for (nota, bemol) in (negras + negras.shuffled().prefix(4)).shuffled() {
            p.append(toca(nota, .nombre, octavaExacta: false, bemol: bemol))
        }
        return p
    }

    static func becuadros() -> [Paso] {
        [
            explica("El becuadro ♮", "El becuadro anula un sostenido o un bemol: la nota vuelve a ser la blanca.",
                    notas: [65], pentagrama: true),
            explica("Cuánto dura una alteración",
                    "Un sostenido o un bemol vale para todo el compás: si la misma nota se repite en ese compás, sigue alterada aunque no lo pongan otra vez. En el compás siguiente, vuelve a ser normal."),
            pregunta("Un Fa lleva ♯ al principio del compás. Más adelante, en el mismo compás, hay otro Fa sin nada. ¿Cómo se toca?",
                     ["Fa♯", "Fa"], 0),
            pregunta("¿Y si el segundo Fa está en el compás siguiente?", ["Fa♯", "Fa"], 1),
            pregunta("¿Qué hace el becuadro?", ["Sube un semitono", "Baja un semitono", "Anula la alteración"], 2),
        ]
    }

    static func leerAlteraciones() -> [Paso] {
        var p: [Paso] = [explica("Leer alteraciones", "La alteración va justo a la izquierda de la nota, a su misma altura.")]
        let notas = [61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 60]
        var anterior = -1
        for _ in 0..<14 {
            var nota = notas.randomElement()!
            while nota == anterior { nota = notas.randomElement()! }
            anterior = nota
            p.append(toca(nota, .pentagrama, bemol: Notas.esNegra(nota) && Bool.random()))
        }
        return p
    }

    static func piezasAlteraciones() -> [Paso] {
        [
            pieza("Con Fa♯", "sol4/1@2 fa#4/1@1 sol4/1@2 la4/1@3 | sol4/4@2", metronomo: false),
            pieza("Subida con Fa♯", "re4/1@1 mi4/1@2 fa#4/1@3 sol4/1@4 | la4/2@5 fa#4/2@3 | sol4/4@4", metronomo: false),
            pieza("Con Si♭", "fa4/1@1 sol4/1@2 la4/1@3 sib4/1@4 | la4/2@3 fa4/2@1 | sol4/1 la4/1 sib4/1 sol4/1 | fa4/4@1",
                  metronomo: false, bemoles: true),
            pieza("Con Si♭, con metrónomo", "fa4/1@1 sol4/1@2 la4/1@3 sib4/1@4 | la4/2@3 fa4/2@1 | sol4/1 la4/1 sib4/1 sol4/1 | fa4/4@1",
                  bpm: 66, bemoles: true),
        ]
    }

    // MARK: - Unidad 10 · Acordes

    static func triada() -> [Paso] {
        [
            explica("Qué es una tríada",
                    "Un acorde son varias notas tocadas a la vez. La tríada tiene tres, separadas por terceras: Do mayor es Do, Mi y Sol. En la partitura se apilan una encima de otra.",
                    notas: doMayor, pentagrama: true),
            explica("Cómo tocarla", "Con la mano en posición de Do, baja a la vez los dedos 1, 3 y 5. Las tres teclas tienen que sonar juntas.",
                    notas: doMayor),
            acorde(doMayor, "Do mayor", .guiada, dedos: "1 · 3 · 5"),
            acorde(doMayor, "Do mayor", .pentagrama),
            acorde(doMayor, "Do mayor", .pentagrama),
            explica("Solo con el nombre", "Ahora te digo el nombre del acorde y tú lo tocas."),
            acorde(doMayor, "Do mayor", .nombre),
            acorde(doMayor, "Do mayor", .nombre),
        ]
    }

    static func tresMayores() -> [Paso] {
        var p: [Paso] = [
            explica("Fa mayor", "Fa, La y Do. El mismo dibujo que Do mayor (una tecla sí, una no, una sí), empezando en Fa.",
                    notas: faMayor, pentagrama: true),
            acorde(faMayor, "Fa mayor", .guiada, dedos: "1 · 3 · 5"),
            explica("Sol mayor", "Sol, Si y Re. Otra vez el mismo dibujo, empezando en Sol.", notas: solMayor, pentagrama: true),
            acorde(solMayor, "Sol mayor", .guiada, dedos: "1 · 3 · 5"),
            explica("Mezcla", "Te digo el nombre y tú lo tocas. Mueve la mano entera de un acorde a otro."),
        ]
        let tres = [(doMayor, "Do mayor"), (faMayor, "Fa mayor"), (solMayor, "Sol mayor")]
        p += practicaAcordes(tres, veces: 6, .nombre)
        p.append(explica("Leyendo acordes", "Ahora los mismos acordes en la partitura."))
        p += practicaAcordes(tres, veces: 4, .pentagrama)
        return p
    }

    static func mayorMenor() -> [Paso] {
        var p: [Paso] = [
            explica("Acorde menor",
                    "Si en un acorde mayor bajas un semitono la nota del medio, se vuelve menor: Do mayor (Do-Mi-Sol) → Do menor (Do-Mi♭-Sol). Suena más triste.",
                    notas: [60, 63, 67], pentagrama: true, bemol: true),
            acorde([60, 63, 67], "Do menor", .guiada, dedos: "1 · 3 · 5", bemol: true),
            explica("Menores con teclas blancas", "Tres acordes menores usan solo blancas: Re menor (Re-Fa-La), Mi menor (Mi-Sol-Si) y La menor (La-Do-Mi).",
                    notas: [62, 65, 69]),
            acorde([62, 65, 69], "Re menor", .guiada),
            acorde([64, 67, 71], "Mi menor", .guiada),
            acorde([57, 60, 64], "La menor", .guiada),
        ]
        let seis = [(doMayor, "Do mayor"), (faMayor, "Fa mayor"), (solMayor, "Sol mayor"),
                    ([62, 65, 69], "Re menor"), ([64, 67, 71], "Mi menor"), ([57, 60, 64], "La menor")]
        p += practicaAcordes(seis, veces: 8, .nombre)
        return p
    }

    static func mayorMenorOido() -> [Paso] {
        var p: [Paso] = [
            explica("Escuchar acordes", "Oirás un acorde. Si suena alegre y abierto, es mayor; si suena triste u oscuro, menor. Puedes volver a escucharlo."),
        ]
        for _ in 0..<10 {
            let raiz = [55, 57, 59, 60, 62, 64, 65].randomElement()!
            let mayor = Bool.random()
            p.append(pregunta("¿Mayor o menor?", ["Mayor", "Menor"], mayor ? 0 : 1,
                              sonido: [raiz, raiz + (mayor ? 4 : 3), raiz + 7], separadas: false))
        }
        return p
    }

    static func inversiones() -> [Paso] {
        [
            explica("Inversiones",
                    "Un acorde se puede tocar con sus notas en otro orden: es una inversión. Do mayor fundamental: Do-Mi-Sol. Primera inversión: Mi-Sol-Do. Segunda inversión: Sol-Do-Mi. Sigue siendo Do mayor.",
                    notas: [64, 67, 72], pentagrama: true),
            acorde([60, 64, 67], "Do mayor (fundamental)", .guiada, exacto: true),
            acorde([64, 67, 72], "Do mayor (1.ª inversión)", .guiada, exacto: true),
            acorde([67, 72, 76], "Do mayor (2.ª inversión)", .guiada, exacto: true),
            acorde([64, 67, 72], "Do mayor (1.ª inversión)", .pentagrama, exacto: true),
            acorde([67, 72, 76], "Do mayor (2.ª inversión)", .pentagrama, exacto: true),
        ]
    }

    static func tresInversiones() -> [Paso] {
        var p: [Paso] = [explica("Tres acordes, nueve formas", "Do, Fa y Sol mayor en sus tres posiciones. Lee las notas exactas.")]
        let todas: [([Int], String)] = [
            ([60, 64, 67], "Do mayor"), ([64, 67, 72], "Do mayor"), ([55, 60, 64], "Do mayor"),
            ([65, 69, 72], "Fa mayor"), ([69, 72, 77], "Fa mayor"), ([60, 65, 69], "Fa mayor"),
            ([67, 71, 74], "Sol mayor"), ([59, 62, 67], "Sol mayor"), ([62, 67, 71], "Sol mayor"),
        ]
        for (notas, nombre) in todas.shuffled() {
            p.append(acorde(notas, nombre, .pentagrama, exacto: true))
        }
        return p
    }

    // MARK: - Unidad 11 · Progresiones

    static func tresPrincipales() -> [Paso] {
        var p: [Paso] = [
            explica("I, IV y V",
                    "En Do mayor, los acordes más importantes se construyen sobre la 1.ª, 4.ª y 5.ª nota de la escala: Do (I), Fa (IV) y Sol (V). Con ellos se acompañan muchísimas canciones."),
            explica("Con la izquierda", "Los mismos acordes en los graves: Do3-Mi3-Sol3, Fa2-La2-Do3 y Sol2-Si2-Re3, con los dedos 5, 3 y 1.",
                    notas: [48, 52, 55], clave: .fa, pentagrama: true),
            acorde([48, 52, 55], "Do mayor", .guiada, clave: .fa, dedos: "5 · 3 · 1"),
            acorde([41, 45, 48], "Fa mayor", .guiada, clave: .fa, dedos: "5 · 3 · 1"),
            acorde([43, 47, 50], "Sol mayor", .guiada, clave: .fa, dedos: "5 · 3 · 1"),
        ]
        p += practicaAcordes([(doMayor, "Do mayor"), (faMayor, "Fa mayor"), (solMayor, "Sol mayor")], veces: 6, .nombre)
        return p
    }

    static func cambiosAcorde() -> [Paso] {
        [
            explica("Moverse poco",
                    "Para cambiar rápido de acorde, usa inversiones cercanas: Do (Do-Mi-Sol) → Fa (Do-Fa-La) → Do → Sol (Si-Re-Sol) → Do. La mano casi no se mueve.",
                    notas: [60, 65, 69]),
            acorde([60, 64, 67], "Do mayor", .guiada, exacto: true),
            acorde([60, 65, 69], "Fa mayor (Do-Fa-La)", .guiada, exacto: true),
            acorde([59, 62, 67], "Sol mayor (Si-Re-Sol)", .guiada, exacto: true),
            pieza("Do – Fa – Do – Sol – Do", "do4+mi4+sol4/4 | do4+fa4+la4/4 | do4+mi4+sol4/4 | si3+re4+sol4/4 | do4+mi4+sol4/4", metronomo: false),
            pieza("Con metrónomo", "do4+mi4+sol4/4 | do4+fa4+la4/4 | do4+mi4+sol4/4 | si3+re4+sol4/4 | do4+mi4+sol4/4", bpm: 60),
            pieza("Más rápido", "do4+mi4+sol4/2 do4+fa4+la4/2 | do4+mi4+sol4/2 si3+re4+sol4/2 | do4+mi4+sol4/4", bpm: 66),
        ]
    }

    static func acordesPartidos() -> [Paso] {
        [
            explica("Arpegios", "Un acorde partido (arpegio) toca sus notas una detrás de otra en vez de a la vez."),
            pieza("Arpegios", "do4/1@1 mi4/1@3 sol4/1@5 mi4/1@3 | do4/1@1 fa4/1@2 la4/1@4 fa4/1 | si3/1@1 re4/1@2 sol4/1@5 re4/1 | do4/4@1",
                  metronomo: false),
            pieza("Arpegios, con metrónomo", "do4/1@1 mi4/1@3 sol4/1@5 mi4/1@3 | do4/1@1 fa4/1@2 la4/1@4 fa4/1 | si3/1@1 re4/1@2 sol4/1@5 re4/1 | do4/4@1",
                  bpm: 66),
        ]
    }

    static func progresion() -> [Paso] {
        let izquierda = "do3+mi3+sol3/4@5 | do3+fa3+la3/4 | si2+re3+sol3/4 | do3+mi3+sol3/4"
        return [
            explica("La progresión I–IV–V–I", "La misma idea con la izquierda: Do → Fa → Sol → Do, moviendo la mano lo mínimo."),
            pieza("I – IV – V – I", "", izquierda: izquierda, metronomo: false),
            pieza("Con metrónomo", "", izquierda: izquierda, bpm: 60),
        ]
    }

    static func melodiaAcordes() -> [Paso] {
        let derecha = "mi4/1@3 mi4/1 fa4/1 sol4/1 | sol4/1 fa4/1 mi4/1 re4/1 | do4/1 do4/1 re4/1 mi4/1 | mi4/1.5 re4/0.5 re4/2"
        let izquierda = "do3+mi3+sol3/4 | si2+re3+sol3/4 | do3+mi3+sol3/4 | si2+re3+sol3/4"
        return [
            explica("Melodía con acordes", "La derecha toca el Himno y la izquierda pone un acorde al principio de cada compás."),
            pieza("Himno con acordes", derecha, izquierda: izquierda, metronomo: false),
            pieza("Himno con acordes, con metrónomo", derecha, izquierda: izquierda, bpm: 56),
        ]
    }

    // MARK: - Unidad 12 · Escalas

    static func tetracordos() -> [Paso] {
        [
            explica("Tetracordo", "Cuatro notas seguidas separadas por tono, tono y semitono: Do-Re-Mi-Fa. Sol-La-Si-Do es otro igual.",
                    notas: [60, 62, 64, 65]),
            pieza("Primer tetracordo", "do4/1@1 re4/1@2 mi4/1@3 fa4/1@4", metronomo: false),
            pieza("Segundo tetracordo", "sol4/1@1 la4/1@2 si4/1@3 do5/1@4", metronomo: false),
            explica("La escala mayor", "La escala de Do mayor son los dos tetracordos unidos por un tono: Do Re Mi Fa · Sol La Si Do."),
        ]
    }

    static func formulaEscala() -> [Paso] {
        var p: [Paso] = [
            explica("La fórmula", "Tono, tono, semitono, tono, tono, tono, semitono. Cualquier escala mayor sigue esta fórmula, empiece donde empiece."),
        ]
        let parejas: [([Int], Int)] = [([64, 65], 1), ([60, 62], 0), ([71, 72], 1), ([67, 69], 0), ([65, 67], 0), ([69, 71], 0)]
        for (notas, correcta) in parejas.shuffled() {
            p.append(pregunta("¿Tono o semitono?", ["Tono", "Semitono"], correcta, notas: notas, melodia: true))
        }
        p.append(pieza("Escala de Do mayor", "do4/1 re4/1 mi4/1 fa4/1 | sol4/1 la4/1 si4/1 do5/1", metronomo: false))
        return p
    }

    static func pulgarDerecha() -> [Paso] {
        [
            explica("Paso del pulgar",
                    "Para tocar ocho notas con cinco dedos: Do-Re-Mi con 1-2-3 y, mientras el 3 toca Mi, el pulgar pasa por debajo hasta Fa. Después Fa-Sol-La-Si-Do con 1-2-3-4-5."),
            pieza("Subiendo", escalaDo, metronomo: false),
            explica("Bajando", "Al bajar es al revés: después del pulgar en Fa, el dedo 3 pasa por encima hasta Mi."),
            pieza("Bajando", escalaDoBajada, metronomo: false),
            pieza("Sube y baja, con metrónomo", escalaDo + " | " + escalaDoBajada, bpm: 60),
        ]
    }

    static func pulgarIzquierda() -> [Paso] {
        let subida = "do3/1@5 re3/1@4 mi3/1@3 fa3/1@2 | sol3/1@1 la3/1@3 si3/1@2 do4/1@1"
        let bajada = "do4/1@1 si3/1@2 la3/1@3 sol3/1@1 | fa3/1@2 mi3/1@3 re3/1@4 do3/1@5"
        return [
            explica("Con la izquierda",
                    "Subiendo: 5-4-3-2-1 de Do a Sol, y el dedo 3 cruza por encima del pulgar hasta La; luego 2-1 en Si y Do. Bajando, el pulgar pasa por debajo después de Sol."),
            pieza("Subiendo", "", izquierda: subida, metronomo: false),
            pieza("Bajando", "", izquierda: bajada, metronomo: false),
            pieza("Sube y baja, con metrónomo", "", izquierda: subida + " | " + bajada, bpm: 60),
        ]
    }

    static func regularidad() -> [Paso] {
        let corcheas = "do4/0.5@1 re4/0.5 mi4/0.5 fa4/0.5@1 sol4/0.5 la4/0.5 si4/0.5 do5/0.5@5 | do5/0.5@5 si4/0.5 la4/0.5 sol4/0.5 fa4/0.5@1 mi4/0.5@3 re4/0.5 do4/0.5@1"
        return [
            explica("Regularidad", "Una escala bonita tiene todas las notas igual de largas y de fuertes. Primero una nota por clic; luego dos por clic."),
            pieza("Negras", escalaDo + " | " + escalaDoBajada, bpm: 72),
            pieza("Corcheas", corcheas, bpm: 56),
            pieza("Corcheas, más rápido", corcheas, bpm: 66),
        ]
    }

    static func escalaManosJuntas() -> [Paso] {
        let izquierda = "do3/1@5 re3/1@4 mi3/1@3 fa3/1@2 | sol3/1@1 la3/1@3 si3/1@2 do4/1@1"
        return [
            explica("Manos juntas", "Las dos manos suben a la vez, una octava de distancia. Ojo: el pulgar derecho pasa en Fa y el dedo 3 izquierdo cruza en La. Ve despacio."),
            pieza("Escala con las dos manos", escalaDo, izquierda: izquierda, metronomo: false),
            pieza("Con metrónomo", escalaDo, izquierda: izquierda, bpm: 56),
        ]
    }

    static func dosOctavas() -> [Paso] {
        let escala = "do4/1@1 re4/1@2 mi4/1@3 fa4/1@1 | sol4/1@2 la4/1@3 si4/1@4 do5/1@1 | re5/1@2 mi5/1@3 fa5/1@1 sol5/1@2 | la5/1@3 si5/1@4 do6/2@5"
        return [
            explica("Dos octavas",
                    "Al llegar a Si con el dedo 4, el pulgar vuelve a pasar a Do5 y repites el dibujo. Digitación: 1 2 3 1 2 3 4 1 2 3 1 2 3 4 5."),
            pieza("Dos octavas", escala, metronomo: false),
            pieza("Con metrónomo", escala, bpm: 60),
        ]
    }

    // MARK: - Unidad 13 · Fa mayor

    static func armaduraFa() -> [Paso] {
        var p: [Paso] = [
            explica("Fa mayor", "Si aplicas la fórmula de la escala mayor empezando en Fa, la cuarta nota tiene que ser Si♭ y no Si."),
            explica("La armadura",
                    "Para no escribir el bemol cada vez, se pone una sola vez al principio de cada pentagrama: la armadura. Un bemol en la línea de Si significa que todos los Si son Si♭.",
                    notas: [70], pentagrama: true, bemol: true, armadura: -1),
        ]
        p += practica([65, 67, 69, 70, 72, 74, 76, 77], veces: 10, bemol: true, armadura: -1)
        return p
    }

    static func posicionFa() -> [Paso] {
        [
            explica("Posición de Fa", "Pulgar derecho en Fa4 y los demás dedos en Sol, La, Si♭ y Do5."),
            pieza("En posición de Fa", "fa4/1@1 sol4/1@2 la4/1@3 sib4/1@4 | do5/4@5", metronomo: false, armadura: -1, bemoles: true),
            pieza("De bajada", "do5/1@5 sib4/1@4 la4/1@3 sol4/1@2 | fa4/4@1", metronomo: false, armadura: -1, bemoles: true),
            explica("Escala de Fa mayor", "Aquí el pulgar pasa después del dedo 4: 1 2 3 4 · 1 2 3 4."),
            pieza("Escala de Fa mayor", "fa4/1@1 sol4/1@2 la4/1@3 sib4/1@4 | do5/1@1 re5/1@2 mi5/1@3 fa5/1@4", metronomo: false, armadura: -1, bemoles: true),
        ]
    }

    static func acordesFa() -> [Paso] {
        var p: [Paso] = [
            explica("I, IV y V en Fa", "Fa mayor (Fa-La-Do), Si♭ mayor (Si♭-Re-Fa) y Do mayor (Do-Mi-Sol).", notas: [70, 74, 77], bemol: true),
            acorde([65, 69, 72], "Fa mayor", .guiada),
            acorde([70, 74, 77], "Si♭ mayor", .guiada, bemol: true),
            acorde([60, 64, 67], "Do mayor", .guiada),
        ]
        p += practicaAcordes([([65, 69, 72], "Fa mayor"), ([70, 74, 77], "Si♭ mayor"), ([60, 64, 67], "Do mayor")], veces: 6, .nombre, bemol: true)
        return p
    }

    static func piezasFa() -> [Paso] {
        [
            pieza("Canción en Fa", "fa4/1@1 la4/1@3 do5/2@5 | sib4/1@4 la4/1 sol4/2@2 | la4/1@3 sol4/1 fa4/1 mi4/1 | fa4/4@1",
                  bpm: 66, armadura: -1, bemoles: true),
            pieza("Con bajos", "do5/1@5 la4/1@3 fa4/2@1 | sol4/1@2 la4/1 sib4/2@4 | la4/1@3 sol4/1 mi4/1 sol4/1 | fa4/4@1",
                  izquierda: "fa3/4@1 | sib2/4 | do3/4 | fa3/4@1", metronomo: false, armadura: -1, bemoles: true),
            pieza("Con bajos, con metrónomo", "do5/1@5 la4/1@3 fa4/2@1 | sol4/1@2 la4/1 sib4/2@4 | la4/1@3 sol4/1 mi4/1 sol4/1 | fa4/4@1",
                  izquierda: "fa3/4@1 | sib2/4 | do3/4 | fa3/4@1", bpm: 60, armadura: -1, bemoles: true),
        ]
    }

    // MARK: - Unidad 14 · Sol mayor

    static func armaduraSol() -> [Paso] {
        var p: [Paso] = [
            explica("Sol mayor", "En la escala de Sol mayor, la séptima nota tiene que ser Fa♯ para cumplir la fórmula."),
            explica("La armadura", "Un sostenido en la línea de Fa: todos los Fa son Fa♯.", notas: [66], pentagrama: true, armadura: 1),
        ]
        p += practica([67, 69, 71, 72, 74, 76, 78, 79], veces: 10, armadura: 1)
        return p
    }

    static func posicionSol() -> [Paso] {
        [
            explica("Posición de Sol", "Pulgar derecho en Sol4 y los demás en La, Si, Do5 y Re5. La izquierda, con el meñique en Sol2."),
            pieza("Derecha", "sol4/1@1 la4/1@2 si4/1@3 do5/1@4 | re5/4@5", metronomo: false, armadura: 1),
            pieza("Izquierda", "", izquierda: "sol2/1@5 la2/1@4 si2/1@3 do3/1@2 | re3/4@1", metronomo: false, armadura: 1),
            pieza("Escala de Sol mayor", "sol4/1@1 la4/1@2 si4/1@3 do5/1@1 | re5/1@2 mi5/1@3 fa#5/1@4 sol5/1@5", metronomo: false, armadura: 1),
        ]
    }

    static func leerSol() -> [Paso] {
        var p: [Paso] = [explica("Leer en Sol", "Recuerda la armadura: cada Fa que veas es Fa♯, en las dos claves.")]
        p += practica([67, 69, 71, 72, 74, 78, 66], veces: 7, armadura: 1)
        p += practica([43, 45, 47, 48, 50, 54, 55], veces: 7, clave: .fa, armadura: 1)
        return p
    }

    static func transportar() -> [Paso] {
        [
            explica("Transportar",
                    "Transportar es tocar la misma canción empezando en otra nota. El Himno en Do empieza en Mi; en Sol empieza en Si. Mismos dedos, misma forma: solo cambia la posición."),
            pieza("Himno en Sol", "si4/1@3 si4/1 do5/1@4 re5/1@5 | re5/1 do5/1 si4/1 la4/1@2 | sol4/1@1 sol4/1 la4/1 si4/1 | si4/1.5 la4/0.5 la4/2",
                  metronomo: false, armadura: 1),
            pieza("Himno en Sol, con metrónomo", "si4/1@3 si4/1 do5/1@4 re5/1@5 | re5/1 do5/1 si4/1 la4/1@2 | sol4/1@1 sol4/1 la4/1 si4/1 | la4/1.5 sol4/0.5 sol4/2",
                  bpm: 66, armadura: 1),
        ]
    }

    static func piezasSol() -> [Paso] {
        [
            pieza("Canción en Sol", "sol4/1@1 si4/1@3 re5/2@5 | do5/1@4 si4/1 la4/2@2 | si4/1@3 la4/1 sol4/1 fa#4/1 | sol4/4",
                  izquierda: "sol2/4@5 | do3/4@2 | re3/4@1 | sol2/4@5", metronomo: false, armadura: 1),
            pieza("Con metrónomo", "sol4/1@1 si4/1@3 re5/2@5 | do5/1@4 si4/1 la4/2@2 | si4/1@3 la4/1 sol4/1 fa#4/1 | sol4/4",
                  izquierda: "sol2/4@5 | do3/4@2 | re3/4@1 | sol2/4@5", bpm: 60, armadura: 1),
        ]
    }

    // MARK: - Unidad 15 · Repaso final

    static func tresPiezas() -> [Paso] {
        [
            pieza("Estrellita", "do4/1@1 do4/1 sol4/1@5 sol4/1 | la4/1 la4/1 sol4/2 | fa4/1@4 fa4/1 mi4/1 mi4/1 | re4/1 re4/1 do4/2@1",
                  izquierda: "do3/4 | fa2/2 do3/2 | sol2/2 do3/2 | sol2/2 do3/2", bpm: 72),
            pieza("Martinillo con bajos", "do4/1@1 re4/1 mi4/1 do4/1 | do4/1 re4/1 mi4/1 do4/1 | mi4/1@3 fa4/1 sol4/2 | mi4/1 fa4/1 sol4/2",
                  izquierda: "do3/4 | do3/4 | do3/4 | do3/4", bpm: 72),
            pieza("Himno con acordes", "mi4/1@3 mi4/1 fa4/1 sol4/1 | sol4/1 fa4/1 mi4/1 re4/1 | do4/1 do4/1 re4/1 mi4/1 | re4/1.5 do4/0.5 do4/2",
                  izquierda: "do3+mi3+sol3/4 | si2+re3+sol3/4 | do3+mi3+sol3/4 | si2+re3+sol3/2 do3+mi3+sol3/2", bpm: 66),
        ]
    }

    static func pruebaLectura() -> [Paso] {
        var p: [Paso] = [explica("Prueba de lectura", "Veinte notas en las dos claves, algunas con alteraciones. Sin prisa.")]
        p += practica([48, 50, 52, 53, 54, 55, 57, 59, 60, 62, 64, 65, 66, 67, 69, 70, 71, 72], veces: 20, doble: true)
        return p
    }

    static func escalasMemoria() -> [Paso] {
        [
            explica("De memoria", "Sin partitura: toca cada escala subiendo una octava, con su digitación."),
            pieza("Escala de Do mayor (desde Do4)", escalaDo, metronomo: false, ayuda: .nombre),
            pieza("Escala de Fa mayor (desde Fa4)", "fa4/1 sol4/1 la4/1 sib4/1 | do5/1 re5/1 mi5/1 fa5/1", metronomo: false, ayuda: .nombre, bemoles: true),
            pieza("Escala de Sol mayor (desde Sol4)", "sol4/1 la4/1 si4/1 do5/1 | re5/1 mi5/1 fa#5/1 sol5/1", metronomo: false, ayuda: .nombre),
        ]
    }

    static func siguiente() -> [Paso] {
        [
            explica("¡Enhorabuena!", "Ya lees en las dos claves, tocas con metrónomo y con las dos manos, y conoces acordes, escalas y tres tonalidades."),
            explica("Canciones", "En Canciones tienes las notas cayendo: prueba las incluidas y añade tus propios archivos .mid. Empieza en modo Espera y a poca velocidad."),
            explica("Cómo seguir", "Un poco cada día rinde más que mucho de golpe: unos 15 minutos diarios. Repite las lecciones con menos estrellas y sube el metrónomo poco a poco."),
        ]
    }
}
