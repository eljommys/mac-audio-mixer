# App Store listing · English (U.S.)

La localización inglesa de la ficha. El documento en español,
`ficha-app-store.md`, sigue siendo el que manda: aquí solo está lo que cambia al
traducir, más las decisiones que la traducción obliga a tomar.

Se añade en App Store Connect → *General* → *App Information* → *App Store
Localizations* → **English (U.S.)**. Solo se puede tocar mientras la app está en
estado editable, nunca durante una revisión.

---

## Lo que hay que rellenar y lo que no

Al añadir un idioma, **las capturas y el resto de propiedades se heredan del
idioma principal; la descripción y las palabras clave, no.**

Aquí sí conviene subir capturas propias: las nuestras llevan el rótulo y la
interfaz en el idioma de cada ficha, y ya están hechas
(`capturas/en-1-…png` a `capturas/en-5-…png`). Si no las subes, un usuario inglés
verá las españolas.

Lo que hay que escribir: nombre, subtítulo, texto promocional, descripción y
palabras clave.

---

## Identity

| Field         | Value                                |
| ------------- | ------------------------------------ |
| Name (30)     | `Audio Mixer by Racks` — 20          |
| Subtitle (30) | `Every app at its own volume` — 27   |

### Name · límite 30

```
Audio Mixer by Racks
```

Misma lógica que el nombre español: lo que es delante, para la búsqueda, y la
marca detrás, que es lo que lo hace único. En un Mac en inglés la app aparece como
**«Audio Mixer»**, así que el nombre de la tienda y el del Mac coinciden, que es lo
que pide la directriz 2.3.8.

### Subtitle · límite 30

```
Every app at its own volume
```

27 de 30: si lo tocas, cuenta los caracteres antes.

---

### Promotional text · límite 170

```
The volume mixer your Mac was missing: turn the music down without touching your call, and play through several speakers at once.
```

Se puede cambiar sin pasar por revisión, igual que el español.

---

### Description · límite 4000

```
Turn the music down without touching your call. Every app at its own volume.

Audio Mixer adds what your Mac was missing to the menu bar: a volume control for every app. Every app that plays sound shows up in the list on its own, with nothing to set up. Move its slider and only that app changes.

PER-APP VOLUME
• A slider and a mute button for every app.
• Apps appear automatically as soon as they play sound.
• Real-time level meters.
• Remembers each app's volume.

YOUR OUTPUT DEVICES
• Switch from speakers to headphones with one click.
• Play through several devices at once, in sync, compensating for Bluetooth delay.
• A volume for each device and one master control for all of them.
• Your keyboard's volume keys move every active device.

ALWAYS AT HAND
• Lives in the menu bar, with no Dock icon.
• Open it from anywhere with a keyboard shortcut you choose.
• If the MacBook camera notch hides its icon, the shortcut still opens it.
• Can stay always running: it opens at login and comes back on its own if something closes it.

LIGHT, FREE AND PRIVATE
• No drivers or system extensions: it uses the audio technology built into macOS.
• It only steps in for the apps whose volume you change. Everything else plays exactly as before.
• Sound is processed on your Mac in real time: never recorded, never stored, never sent anywhere.
• Free, with no accounts, no ads and no data collection.

The first time you change an app's volume, macOS asks for permission to access system audio. This is needed to adjust it.

Requires macOS 14.2 or later.
```

Mismas dos reglas que en español. Las primeras líneas son lo único que se ve
antes del «more», por eso el gancho está arriba. Y los titulares van en
mayúsculas porque el campo no admite Markdown.

No es una traducción literal: «solo interviene en las apps…» sería *only
intervenes*, que en inglés suena a algo invasivo. *Steps in* dice lo mismo sin
alarmar a nadie, y en una app que pide permiso de audio eso importa.

---

### Keywords · límite 100

```
sound,speakers,headphones,output,mute,menu bar,sound control,loudness,fader,devices,per-app
```

Separadas por comas y sin espacios. Como en español, **no se repiten las palabras
del nombre ni del subtítulo** —`audio`, `mixer`, `volume`, `app`—: Apple ya
indexa desde ahí. `per-app` sí entra: es como se busca («per-app volume mac») y
no está escrito así en ningún otro campo.

`fader` y `loudness` son propias del inglés: *fader* es como se llama el
deslizador de una mesa de mezclas y lo usa quien viene del audio profesional, y
*loudness* pesca a quien busca «loudness control». Ninguna marca de terceros.

---

## URLs

| Field              | Value                                                        |
| ------------------ | ------------------------------------------------------------ |
| Support URL        | La misma que en español                                      |
| Marketing URL      | Opcional                                                     |
| Privacy Policy URL | La misma que en español                                      |

Las dos páginas de `docs/` tienen la versión inglesa debajo de la española, en la
misma dirección, así que no hay nada que decidir.

---

## TestFlight

Los textos de TestFlight que ven los testers también son localizables.

### Beta App Description · límite 4000

```
Audio Mixer is a per-app volume control for the Mac menu bar. Every app that plays sound shows up on its own with its own slider, and you can play through several output devices at once.

What I want to check before shipping it is that it holds up in the real world: different Macs, Bluetooth headphones, HDMI displays, and apps that play audio in very different ways (browsers, Music, video calls).

No account, no sign-up. The app never connects to the internet and sound never leaves your Mac.
```

### What to Test · límite 4000

```
Play several apps at once and change each one's volume: check that only the one you touch changes, with no jumps or clicks.

Tick two output devices at once (for example speakers and headphones) and tell me whether they play in sync or with a delay, and which devices they were.

Try your keyboard's volume keys with two devices active.

If your MacBook has a notch and a full menu bar, check that the shortcut opens the mixer even when the icon is hidden.

And language: the app follows your Mac's. If you see something in the wrong language, tell me which screen.
```

---

## App Review Information

No se traduce: es interna, la lee el revisor de Apple y no aparece en la tienda.
Las notas de la sección 5 de `ficha-app-store.md` ya están en inglés y valen tal
cual.

---

## La decisión que esto deja sobre la mesa

### Qué ven los países que no son ni España ni angloparlantes

Con el español como idioma principal, alguien en Alemania, Brasil o Japón ve la
ficha **en español**, no en inglés: cuando no hay localización que encaje, Apple
cae al idioma principal, no al inglés.

Para esta app la recomendación es **al revés que en el teleprompter**: **English
(U.S.) como idioma principal y el español como localización**. Un mezclador de
volumen para Mac no depende del idioma, la competencia es global, y la mayor parte
de quien lo busca lo busca en inglés. Con el inglés de principal, España y
Latinoamérica siguen viendo la ficha española.

Se decide **al crear la app** (campo *Primary Language*) y se puede cambiar
mientras esté en estado editable. Hazlo antes de publicar: cambiar el idioma
principal de una app viva da errores de «missing screenshots» que traen de cabeza
a mucha gente en los foros de Apple.

Si eliges el inglés de principal, los textos no cambian: solo se intercambia qué
ficha rellenas primero.

### La app, a diferencia del teleprompter, ya está traducida

La interfaz y el aviso de permiso de audio están en español y en inglés, y siguen
el idioma del Mac. Un usuario inglés que la instale desde esta ficha se la
encuentra entera en inglés.
