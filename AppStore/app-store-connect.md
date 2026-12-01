# App Store Connect: todo lo que hay que rellenar

Guía campo a campo para publicar la app en la Mac App Store, en el orden en que aparecen en App Store Connect. Los textos están en español (idioma principal) y en inglés, y cumplen los límites de caracteres de cada campo.

Todo el material está en esta carpeta:

| Qué | Dónde |
| --- | --- |
| Icono 1024 × 1024 (forma de macOS) | `assets/icono-1024.png` |
| Logo cuadrado sin forma ni sombra (web, redes) | `assets/logo-cuadrado-1024.png` |
| Capturas 2560 × 1600, español | `capturas/es-1-…png` a `capturas/es-5-…png` |
| Capturas 2560 × 1600, inglés | `capturas/en-1-…png` a `capturas/en-5-…png` |
| Política de privacidad (web) | `../docs/privacidad.html` |
| Página de soporte (web) | `../docs/index.html` |

---

## 0. Antes de empezar

- [ ] **Apple Developer Program** activo (99 $/año) con el equipo `25G3Q8388L`.
- [ ] **Nombre decidido** (ver el apartado 2). Una vez elegido hay que ponerlo también dentro de la app, que hoy se llama «Mixer»: el nombre de la tienda y el que se ve en el Mac deben coincidir.
- [ ] **Páginas web publicadas** (privacidad y soporte). El repositorio es público, así que basta con activar GitHub Pages: *Settings → Pages → Branch: `main`, carpeta `/docs`*. Las direcciones quedarán así:
  - Soporte: `https://eljommys.github.io/mac-audio-mixer/`
  - Privacidad: `https://eljommys.github.io/mac-audio-mixer/privacidad.html`

## 1. Crear la app (*Apps → + → Nueva app*)

| Campo | Valor |
| --- | --- |
| Plataforma | macOS |
| Nombre | Mixbar: volumen por app |
| Idioma principal | Español (España) |
| ID del paquete (*Bundle ID*) | `com.rackslabs.mixer` — regístralo antes en *Certificates, Identifiers & Profiles* si no aparece. **No se puede cambiar después.** |
| SKU | `mixbar-mac-001` (interno, no lo ve nadie) |
| Acceso de usuarios | Acceso completo |

## 2. Nombre

El nombre de la tienda debe ser único en toda la App Store. «Mixer» a secas casi seguro que está cogido, y ya existen *Volume Mixer*, *Fader*, *VolumeHub*, *SoundDial*, *Fabar*, *MACA*, *App Volume* y *VoluMate*.

| Opción | Por qué |
| --- | --- |
| **Mixbar** (recomendado) | *Mixer* + *menu bar*: dice qué es y dónde vive. Corto, funciona en español e inglés, y no aparece en la tienda. |
| Volumix | Volumen + mix. Muy claro, pero más genérico. |
| Mezcla | Español puro; en inglés pierde sentido. |
| Faderbar | Más técnico (los *faders* de una mesa de mezclas). |

Detrás de los dos puntos va lo que hace, para que salga en las búsquedas: «Mixbar: volumen por app» / «Mixbar: Per-App Volume». Si eliges otro nombre, cambia solo la primera palabra.

## 3. Información de la app (*App Information*)

| Campo | Español | Inglés |
| --- | --- | --- |
| Nombre (máx. 30) | Mixbar: volumen por app | Mixbar: Per-App Volume |
| Subtítulo (máx. 30) | Cada app, a su volumen | Every app at its own volume |

| Campo | Valor |
| --- | --- |
| Categoría principal | Utilidades |
| Categoría secundaria | Música |
| Derechos de contenido | No contiene, muestra ni accede a contenido de terceros. |
| Clasificación por edades | Ver el apartado 6 (resultado: 4+). |

## 4. Precio y disponibilidad

| Campo | Recomendación |
| --- | --- |
| Precio | Pago único entre 4,99 € y 9,99 €. La competencia va de gratis con compras (Fader, MACA, Fabar) a 12,99 $ (SoundDial). Un pago único, sin suscripción, es un buen argumento. |
| Disponibilidad | Todos los países |
| Mac con Apple Silicon e Intel | Sí (la app es universal) |

## 5. Privacidad de la app (*App Privacy*)

| Pregunta | Respuesta |
| --- | --- |
| URL de la política de privacidad | `https://eljommys.github.io/mac-audio-mixer/privacidad.html` |
| ¿Tú o tus socios recogéis datos de esta app? | **No, no recogemos datos de esta app.** |

Resultado en la ficha: **«No se recopilan datos»**. Es cierto: la app no tiene conexión a internet, ni cuentas, ni analítica. Lo que guarda (volúmenes, dispositivos elegidos, el atajo) se queda en el Mac.

