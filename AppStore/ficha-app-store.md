# Ficha de App Store · Mixbar

Todo lo que App Store Connect pide para publicar en la Mac App Store, formulario a
formulario y en el orden en que te lo va a pedir. Los textos están listos para
copiar y pegar, cada uno en su bloque; el límite de caracteres de Apple va anotado
y todos caben (`python3 AppStore/comprobar-limites.py` lo comprueba).

Los campos marcados **[bloquea]** impiden enviar a revisión mientras estén vacíos.
Los marcados **[decide]** esperan una decisión tuya.

La localización inglesa está en `ficha-app-store-en.md`.

---

## 1 · App Information

Barra lateral → *General* → *App Information*. Es lo que no cambia entre
versiones.

| Campo                        | Valor                                          |
| ---------------------------- | ---------------------------------------------- |
| Plataforma                   | macOS                                          |
| Name (30)                    | `Mixbar: volumen por app` — 23 **[decide]**    |
| Subtitle (30)                | `Cada app, a su volumen` — 22                  |
| Bundle ID                    | `com.rackslabs.mixer`                          |
| ID de App Store              | Lo asigna Apple al crear la app                |
| SKU                          | `MIXBAR-MAC-001`                               |
| Primary Language             | Español (España)                               |
| App Store Localizations      | English (U.S.) — ver `ficha-app-store-en.md`   |
| Primary Category             | Utilidades                                     |
| Secondary Category           | Música                                         |
| Content Rights               | No contiene contenido de terceros              |
| License Agreement            | La estándar de Apple (no toques nada)          |

**El Bundle ID hay que registrarlo antes** en *Certificates, Identifiers &
Profiles* → *Identifiers* → `+` → *App IDs*, con el equipo `25G3Q8388L`. Si no
existe, no aparece en el desplegable al crear la app. **No se puede cambiar
después.**

### Nombre · límite 30

```
Mixbar: volumen por app
```

**[decide]** «Mixer» a secas no vale: el nombre de la tienda es único en toda la
App Store y ese seguro que está cogido. Además ya existen *Volume Mixer*, *Fader*,
*VolumeHub*, *SoundDial*, *Fabar*, *MACA*, *App Volume* y *VoluMate*. **Mixbar**
(*mixer* + *menu bar*) no aparece en la tienda, dice qué es y dónde vive, y
funciona igual en español y en inglés. Alternativas: *Volumix*, *Faderbar*.

Lo que va detrás de los dos puntos es para la búsqueda: «volumen» y «app» son las
palabras por las que te van a encontrar.

**Ojo: en el Mac el nombre tiene que coincidir.** La app se llama hoy «Mixer» en
el Finder, en el Launchpad y en el aviso de permisos. Apple rechaza por la
directriz 2.3.8 cuando el nombre del dispositivo y el de la tienda no se parecen
lo suficiente. «Mixbar» en el Mac y «Mixbar: volumen por app» en la tienda está
bien; «Mixer» y «Mixbar», no. Hay que cambiarlo en el código **antes de subir la
compilación** (sección 9).

### Subtítulo · límite 30

```
Cada app, a su volumen
```

### Clasificación por edades

*Age Rating* → *Edit*. Un cuestionario largo con una sola respuesta útil:
**ninguna categoría aplica**. Violencia, contenido sexual, lenguaje, sustancias,
juego, simulaciones de apuestas, sustos: todo a *None* / *No*.

Las tres que la gente falla:

- **User-generated content** → **No**. La app no publica ni comparte nada.
- **Unrestricted web access** → **No**. No lleva navegador ni carga URLs.
- **Age Assurance / controles de edad** → nada.

Resultado: **4+**.

---

## 2 · Pricing and Availability

| Campo             | Valor                                              |
| ----------------- | -------------------------------------------------- |
| Price             | **[decide]** — recomendación abajo                 |
| Availability      | Todos los territorios                              |
| Pre-Order         | No                                                 |
| Distribución      | App Store pública                                  |
| Apple silicon/Intel | Ambos: la compilación es universal               |

