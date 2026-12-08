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

## Plan
Usuario que empieza desde cero; app solo para él, sin IA. Plan por niveles: notas y postura → escala de Do
con metrónomo → tríadas mayores/menores → inversiones → séptimas → progresiones → manos separadas → ritmo.
Sesión diaria de ~15 min, adaptada a aciertos (repaso de fallos, tempo que sube al dominar).