## 6. Clasificación por edades

Responde **No / Ninguno** a todas las preguntas: violencia, contenido sexual, lenguaje, drogas, apuestas, terror, contenido médico, navegación web sin restricciones, contenido generado por usuarios, mensajería, publicidad, compras dentro de la app, controles parentales y verificación de edad. Resultado: **4+**.

## 7. Versión 1.0 (*macOS App → 1.0 Prepare for Submission*)

### Capturas de pantalla

Tamaño admitido: 2560 × 1600 (16:10). Sube las cinco en orden; la primera es la que más se ve.

| # | Archivo | Mensaje |
| --- | --- | --- |
| 1 | `capturas/es-1-volumen-por-app.png` | Cada app, a su volumen. |
| 2 | `capturas/es-2-varios-dispositivos.png` | Suena en varios sitios a la vez. |
| 3 | `capturas/es-3-teclas-de-volumen.png` | Tus teclas de volumen, para todo. |
| 4 | `capturas/es-4-silencio.png` | Silencia solo lo que molesta. |
| 5 | `capturas/es-5-privado.png` | Ligero y privado. |

En la localización inglesa, las mismas con el prefijo `en-`. Las capturas se regeneran con:

```bash
scripts/build.sh
open -n -W build/Build/Products/Debug/Mixer.app --args --selftest screenshots -AppleLanguages "(es)"
open -n -W build/Build/Products/Debug/Mixer.app --args --selftest screenshots -AppleLanguages "(en)"
# Salen en ~/Library/Containers/com.rackslabs.mixer/Data/tmp/screenshots
```

### Texto promocional (máx. 170, se puede cambiar sin nueva versión)

**ES:** El mezclador de volumen que le faltaba a tu Mac: baja la música sin tocar la videollamada y haz sonar varios altavoces a la vez.

**EN:** The volume mixer your Mac was missing: turn the music down without touching your call, and play through several speakers at once.

### Descripción (máx. 4000)

**ES:**

```
Mixbar añade a la barra de menús el mezclador de volumen que le faltaba a tu Mac.

Cada app que suena aparece sola en la lista, sin configurar nada. Mueve su deslizador y cambia solo su volumen: baja la música mientras hablas, silencia una pestaña ruidosa o deja el navegador a la mitad mientras ves una película.

VOLUMEN POR APP
• Un deslizador y un botón de silencio para cada aplicación.
• Las apps aparecen solas en cuanto emiten sonido.
• Medidores de nivel en tiempo real.
• Recuerda el volumen de cada app.

TUS DISPOSITIVOS DE SALIDA
• Cambia de altavoces a auriculares con un clic.
• Haz sonar varios dispositivos a la vez, sincronizados.
• Volumen propio para cada dispositivo y un control general para todos.
• Las teclas de volumen del teclado mueven todos los dispositivos activos.

SIEMPRE A MANO
• Vive en la barra de menús, sin icono en el Dock.
• Ábrelo desde cualquier sitio con un atajo de teclado que eliges tú.
• Si la cámara del MacBook tapa su icono, sigue disponible con el atajo.
• Puede abrirse sola al iniciar sesión.

LIGERO Y PRIVADO
• No instala drivers ni extensiones del sistema: usa la tecnología de audio integrada en macOS.
• Solo interviene en las apps cuyo volumen cambias; el resto suena exactamente igual.
• El sonido se procesa en tu Mac al momento. No se graba, no se guarda y no sale de tu Mac.
• Sin cuentas, sin anuncios, sin recogida de datos.

La primera vez que cambies el volumen de una app, macOS te pedirá permiso para que Mixbar acceda al audio del sistema. Es necesario para poder ajustarlo.

Requiere macOS 14.2 o posterior.
```

**EN:**

```
Mixbar adds the volume mixer your Mac was missing to the menu bar.

Every app that plays sound shows up in the list on its own, with nothing to set up. Move its slider and only that app changes: turn the music down while you talk, mute a noisy tab, or keep your browser at half volume while you watch a film.

PER-APP VOLUME
• A slider and a mute button for every app.
• Apps appear automatically as soon as they play sound.
• Real-time level meters.
• Remembers each app's volume.

YOUR OUTPUT DEVICES
• Switch from speakers to headphones with one click.
• Play through several devices at once, in sync.
• A volume for each device and one master control for all of them.
• Your keyboard's volume keys move every active device.

ALWAYS AT HAND
• Lives in the menu bar, with no Dock icon.
• Open it from anywhere with a keyboard shortcut you choose.
• If the MacBook camera notch hides its icon, the shortcut still works.
• Can open automatically at login.

LIGHT AND PRIVATE
• No drivers or system extensions: it uses the audio technology built into macOS.
• It only steps in for the apps whose volume you change; everything else plays exactly as before.
• Sound is processed on your Mac in real time. It is never recorded, stored or sent anywhere.
• No accounts, no ads, no data collection.

The first time you change an app's volume, macOS asks you to let Mixbar access system audio. This is needed to adjust it.

Requires macOS 14.2 or later.
```