**Precio.** La competencia va de gratis con compras dentro de la app (Fader, MACA,
Fabar) a 12,99 $ (SoundDial). Un pago único de **4,99 €** sin suscripción ni
compras es un argumento por sí mismo y no obliga a montar StoreKit. Si la quieres
gratis, todo lo demás de este documento vale igual.

Si es de pago, App Store Connect te pedirá antes el acuerdo de **apps de pago**
firmado y los datos fiscales y bancarios (*Business* → *Agreements, Tax, and
Banking*). Eso bloquea el precio, no la revisión: puedes enviarla gratis y
ponerle precio después.

---

## 3 · App Privacy **[bloquea]**

Barra lateral → *App Privacy*.

**«¿Recopilas datos de esta app?» → No.**

Se puede sostener sin letra pequeña: la app no tiene permiso de red en el sandbox
(no puede conectarse a internet aunque quisiera), no lleva analítica, ni
publicidad, ni informes de fallos. El audio se procesa en memoria y no se guarda.
Las preferencias (volúmenes, dispositivos, atajo) se quedan en el contenedor de la
app en el propio Mac.

Con esa respuesta la ficha muestra **«No se recopilan datos»**.

### Privacy Policy URL **[bloquea]**

```
https://eljommys.github.io/mac-audio-mixer/privacidad.html
```

La sirve GitHub Pages desde `docs/` del propio repositorio, que es público. Hay
que activarlo una vez: *Settings* → *Pages* → *Branch: `main`*, carpeta `/docs`.
La página está en español y en inglés.

---

## 4 · Información de la versión 1.0

Barra lateral → *macOS App* → *1.0 Prepare for Submission*. Esto sí cambia en
cada versión.

### Texto promocional · límite 170

```
El mezclador de volumen que le faltaba a tu Mac: baja la música sin tocar la videollamada y haz sonar varios altavoces a la vez.
```

Se puede cambiar sin pasar por revisión. Guárdatelo para novedades.

### Descripción · límite 4000

```
Baja la música sin tocar la videollamada. Cada app, a su volumen.

Mixbar añade a la barra de menús el mezclador de volumen que le faltaba a tu Mac. Cada app que suena aparece sola en la lista, sin configurar nada. Mueve su deslizador y cambia solo su volumen.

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
• Ábrelo desde cualquier sitio con el atajo de teclado que tú elijas.
• Si la cámara del MacBook tapa su icono, el atajo lo sigue abriendo.
• Puede abrirse sola al iniciar sesión.

LIGERO Y PRIVADO
• No instala drivers ni extensiones del sistema: usa la tecnología de audio integrada en macOS.
• Solo interviene en las apps cuyo volumen cambias. El resto suena exactamente igual.
• El sonido se procesa en tu Mac al momento: no se graba, no se guarda y no sale de él.
• Sin cuentas, sin anuncios, sin suscripción y sin recogida de datos.

La primera vez que cambies el volumen de una app, macOS te pedirá permiso para que Mixbar acceda al audio del sistema. Hace falta para poder ajustarlo.

Requiere macOS 14.2 o posterior.
```

Dos cosas sobre el formato. La tienda solo enseña **las primeras líneas** antes
del «más», así que el gancho está arriba del todo y a propósito. Y los títulos van
en mayúsculas porque la descripción **no admite negrita ni Markdown**: los
asteriscos saldrían tal cual.

### Palabras clave · límite 100

```
mezclador,audio,sonido,altavoces,auriculares,salida,silenciar,barra de menús,mixer,control
```

Separadas por comas y sin espacios. **No aparecen «volumen», «app» ni «Mixbar» a
propósito**: ya están en el nombre y el subtítulo, Apple indexa desde ahí, y
repetirlas sería tirar caracteres. «mixer» va en inglés porque mucha gente lo
busca así aunque tenga el Mac en español. Ninguna marca de terceros (*AirPods*,
*Spotify*, *Zoom*): es motivo de rechazo de metadatos.

### URLs

