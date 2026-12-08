import Foundation

/// Lo que llevas hecho; se guarda en el iPhone (UserDefaults) y no se pierde al reinstalar con la misma firma.
final class Progreso: ObservableObject {
    @Published private(set) var estrellas: [String: Int]
    private(set) var aciertos: [String: Int]
    private(set) var fallos: [String: Int]

    private let almacen = UserDefaults.standard

    init() {
        estrellas = almacen.dictionary(forKey: "estrellas") as? [String: Int] ?? [:]
        aciertos = almacen.dictionary(forKey: "aciertos") as? [String: Int] ?? [:]
        fallos = almacen.dictionary(forKey: "fallos") as? [String: Int] ?? [:]
    }

    func completar(_ id: String, estrellas nuevas: Int) {
        estrellas[id] = max(nuevas, estrellas[id] ?? 0)
        almacen.set(estrellas, forKey: "estrellas")
    }

    /// Abierta si es la primera, si ya la hiciste o si hiciste la anterior.
    /// (Las lecciones del temario antiguo conservan su id: lo ya hecho sigue contando aunque haya cambiado de sitio.)
    func desbloqueada(_ leccion: Leccion) -> Bool {
        guard let i = Curso.todas.firstIndex(where: { $0.id == leccion.id }) else { return false }
        return i == 0 || estrellas[leccion.id] != nil || estrellas[Curso.todas[i - 1].id] != nil
    }

    /// Aciertos y fallos por nota o acorde (para repasar lo que mas cuesta en el plan diario).
    func anotar(_ clave: String, acierto: Bool) {
        if acierto {
            aciertos[clave, default: 0] += 1
            almacen.set(aciertos, forKey: "aciertos")
        } else {
            fallos[clave, default: 0] += 1
            almacen.set(fallos, forKey: "fallos")
        }
    }
}
