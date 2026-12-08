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
- **Lecciones** (estilo Simply Piano / Duolingo; el usuario quiere aprender a la vez partitura, teclas y acordes).
  **Temario (8/12/2026) basado en el de madiers/piano-midi (MIT)**, 15 unidades / ~75 lecciones: primeros pasos,
  ritmo, posición de Do (derecha e izquierda), lectura por notas de referencia (Do central, Sol, Fa), intervalos,
  corcheas, manos juntas, sostenidos/bemoles, acordes (mayor/menor, inversiones), progresiones, escalas (paso del
  pulgar), Fa mayor, Sol mayor, repaso. **Los ids de las lecciones no se cambian** (guardan las estrellas; las del
  temario antiguo `u1l1`… se reutilizaron). Desbloqueo: primera, ya hecha o anterior hecha.
  `Curso.swift`: tipos de paso = explicación (avanza sola: 2 s + 0,25 s/palabra, con barra y botón), tocar (nota,
  acorde, "cualquiera de", acorde exacto para inversiones; ayuda guiada / pentagrama / nombre), pieza (con o sin
  metrónomo; `cualquierTecla` para ritmo) y pregunta (botones; con partitura o sonido). Figuras como texto:
  `f("do4/1@1 re4/0.5 -/2 do4+mi4+sol4/4 fa#4/1 sib3/2")` (nota/pulsos@dedo).
  `LeccionView.swift` (2 fallos → enseña la tecla; explica el fallo con `Explicador`: otra octava, falta/sobra
  alteración, tecla de al lado; estrellas 0 fallos = 3, ≤3 = 2, resto 1), `PiezaView.swift` (sin metrónomo: en orden;
  con metrónomo: compás de cuenta, ±0,12 s bien, ±0,24 s casi, ventana ≤0,4 s; aprobada con ≥75 % a tiempo; dice si
  tiendes a adelantarte), `Progreso.swift` (UserDefaults).
- **Audio** (`Audio.swift`): `Metronomo` = un compás de clics en bucle en `AVAudioPlayerNode` programado por hora
  del sistema; tiempos en el reloj de `CACurrentMediaTime()` (+ latencia de salida), igual que las teclas MIDI
  (`midi.pulsaciones` manda `(nota, instante)` con la marca de tiempo del paquete). `Sintetizador` = notas con
  armónicos para los ejercicios de oído. "Tocar libre" tiene metrónomo (bpm 40–200, 2/4, 3/4, 4/4).
- Partitura: `Partitura.swift` dibuja con la fuente **Bravura** (SMuFL, SIL OFL; `Recursos/Bravura.otf`, licencia al
  lado) por Core Text: 1 cuerpo = 4 espacios; cabezas centradas en su línea base; plicas a mano (3,5 espacios),
  banderas, puntillos, silencios, compás, armadura (±1), alteraciones (con becuadro si contradice la armadura),
  segundas desplazadas, dedos, pentagrama doble y sistemas que pasan de página según el pulso actual.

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