| Campo                         | Valor                                              |
| ----------------------------- | -------------------------------------------------- |
| Support URL **[bloquea]**     | `https://eljommys.github.io/mac-audio-mixer/`      |
| Marketing URL                 | Opcional, puedes dejarlo vacío                      |

La de soporte tiene que responder cuando el revisor la abra: un enlace roto es
motivo de rechazo por la directriz 1.5. La página está en `docs/index.html` y lleva
preguntas frecuentes en los dos idiomas y contacto (las incidencias de GitHub).

### Copyright

```
2026 Racks Labs
```

Año y titular, sin el símbolo © (lo pone Apple). Si facturas a tu nombre y no con
marca, pon tu nombre legal.

### Otros campos de la versión

| Campo                        | Valor                                           |
| ---------------------------- | ----------------------------------------------- |
| Version                      | `1.0.0` (`MARKETING_VERSION` en `project.yml`)   |
| Build **[bloquea]**          | La que subas desde Xcode (sección 9)             |
| Sign-In Required             | **No** — no hay cuenta                           |
| Content Rights               | No contiene contenido de terceros                |

### Opciones de publicación

**Manually release this version.** Con lanzamiento automático la app sale sola en
cuanto la aprueban, que suele ser de madrugada y sin avisar. Manual te deja elegir
el día y tener la web y las redes listas.

---

## 5 · App Review Information **[bloquea]**

Al final de la misma pantalla.

| Campo               | Valor                                    |
| ------------------- | ---------------------------------------- |
| First / Last Name   | Tu nombre                                |
| Phone Number        | Tu móvil con +34                         |
| Email               | El mismo correo de tus otras fichas      |
| Sign-in required    | No                                       |
| Attachment          | El vídeo de pantalla (guion abajo)       |

### Notas · límite 4000

Van en inglés porque el equipo de revisión trabaja en inglés, aunque la ficha
principal sea en español. Están escritas para responder **de antemano** a los
siete puntos de la directriz 2.1 que Apple pidió en la primera subida del
teleprompter: así no hay carta de *Information Needed* y te ahorras una vuelta.

```
1. SCREEN RECORDING
Attached, recorded on a Mac running macOS 26. It starts in the Finder, launches the app, and shows: the menu bar icon and mixer window, playing audio in Music and Safari so both appear in the list on their own, the system audio permission prompt (shown the first time an app's volume is changed) and the Allow click, changing one app's volume and muting another, selecting two output devices at once, the keyboard volume keys moving both devices, and changing the keyboard shortcut.
There is no registration, login, account deletion, paid content, purchase, subscription or user-generated content, so no such flow exists.

2. DEVICES AND OS TESTED
MacBook Pro with Apple silicon - macOS 26.6. The build is universal (Apple silicon and Intel) and requires macOS 14.2 or later.

3. PURPOSE AND TARGET AUDIENCE
Mixbar is a per-app volume mixer for the macOS menu bar. macOS has no built-in way to set a different volume for each app; Mixbar adds it.
Problem solved: lowering one app (music, a browser tab) without lowering a video call, and playing sound through several output devices at once with one volume control for all of them.
Audience: anyone who listens to several things at once on a Mac: remote workers, students, streamers, musicians.

4. SETUP AND ACCESS
No credentials, demo account or sample files are needed. There is no Dock icon and no main window (LSUIElement).
1) Launch the app. A slider icon appears in the menu bar; click it to open the mixer.
2) Play audio in any app, for example Music or a video in Safari. The app appears under "Apps" automatically.
3) Move that app's slider. The first time, macOS asks for system audio recording permission: click Allow. Only that app's volume changes.
4) Under "Output", click a device name to switch to it, or click the circle next to a second device to play through both at once.
5) Press the keyboard volume keys: every active device follows.
6) At the bottom, "Shortcut to open the mixer" lets you record a different global shortcut.
On MacBooks with a camera notch and a full menu bar, macOS may hide the icon behind the notch. Press Control-Option-V (the default shortcut) or open the app again from Launchpad to show the mixer in a floating panel at the top right.

5. EXTERNAL SERVICES
None. The app has no backend and no network entitlement: it cannot connect to the internet. It contains no analytics, advertising, crash reporting, authentication, payment or AI service.
Everything runs on-device with Apple frameworks: Core Audio process taps (AudioHardwareCreateProcessTap) to apply each app's volume, Carbon RegisterEventHotKey for the global shortcut, and SMAppService for the optional launch at login.
Audio is processed in memory in real time and played back immediately. It is never recorded, stored or transmitted. With a single output device, apps left at 100% are not tapped at all. Preferences are stored locally in the app's sandbox container.
The app is fully sandboxed, uses no private APIs, and installs no drivers, kernel extensions or helpers. It does not use Accessibility or Input Monitoring.

6. REGIONAL DIFFERENCES
None. Same features in every region, with no geographic restrictions. The interface language follows the system setting (Spanish or English); it is purely a translation.

7. REGULATED INDUSTRY / THIRD-PARTY MATERIAL
Not applicable. The app is not in a regulated industry and includes no third-party content. It only changes the volume of audio that other apps on the user's own Mac are already playing.
```

