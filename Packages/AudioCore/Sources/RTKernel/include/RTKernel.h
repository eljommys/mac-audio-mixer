#ifndef RTKERNEL_H
#define RTKERNEL_H

#include <CoreAudio/CoreAudioTypes.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Máximo de búferes de salida (flujos del dispositivo agregado) que se atienden.
#define MX_MAX_OUTPUTS 32
/// Máximo de dispositivos de salida simultáneos.
#define MX_MAX_DEVICES 8
/// Retardo máximo por dispositivo, para sincronizar dispositivos lentos (Bluetooth, AirPlay).
#define MX_MAX_DELAY_MS 2000.0f

/// Estado de una cadena de audio. Opaco: solo se toca con las funciones de abajo.
typedef struct MXRenderState MXRenderState;

/// Describe a qué dispositivo y canales va cada búfer de salida.
typedef struct {
    int32_t device;        ///< Índice del dispositivo (para su ganancia). -1: búfer en silencio.
    int32_t leftChannel;   ///< Canal del búfer que recibe la izquierda. -1: ninguno.
    int32_t rightChannel;  ///< Canal del búfer que recibe la derecha. -1: ninguno.
    int32_t monoChannel;   ///< Canal del búfer que recibe la mezcla mono (I+D)/2. -1: ninguno.
} MXOutputMap;

MXRenderState *mx_create(void);
void mx_destroy(MXRenderState *state);

/// Se llama antes de arrancar la E/S; no es seguro llamarla con el audio en marcha.
/// `tapBufferCount` son los búferes de entrada, contados desde el final, que pertenecen al tap.
void mx_configure(MXRenderState *state,
                  double sampleRate,
                  int32_t tapBufferCount,
                  const MXOutputMap *maps,
                  int32_t mapCount);

/// Ganancias objetivo. Se pueden llamar desde cualquier hilo con el audio en marcha.
void mx_set_app_gain(MXRenderState *state, float gain);
void mx_set_device_gain(MXRenderState *state, int32_t device, float gain);

/// Retardo que se añade a lo que sale por un dispositivo, en milisegundos (0…MX_MAX_DELAY_MS).
/// Se puede llamar desde cualquier hilo con el audio en marcha.
void mx_set_device_delay_ms(MXRenderState *state, int32_t device, float milliseconds);

/// Pico tras la ganancia de la app desde la última lectura (y lo pone a cero).
float mx_take_peak(MXRenderState *state);
/// Pico máximo de la entrada sin procesar visto hasta ahora. Sirve para saber si el tap entrega audio real.
float mx_input_peak(MXRenderState *state);
/// Fotogramas procesados desde que se configuró.
uint64_t mx_frames_rendered(MXRenderState *state);

/// Se ejecuta en el hilo de audio: no reserva memoria, no bloquea y no llama al sistema.
void mx_render(MXRenderState *state, const AudioBufferList *input, AudioBufferList *output);

#ifdef __cplusplus
}
#endif

#endif
