import SwiftUI

enum Notas {
    static let nombres = ["Do", "Do#", "Re", "Re#", "Mi", "Fa", "Fa#", "Sol", "Sol#", "La", "La#", "Si"]

    /// Posicion de cada nota dentro de la escala (Do = 0 ... Si = 6); las negras usan la blanca de su izquierda.
    private static let letra = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]

    /// Nombre de la nota sin octava (60 -> "Do").
    static func nombre(_ nota: Int) -> String {
        nombres[nota % 12]
    }

    /// Nombre con octava; el Do central (60) es Do4.
    static func nombreConOctava(_ nota: Int) -> String {
        "\(nombre(nota))\(nota / 12 - 1)"
    }

    static func esNegra(_ nota: Int) -> Bool {
        [1, 3, 6, 8, 10].contains(nota % 12)
    }

    /// Numero de nota blanca contando desde el Do0 (sirve para colocarla en el pentagrama).
    static func diatonico(_ nota: Int) -> Int {
        (nota / 12 - 1) * 7 + letra[nota % 12]
    }
}

enum Clave {
    case sol, fa

    /// Nota (en `Notas.diatonico`) de la linea de abajo del pentagrama: Mi4 en clave de sol, Sol2 en clave de fa.
    var lineaInferior: Int { self == .sol ? 30 : 18 }

    /// Simbolo de la clave en la fuente Bravura.
    var glifo: UniChar { self == .sol ? 0xE050 : 0xE062 }

    /// Linea (0 = la de abajo) sobre la que se apoya el simbolo: Sol (2.a) o Fa (4.a).
    var lineaDelGlifo: Int { self == .sol ? 1 : 3 }
}

extension Color {
    static let acento = Color(red: 0xCF / 255, green: 0x52 / 255, blue: 0x25 / 255)
    static let pista = Color(red: 0xF6 / 255, green: 0xC0 / 255, blue: 0xA8 / 255)
    static let fondo = Color(red: 0x0B / 255, green: 0x0B / 255, blue: 0x0C / 255)
    static let superficie = Color(red: 0x14 / 255, green: 0x14 / 255, blue: 0x16 / 255)
    static let superficie2 = Color(red: 0x1B / 255, green: 0x1B / 255, blue: 0x1E / 255)
    static let textoSecundario = Color(red: 0xA1 / 255, green: 0xA1 / 255, blue: 0xAA / 255)
}