### Guion de rodaje del vídeo

Lo único que tienes que hacer con las manos. Apple pide que empiece con el
lanzamiento de la app y que se vean los diálogos de permisos.

**Antes de grabar: haz que el permiso vuelva a salir.** Si ya lo concediste, macOS
no lo vuelve a pedir y es justo lo que el revisor quiere ver. En la Terminal:

```bash
tccutil reset AudioCapture com.rackslabs.mixer
```

Graba con **⌘⇧5 → Grabar toda la pantalla**, sin micrófono. Orden de las tomas,
entre 90 segundos y 3 minutos:

1. El Finder, y abres la app desde *Aplicaciones*. Tiene que verse el lanzamiento.
2. Clic en el icono de la barra de menús: se abre el mezclador.
3. Pones a sonar Música y un vídeo en Safari: aparecen solas en la lista.
4. Mueves el deslizador de Música → sale el permiso de **audio del sistema** →
   Permitir. Baja solo la música.
5. Silencias Safari con su botón.
6. En *Salida*, marcas un segundo dispositivo (unos auriculares o un monitor):
   suena por los dos.
7. Pulsas las teclas de volumen del teclado: los dos dispositivos se mueven.
8. Abajo, cambias el atajo para abrir el mezclador.

### Cómo entregarlo

Adjúntalo en *Attachment*. Si pesa demasiado, baja la duración antes que la
calidad, y como último recurso súbelo a `docs/` y pon la URL de GitHub Pages en
las notas.

---

## 6 · Cumplimiento de exportación

Ya está resuelto en el binario: `project.yml` mete
`ITSAppUsesNonExemptEncryption: false` en el `Info.plist`, así que App Store
Connect no vuelve a preguntar en cada subida. Es cierto además: la app no cifra
nada porque no manda nada a ninguna parte.

---

## 7 · Capturas **[bloquea]**

La Mac App Store pide **16:10**, en uno de estos tamaños: 1280 × 800,
1440 × 900, 2560 × 1600 o 2880 × 1800. Mínimo una, hasta diez. Las nuestras son
de **2560 × 1600**, en blanco y negro, y no llevan el nombre de la app: valen
aunque cambie.

| # | Archivo                                    | Rótulo                              |
| - | ------------------------------------------ | ----------------------------------- |
| 1 | `capturas/es-1-volumen-por-app.png`        | Cada app, a su volumen.             |
| 2 | `capturas/es-2-varios-dispositivos.png`    | Suena en varios sitios a la vez.    |
| 3 | `capturas/es-3-teclas-de-volumen.png`      | Tus teclas de volumen, para todo.   |
| 4 | `capturas/es-4-silencio.png`               | Silencia solo lo que molesta.       |
| 5 | `capturas/es-5-privado.png`                | Ligero y privado.                   |

La primera es la que más se ve: va la propuesta de valor entera. Las capturas usan
datos de ejemplo con apps de Apple (Música, Safari, FaceTime, Podcasts, TV), no tus
dispositivos. Se regeneran con:

