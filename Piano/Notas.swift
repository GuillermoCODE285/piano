import SwiftUI

enum Notas {
    static let nombres = ["Do", "Do#", "Re", "Re#", "Mi", "Fa", "Fa#", "Sol", "Sol#", "La", "La#", "Si"]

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
}

extension Color {
    static let acento = Color(red: 0xCF / 255, green: 0x52 / 255, blue: 0x25 / 255)
    static let fondo = Color(red: 0x0B / 255, green: 0x0B / 255, blue: 0x0C / 255)
    static let superficie = Color(red: 0x14 / 255, green: 0x14 / 255, blue: 0x16 / 255)
    static let textoSecundario = Color(red: 0xA1 / 255, green: 0xA1 / 255, blue: 0xAA / 255)
}
