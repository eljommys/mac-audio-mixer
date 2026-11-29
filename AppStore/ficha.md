# Ficha de la Mac App Store

Borrador de los textos para App Store Connect. El nombre «Mixer» es provisional: hay que comprobar que está libre en la tienda antes de crear la ficha.

## Datos generales

| Campo | Valor |
| --- | --- |
| Identificador | `com.rackslabs.mixer` (no se puede cambiar una vez creada la ficha) |
| Categoría principal | Utilidades |
| Categoría secundaria | Música |
| Clasificación por edades | 4+ |
| Copyright | © 2026 Jommys |
| Cifrado | No usa cifrado propio (`ITSAppUsesNonExemptEncryption = false`) |

## Español

**Nombre:** Mixer: volumen por app

**Subtítulo** (máx. 30): Cada app, a su volumen

**Texto promocional** (máx. 170):
El mezclador de volumen que le faltaba a tu Mac: baja la música sin tocar la videollamada y saca el sonido por varios dispositivos a la vez.

**Descripción:**
Mixer añade a la barra de menús un mezclador de volumen por aplicación.

Cada app que suena aparece sola en la lista, sin configurar nada. Mueve su deslizador y cambia solo su volumen: baja la música mientras hablas, silencia las notificaciones de una app o deja el navegador a la mitad.

• Volumen y silencio independientes para cada aplicación.
• Las apps aparecen solas en cuanto emiten sonido.
• Cambia de dispositivo de salida con un clic.
• Saca el audio por varios dispositivos a la vez, sincronizados.
• Volumen general para cada dispositivo y un control maestro para todos.
• Las teclas de volumen del teclado mueven todos los dispositivos activos.
• Medidores de nivel en tiempo real.
• Recuerda el volumen de cada app.
• Ábrelo desde la barra de menús o con ⌃⌥V desde cualquier sitio, aunque la cámara del MacBook tape su icono.

Sin instalaciones raras: Mixer no instala drivers ni extensiones del sistema. Usa la tecnología de audio integrada en macOS y solo interviene en las apps cuyo volumen cambias; el resto suena como siempre.

Privado por diseño: el sonido se procesa en tu Mac, no se graba y no sale de él. Mixer no recoge ningún dato.

**Palabras clave** (máx. 100):
volumen,mezclador,audio,sonido,app,altavoces,auriculares,salida,silenciar,barra de menús

## English

**Name:** Mixer: Per-App Volume

**Subtitle** (max 30): Every app at its own volume

**Promotional text** (max 170):
The volume mixer your Mac was missing: turn the music down without touching your call, and play sound through several devices at once.

**Description:**
Mixer adds a per-app volume mixer to your menu bar.

Every app that plays sound shows up in the list on its own, with nothing to set up. Move its slider and only that app changes: turn the music down while you talk, mute one app's notifications, or keep your browser at half volume.

• Independent volume and mute for every app.
• Apps appear automatically as soon as they play sound.
• Switch output device with one click.
• Play through several devices at once, in sync.
• A master volume for each device and one control for all of them.
• Your keyboard's volume keys move every active device.
• Real-time level meters.
• Remembers each app's volume.
• Open it from the menu bar or with ⌃⌥V from anywhere, even when the MacBook camera notch hides its icon.

Nothing extra to install: Mixer does not install drivers or system extensions. It uses the audio technology built into macOS and only steps in for the apps whose volume you change; everything else plays as usual.

Private by design: sound is processed on your Mac, is never recorded and never leaves it. Mixer collects no data.

**Keywords** (max 100):
volume,mixer,audio,sound,app,speakers,headphones,output,mute,menu bar,per-app

## Privacidad (cuestionario de App Store Connect)

- ¿Recoge datos? **No.** Etiqueta resultante: «No se recopilan datos».
- La app no tiene red, cuentas ni analítica.
- Hace falta una URL de política de privacidad aunque no se recojan datos.

## Notas para la revisión (en inglés, campo «App Review Information»)

```
Mixer is a menu bar utility (LSUIElement) that provides per-app volume control. After launch, look for the
slider icon in the menu bar; there is no Dock icon or main window. On MacBooks with a camera notch and a full
menu bar, macOS may hide the icon behind the notch: press Control-Option-V (or open the app again from
Launchpad) to show the mixer in a floating panel at the top right of the screen.

HOW TO TEST
1. Play audio in any app (for example Music or a video in Safari). The app appears in the "Apps" list.
2. Move that app's slider. macOS shows the system audio recording permission prompt the first time.
   Click Allow. Only that app's volume changes.
3. In "Output", click the circle next to a second device to play through both devices at once.
4. Press the keyboard volume keys: the volume of every active device changes.

WHY THE AUDIO CAPTURE PERMISSION IS NEEDED (NSAudioCaptureUsageDescription)
The app uses the public Core Audio process tap API (AudioHardwareCreateProcessTap, macOS 14.2+). To change
one app's volume, the app taps that app's audio, applies a gain, and plays it back immediately on the
selected output device(s). Audio is processed in memory in real time only. Nothing is recorded, stored,
or transmitted, and the app has no network access.

The app is fully sandboxed, uses no private APIs, and installs no drivers, kernel extensions or helpers.
It does not use Accessibility or Input Monitoring: the volume keys keep working through macOS itself,
and the app only observes the resulting volume change of the default output device. The global shortcut
uses the Carbon RegisterEventHotKey API.
```

## Pendiente antes de enviar

- [ ] Cuenta del Apple Developer Program activa y certificado «Apple Distribution».
- [ ] Decidir el nombre definitivo y comprobar que está libre.
- [ ] Crear la ficha en App Store Connect con el identificador de arriba.
- [ ] Precio: gratis o de pago.
- [ ] URL de soporte y URL de política de privacidad.
- [ ] Capturas de pantalla (1280×800 o 2880×1800), en español e inglés.
- [ ] Archivar y subir: en Xcode, *Product → Archive → Distribute App → App Store Connect*.
