# Piano

App de iPhone para aprender piano desde cero con un teclado conectado por cable MIDI.
Idioma: todo en español (respuestas, textos de la app y comentarios).

**Repositorio PÚBLICO** (GitHub, para compilar gratis en sus Mac): nunca subir nada privado.
Nada de correos, nombres completos, tokens, rutas del ordenador ni datos personales. Los commits
usan la dirección noreply de GitHub (configurada solo en este repo). Revisar `git diff` antes de cada commit.

## Cómo se compila e instala (sin Mac y sin pagar)
1. El código se escribe en Windows. `project.yml` describe el proyecto (XcodeGen); el `.xcodeproj` no se sube.
2. Cada push a `main` lanza `.github/workflows/compilar.yml` en un Mac de GitHub Actions: genera el proyecto,
   compila sin firmar y deja `Piano.ipa` como artefacto (14 días). Descargar con
   `gh run download -n Piano-ipa -D compilado` (la carpeta `compilado/` está en `.gitignore`).
3. Se instala en el iPhone con Sideloadly o AltStore (Windows), que firman con un Apple ID gratuito.
   La firma caduca a los 7 días: hay que refrescarla (los datos de la app no se pierden).
- No se puede probar en el PC: los errores de compilación se ven en GitHub Actions y los de uso, en el
  registro de la app (botón "Registro" → "Copiar").
- Swift 5 (`SWIFT_VERSION 5.0`), iOS 16+, solo iPhone, modo oscuro.

## Estado
- Esqueleto: lee todos los teclados MIDI (CoreMIDI, `MIDIManager.swift`), pinta las teclas pulsadas
  (`TecladoView.swift`, Do2–Do7) y sus nombres (Do central = Do4). Probado en el iPhone con el teclado: funciona.
- El teclado se encoge para caber entero en el ancho de la pantalla (sin desplazamiento).

- Teclado del usuario: 88 teclas. "Tocar libre" (`ContentView`) enseña las 88 encogidas al ancho.
- **Lecciones** (estilo Simply Piano / Duolingo; el usuario quiere aprender a la vez partitura, teclas y acordes):
  `Curso.swift` (unidades → lecciones → pasos: explicación o "tocar" con ayuda guiada / pentagrama / nombre),
  `LeccionView.swift` (comprueba lo que se toca con `midi.pulsaciones`; 2 fallos → enseña la tecla; estrellas:
  0 fallos = 3, ≤3 = 2, resto 1), `InicioView.swift` (camino; cada lección se desbloquea al terminar la anterior),
  `Progreso.swift` (estrellas y aciertos/fallos por nota en UserDefaults). Acordes: valen en cualquier octava.
- Partitura: `Pentagrama.swift` dibuja con la fuente **Bravura** (SMuFL, SIL OFL; `Recursos/Bravura.otf`, licencia al
  lado) por Core Text: 1 cuerpo = 4 espacios; origen de la clave de sol en la 2.ª línea, de fa en la 4.ª; redondas.

- **Canciones con notas cayendo** (estilo Synthesia): `CancionesView` (lista), `CancionView` (Canvas + teclado
  alineados con `TecladoView.marco`), `Reproductor` (reloj con CADisplayLink; modo Espera = se para hasta tocar
  el grupo de notas; modo Ritmo = margen ±0,25 s reales; manos, solo melodía, velocidad 50/75/100 %).
  Mano derecha naranja, izquierda azul `#4F8EF7`. Se ven 3 s reales por delante.
  Incluidas (libres de derechos, en `Canciones.swift`): Estrellita, Martinillo, Himno de la alegría (2 manos), Cumpleaños feliz.
  **Canciones con derechos: NUNCA en el repo** (`.gitignore` bloquea `*.mid` y `Canciones/`). El usuario las añade en la
  app desde Archivos/OneDrive; se copian a Documents de la app (visible en Archivos → En mi iPhone → Piano).
  Lectura de `.mid` con AudioToolbox (`MusicSequence`): sin batería (canal 10); con varias pistas la más aguda = derecha.
  Copia local de prueba: `Panel\Proyectos\Piano\Canciones\` (fuera del repo).

## Plan
Usuario que empieza desde cero; app solo para él, sin IA. Plan por niveles: notas y postura → escala de Do
con metrónomo → tríadas mayores/menores → inversiones → séptimas → progresiones → manos separadas → ritmo.
Sesión diaria de ~15 min, adaptada a aciertos (repaso de fallos, tempo que sube al dominar).