```bash
scripts/build.sh
open -n -W build/Build/Products/Debug/Mixer.app --args --selftest screenshots -AppleLanguages "(es)"
# Salen en ~/Library/Containers/com.rackslabs.mixer/Data/tmp/screenshots
```

*App Preview* (vídeo de la ficha): opcional. No hace falta para un 1.0.

---

## 8 · TestFlight

Pestaña *TestFlight*. Sirve para probarla en otros Mac antes de publicar.

La **revisión beta de TestFlight es otra cola, distinta de la de la App Store**:
que te devuelvan la ficha no bloquea esto, y al revés tampoco.

### Test Information (una vez por app)

| Campo                     | Valor                                                       |
| ------------------------- | ----------------------------------------------------------- |
| Feedback Email            | El mismo correo de tus otras fichas                         |
| Privacy Policy URL        | `https://eljommys.github.io/mac-audio-mixer/privacidad.html` |
| Marketing URL             | Opcional, déjalo vacío                                       |

### Beta App Description · límite 4000

```
Mixbar es un mezclador de volumen por app para la barra de menús del Mac. Cada app que suena aparece sola, con su propio deslizador, y puedes sacar el sonido por varios dispositivos a la vez.

Lo que quiero probar antes de publicarla es que aguanta el mundo real: distintos Mac, auriculares Bluetooth, monitores por HDMI, y apps que reproducen audio de formas muy distintas (navegadores, Música, videollamadas).

No hace falta cuenta ni registro. La app no se conecta a internet y el sonido no sale de tu Mac.
```

### What to Test · límite 4000

```
Pon a sonar varias apps a la vez y cambia el volumen de cada una: comprueba que solo cambia la que tocas y que no se oye ningún salto ni chasquido.

Marca dos dispositivos de salida a la vez (por ejemplo, altavoces y auriculares) y dime si suenan sincronizados o con retardo, y cuáles eran.

Prueba las teclas de volumen del teclado con dos dispositivos activos.

Si tu MacBook tiene notch y la barra de menús llena, comprueba que el atajo abre el mezclador aunque no se vea el icono.

Y el idioma: la app sigue el del Mac. Si ves algo en el idioma que no toca, dime en qué pantalla.
```

En **Review Notes** de la beta, las mismas notas de la sección 5.

Cada build de TestFlight **caduca a los 90 días**.

---

## 9 · Subir la compilación

Antes de archivar:

1. **El nombre en el Mac** (ver sección 1). En `project.yml`, `PRODUCT_NAME` y
   `CFBundleDisplayName`, y los textos de la interfaz que dicen «Mixer» (`grep -rn
   Mixer App/UI`). Las capturas no hay que rehacerlas.
2. `scripts/test.sh` pasa.

Después, en Xcode: *Product* → *Archive* → *Distribute App* → *App Store Connect*
→ *Upload*. O desde la terminal:

```bash
scripts/build.sh Release
xcodebuild -project Mixer.xcodeproj -scheme Mixer -configuration Release \
  -archivePath build/Mixer.xcarchive archive
open build/Mixer.xcarchive   # se abre en el Organizer → Distribute App
```

Tarda unos minutos en procesarse. Cuando aparezca, selecciónala en *Build* dentro
de la versión 1.0, guarda y pulsa **Add for Review**.

---

## Lo que falta para poder enviar

1. **El nombre** — decidir y ponerlo también en el código (sección 9).
2. **GitHub Pages** — activarlo para que funcionen las URL de soporte y privacidad.
3. **Registrar el Bundle ID** y crear la app en App Store Connect.
4. **El precio** — o enviarla gratis y decidir después.
5. **El vídeo de pantalla** para el revisor.

Todo lo demás de este documento es copiar y pegar.

La ficha en inglés (`ficha-app-store-en.md`) no bloquea nada, pero conviene
ponerla **antes** de publicar: trae una decisión (cuál es el idioma principal) que
después cuesta mucho más deshacer.