### Palabras clave (máx. 100, separadas por comas sin espacios)

No repiten palabras del nombre ni del subtítulo (Apple ya las tiene en cuenta) ni usan marcas de otros.

**ES:** `mezclador,audio,sonido,altavoces,auriculares,salida,silenciar,barra de menús,mixer,control`

**EN:** `mixer,audio,sound,speakers,headphones,output,mute,menu bar,sound control,loudness,fader`

### URLs

| Campo | Valor |
| --- | --- |
| URL de soporte (obligatoria) | `https://eljommys.github.io/mac-audio-mixer/` |
| URL de marketing (opcional) | La misma, o una página propia si la haces. |

### Datos de la versión

| Campo | Valor |
| --- | --- |
| Versión | 1.0.0 (`MARKETING_VERSION` en `project.yml`) |
| Copyright | © 2026 Jommys |
| Compilación | La que subas desde Xcode (apartado 9). |

### Información para la revisión (*App Review Information*)

| Campo | Valor |
| --- | --- |
| ¿Requiere iniciar sesión? | No |
| Contacto | Tu nombre, teléfono y correo (los ve solo Apple). |
| Notas | El texto de abajo, en inglés. |

```
Mixbar is a menu bar utility (LSUIElement) that provides per-app volume control. There is no Dock icon
and no main window: after launch, click the slider icon in the menu bar. On MacBooks with a camera notch
and a full menu bar, macOS may hide the icon behind the notch; press Control-Option-V (the default,
configurable shortcut) or open the app again from Launchpad to show the mixer in a floating panel at the
top right of the screen.

HOW TO TEST
1. Play audio in any app (for example Music or a video in Safari). The app appears in the "Apps" list.
2. Move that app's slider. The first time, macOS asks for the system audio recording permission.
   Click Allow. Only that app's volume changes.
3. Under "Output", click the circle next to a second device to play through both devices at once.
4. Press the keyboard volume keys: the volume of every active device changes.

WHY THE AUDIO CAPTURE PERMISSION IS NEEDED (NSAudioCaptureUsageDescription)
To change one app's volume, Mixbar uses the public Core Audio process tap API
(AudioHardwareCreateProcessTap, macOS 14.2+): it taps that app's audio, applies a gain, and plays it back
immediately on the selected output device(s). Audio is processed in memory in real time only. Nothing is
recorded, stored or transmitted, and the app makes no network connections. With a single output device,
apps whose volume is left at 100% are not tapped at all.

The app is fully sandboxed, uses no private APIs, and installs no drivers, kernel extensions or helpers.
It does not use Accessibility or Input Monitoring: the volume keys keep working through macOS itself and
the app only observes the resulting volume change of the default output device. The global shortcut uses
the Carbon RegisterEventHotKey API. Launch at login is optional and only enabled when the user asks for it
(SMAppService).
```

### Cifrado (*Export Compliance*)

Ya respondido en la app (`ITSAppUsesNonExemptEncryption = NO`): no aparecerá la pregunta.

## 8. Novedades de la versión

No se rellenan en la versión 1.0. Para las siguientes, una o dos líneas con lo que cambia.

## 9. Subir la compilación

Antes de archivar:

- [ ] Cambiar el nombre de la app en el código si se elige otro distinto de «Mixer» (`CFBundleDisplayName` y `PRODUCT_NAME` en `project.yml`, y los textos que lo mencionan).
- [ ] `scripts/test.sh` pasa.

Después, en Xcode: *Product → Archive → Distribute App → App Store Connect → Upload*. O desde la terminal:

```bash
scripts/build.sh Release
xcodebuild -project Mixer.xcodeproj -scheme Mixer -configuration Release \
  -archivePath build/Mixer.xcarchive archive
# Luego, en Xcode: Window → Organizer → Distribute App
```

Cuando termine de procesarse (unos minutos), aparecerá en *Compilación* dentro de la versión 1.0. Selecciónala, guarda y pulsa **Añadir para revisión**.

## 10. Después de publicar

- Responder a las valoraciones desde App Store Connect.
- El texto promocional se puede cambiar cuando quieras sin enviar una versión nueva.
- Para TestFlight en Mac, la misma compilación sirve antes de enviarla a revisión.
