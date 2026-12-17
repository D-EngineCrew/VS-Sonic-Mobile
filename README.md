# VS Sonic — Port a Android (APK)

Port completo del mod **VS Sonic (Pico-Mix)** de Friday Night Funkin' (Psych Engine 0.7.3) de PC (`Sonic.exe`) a Android (`.apk`).

## Qué tiene el port

- **Todo el mod**: las 3 canciones (Trinity, Thriller Gen, Maigo), los menús hechos con scripts (título, menú principal, data select, opciones, galería, computadora, reproductor de música, créditos, post-créditos), game overs, pantalla de resultados, checkpoints, cinemáticas en video (hxvlc), shaders, eventos y diálogos de Maigo.
- **Ventana simulada estilo Windows**: la pantalla del celular es un pequeño escritorio de Windows (fondo, íconos, barra de tareas con reloj) y el juego corre dentro de una ventana con su barra de título y los 3 botones:
  - **─ encoger**: minimiza la ventana (el juego se pausa). Para volver, toca el ícono del juego en la barra de tareas o en el escritorio.
  - **□ pantalla completa**: el juego llena toda la pantalla. Para salir, toca dos veces la pestañita de arriba al centro.
  - **✕ cerrar**: pregunta antes de cerrar el juego.
- **Efectos "hacker"** del mod, hechos sobre el escritorio simulado: la ventana se mueve, tiembla, cambia de tamaño y de título, se vuelve transparente (Trinity deja ver el escritorio), se esconde la barra de tareas, se cierran las ventanas, Kyokai "cierra el juego", etc.
- **Errores ocultos por defecto**: los errores de scripts Lua/HScript ya no salen en pantalla ni como ventanas. Se guardan en `logs/script_errors.txt`. Se pueden volver a mostrar en *Options > Controls > Script Errors*.
- **Controles táctiles**: en las canciones, 4 carriles (hitbox) que cubren toda la pantalla aunque la ventana se mueva, y botón de pausa. En los menús, flechas + A + B. El botón *Atrás* de Android = BACK / pausa. Teclado y mando físicos también funcionan.
- **Optimización**: solo 64 bits (arm64), caché de texturas en la GPU (mucha menos RAM), shaders corregidos para las GPU de celular (OpenGL ES), optimizaciones del compilador, PNG comprimidos sin pérdida y videos re-comprimidos al compilar, sin pantalla de carga extra.

## Opciones nuevas (Options > CONTROLS en el celular)

| Opción | Qué hace |
|---|---|
| Touch Opacity | Qué tan visibles son los botones y el hitbox |
| Hitbox Hints | Colores de las flechas en los 4 carriles |
| Fullscreen | Pantalla completa o ventana simulada |
| Script Errors | Mostrar los errores de scripts en pantalla |
| Keyboard Binds | Teclas de un teclado físico |

## Cómo se compila

GitHub Actions (`.github/workflows/build-android.yml`) compila solo en cada push a `main`
(o a mano: *Actions > Build APK > Run workflow*). Usa Node.js 24, `actions/checkout@v6`,
`actions/setup-java@v5` (Java 17), Haxe 4.3.6, NDK r21e y versiones fijas de las librerías
(lime 8.1.3, openfl 9.3.3, flixel 5.6.2, SScript 7.7.0, hxvlc 2.1.4...).

El APK queda en **Releases > latest** (`VS-Sonic-Mobile.apk`) y también como artifact del workflow.

## Estructura

```
source/            motor (Psych Engine 0.7.3 + port móvil + lo que el Sonic.exe tenía agregado)
  mobile/VirtualWindow.hx   escritorio + ventana simulada + efectos de ventana
  mobile/TouchOverlay.hx    controles táctiles
  mobile/ScriptPatcher.hx   manda el código de ventana de los scripts a la ventana simulada
  mobile/ShaderFixer.hx     arregla los shaders para OpenGL ES
  states/CustomState.hx     estados hechos con HScript (mods/Sonic/states/*.hx)
  objects/MaigoSpeaker.hx   el cuadro de diálogo de Maigo
assets/            assets base del juego (de la versión de PC) + controles
mods/Sonic/        el mod completo
overrides/         scripts del mod adaptados a Android (ya aplicados dentro de mods/Sonic)
pc_original/       lo que es solo de Windows (Sonic.exe, .dll, plugins de VLC...): se guarda, no va en el APK
termux/            script que arma y sube este repositorio (el mod de PC se pone en mod/ o en Descargas)
```

## Primera vez que se abre el juego

El juego copia sus archivos a `Android/data/com.dengine.vssonic/files` (tarda un poco, solo la primera
vez y después de actualizar el APK). Ahí también quedan `logs/` y las partidas guardadas.
