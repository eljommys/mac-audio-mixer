#include "RTKernel.h"

#include <math.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>

/// Tiempo de la rampa de ganancia: evita chasquidos al mover un deslizador.
#define MX_RAMP_SECONDS 0.030
/// Por debajo de esta diferencia la rampa salta al valor final.
#define MX_SNAP 1.0e-5f
/// Fotogramas máximos por ciclo de E/S que admite la memoria de retardo.
#define MX_MAX_CYCLE_FRAMES 16384u

struct MXRenderState {
    // Escritos desde otros hilos, leídos en el hilo de audio.
    _Atomic uint32_t appGainTarget;
    _Atomic uint32_t deviceGainTarget[MX_MAX_DEVICES];
    _Atomic uint32_t deviceDelayMs[MX_MAX_DEVICES];

    // Escritos en el hilo de audio, leídos desde otros hilos.
    _Atomic uint32_t peak;
    _Atomic uint32_t inputPeak;
    _Atomic uint64_t framesRendered;

    // Solo del hilo de audio.
    float appGain;
    float deviceGain[MX_MAX_DEVICES];

    // Memoria circular con la señal de entrada, para retrasar cada dispositivo por separado.
    // Se reserva en mx_configure (nunca en el hilo de audio).
    float *ringLeft;
    float *ringRight;
    uint32_t ringMask;
    uint32_t ringWrite;
    uint32_t maxDelayFrames;

    // Fijados en mx_configure.
    double sampleRate;
    float rampCoefficient;
    int32_t tapBufferCount;
    int32_t mapCount;
    MXOutputMap maps[MX_MAX_OUTPUTS];
};

static inline uint32_t bits_from_float(float value) {
    uint32_t bits;
    memcpy(&bits, &value, sizeof bits);
    return bits;
}

static inline float float_from_bits(uint32_t bits) {
    float value;
    memcpy(&value, &bits, sizeof value);
    return value;
}

static inline float clamp_gain(float gain) {
    if (!(gain >= 0.0f)) return 0.0f;   // también atrapa NaN
    if (gain > 8.0f) return 8.0f;
    return gain;
}

static inline float ramp_step(float current, float target, float coefficient) {
    float difference = target - current;
    if (difference < MX_SNAP && difference > -MX_SNAP) return target;
    return current + difference * coefficient;
}

MXRenderState *mx_create(void) {
    MXRenderState *state = calloc(1, sizeof(MXRenderState));
    if (state == NULL) return NULL;
    atomic_store(&state->appGainTarget, bits_from_float(1.0f));
    state->appGain = 1.0f;
    for (int i = 0; i < MX_MAX_DEVICES; i++) {
        atomic_store(&state->deviceGainTarget[i], bits_from_float(1.0f));
        state->deviceGain[i] = 1.0f;
    }
    state->rampCoefficient = 1.0f;
    state->tapBufferCount = 1;
    return state;
}

void mx_destroy(MXRenderState *state) {
    if (state == NULL) return;
    free(state->ringLeft);
    free(state->ringRight);
    free(state);
}

static uint32_t next_power_of_two(uint32_t value) {
    uint32_t power = 1;
    while (power < value && power < (1u << 30)) power <<= 1;
    return power;
}

void mx_configure(MXRenderState *state,
                  double sampleRate,
                  int32_t tapBufferCount,
                  const MXOutputMap *maps,
                  int32_t mapCount) {
    if (state == NULL) return;
    if (sampleRate < 8000.0) sampleRate = 48000.0;
    state->sampleRate = sampleRate;
    state->rampCoefficient = (float)(1.0 - exp(-1.0 / (sampleRate * MX_RAMP_SECONDS)));

    // Memoria de retardo: el retardo máximo más un ciclo de E/S, redondeado a potencia de dos.
    free(state->ringLeft);
    free(state->ringRight);
    state->maxDelayFrames = (uint32_t)(sampleRate * MX_MAX_DELAY_MS / 1000.0);
    uint32_t capacity = next_power_of_two(state->maxDelayFrames + MX_MAX_CYCLE_FRAMES);
    state->ringLeft = calloc(capacity, sizeof(float));
    state->ringRight = calloc(capacity, sizeof(float));
    if (state->ringLeft == NULL || state->ringRight == NULL) {
        free(state->ringLeft);
        free(state->ringRight);
        state->ringLeft = NULL;
        state->ringRight = NULL;
        state->ringMask = 0;
        state->maxDelayFrames = 0;
    } else {
        state->ringMask = capacity - 1;
    }
    state->ringWrite = 0;
    state->tapBufferCount = tapBufferCount < 1 ? 1 : tapBufferCount;

    if (mapCount > MX_MAX_OUTPUTS) mapCount = MX_MAX_OUTPUTS;
    if (mapCount < 0 || maps == NULL) mapCount = 0;
    state->mapCount = mapCount;
    for (int32_t i = 0; i < mapCount; i++) {
        MXOutputMap map = maps[i];
        if (map.device >= MX_MAX_DEVICES) map.device = -1;
        state->maps[i] = map;
    }

    // Arranca ya en el valor pedido: sin fundido de entrada.
    state->appGain = float_from_bits(atomic_load(&state->appGainTarget));
    for (int i = 0; i < MX_MAX_DEVICES; i++) {
        state->deviceGain[i] = float_from_bits(atomic_load(&state->deviceGainTarget[i]));
    }
    atomic_store(&state->peak, 0);
    atomic_store(&state->inputPeak, 0);
    atomic_store(&state->framesRendered, 0);
}

void mx_set_app_gain(MXRenderState *state, float gain) {
    if (state == NULL) return;
    atomic_store_explicit(&state->appGainTarget, bits_from_float(clamp_gain(gain)), memory_order_relaxed);
}

void mx_set_device_gain(MXRenderState *state, int32_t device, float gain) {
    if (state == NULL || device < 0 || device >= MX_MAX_DEVICES) return;
    atomic_store_explicit(&state->deviceGainTarget[device], bits_from_float(clamp_gain(gain)), memory_order_relaxed);
}

void mx_set_device_delay_ms(MXRenderState *state, int32_t device, float milliseconds) {
    if (state == NULL || device < 0 || device >= MX_MAX_DEVICES) return;
    if (!(milliseconds >= 0.0f)) milliseconds = 0.0f;   // también atrapa NaN
    if (milliseconds > MX_MAX_DELAY_MS) milliseconds = MX_MAX_DELAY_MS;
    atomic_store_explicit(&state->deviceDelayMs[device], bits_from_float(milliseconds), memory_order_relaxed);
}

float mx_take_peak(MXRenderState *state) {
    if (state == NULL) return 0.0f;
    return float_from_bits(atomic_exchange_explicit(&state->peak, 0, memory_order_relaxed));
}

float mx_input_peak(MXRenderState *state) {
    if (state == NULL) return 0.0f;
    return float_from_bits(atomic_load_explicit(&state->inputPeak, memory_order_relaxed));
}

uint64_t mx_frames_rendered(MXRenderState *state) {
    if (state == NULL) return 0;
    return atomic_load_explicit(&state->framesRendered, memory_order_relaxed);
}

static void silence_output(AudioBufferList *output) {
    if (output == NULL) return;
    for (UInt32 i = 0; i < output->mNumberBuffers; i++) {
        AudioBuffer *buffer = &output->mBuffers[i];
        if (buffer->mData != NULL) memset(buffer->mData, 0, buffer->mDataByteSize);
    }
}

void mx_render(MXRenderState *state, const AudioBufferList *input, AudioBufferList *output) {
    if (output == NULL) return;
    silence_output(output);
    if (state == NULL || input == NULL || input->mNumberBuffers == 0) return;

    // --- Localizar la señal del tap: son los últimos búferes de entrada. ---
    const UInt32 inputCount = input->mNumberBuffers;
    UInt32 tapCount = (UInt32)state->tapBufferCount;
    if (tapCount > inputCount) tapCount = inputCount;
    const AudioBuffer *first = &input->mBuffers[inputCount - tapCount];
    if (first->mData == NULL || first->mNumberChannels == 0) return;

    const float *left = (const float *)first->mData;
    const float *right = left;
    UInt32 leftStride = first->mNumberChannels;
    UInt32 rightStride = leftStride;
    UInt32 frames = first->mDataByteSize / (sizeof(float) * first->mNumberChannels);

    if (tapCount >= 2 && first->mNumberChannels == 1) {
        // Estéreo no entrelazado: un búfer por canal.
        const AudioBuffer *second = first + 1;
        if (second->mData != NULL && second->mNumberChannels >= 1) {
            right = (const float *)second->mData;
            rightStride = second->mNumberChannels;
            UInt32 secondFrames = second->mDataByteSize / (sizeof(float) * second->mNumberChannels);
            if (secondFrames < frames) frames = secondFrames;
        }
    } else if (first->mNumberChannels >= 2) {
        right = left + 1;   // Estéreo entrelazado.
    }
    if (frames == 0) return;
    if (frames > MX_MAX_CYCLE_FRAMES) frames = MX_MAX_CYCLE_FRAMES;

    // --- Guardar la entrada en la memoria de retardo. ---
    const int hasRing = state->ringLeft != NULL && state->ringRight != NULL;
    const uint32_t ringStart = state->ringWrite;
    if (hasRing) {
        const uint32_t mask = state->ringMask;
        for (UInt32 f = 0; f < frames; f++) {
            const uint32_t index = (ringStart + f) & mask;
            state->ringLeft[index] = left[(size_t)f * leftStride];
            state->ringRight[index] = right[(size_t)f * rightStride];
        }
    }

    const float coefficient = state->rampCoefficient;
    const float appTarget = float_from_bits(atomic_load_explicit(&state->appGainTarget, memory_order_relaxed));
    const float appStart = state->appGain;

    // --- Medidores: pico de entrada y pico tras la ganancia de la app. ---
    float inputPeak = 0.0f;
    float outputPeak = 0.0f;
    float appGain = appStart;
    for (UInt32 f = 0; f < frames; f++) {
        appGain = ramp_step(appGain, appTarget, coefficient);
        float l = fabsf(left[(size_t)f * leftStride]);
        float r = fabsf(right[(size_t)f * rightStride]);
        float sample = l > r ? l : r;
        if (sample > inputPeak) inputPeak = sample;
        float scaled = sample * appGain;
        if (scaled > outputPeak) outputPeak = scaled;
    }
    const float appEnd = appGain;

    if (outputPeak > float_from_bits(atomic_load_explicit(&state->peak, memory_order_relaxed))) {
        atomic_store_explicit(&state->peak, bits_from_float(outputPeak), memory_order_relaxed);
    }
    if (inputPeak > float_from_bits(atomic_load_explicit(&state->inputPeak, memory_order_relaxed))) {
        atomic_store_explicit(&state->inputPeak, bits_from_float(inputPeak), memory_order_relaxed);
    }

    // --- Escribir cada búfer de salida con ganancia de app × ganancia de dispositivo. ---
    float deviceEnd[MX_MAX_DEVICES];
    for (int i = 0; i < MX_MAX_DEVICES; i++) deviceEnd[i] = state->deviceGain[i];

    UInt32 outputCount = output->mNumberBuffers;
    if (outputCount > (UInt32)state->mapCount) outputCount = (UInt32)state->mapCount;

    for (UInt32 b = 0; b < outputCount; b++) {
        const MXOutputMap map = state->maps[b];
        AudioBuffer *buffer = &output->mBuffers[b];
        const UInt32 channels = buffer->mNumberChannels;
        if (map.device < 0 || buffer->mData == NULL || channels == 0) continue;

        const int hasLeft = map.leftChannel >= 0 && (UInt32)map.leftChannel < channels;
        const int hasRight = map.rightChannel >= 0 && (UInt32)map.rightChannel < channels;
        const int hasMono = map.monoChannel >= 0 && (UInt32)map.monoChannel < channels;
        if (!hasLeft && !hasRight && !hasMono) continue;

        float *out = (float *)buffer->mData;
        UInt32 outFrames = buffer->mDataByteSize / (sizeof(float) * channels);
        if (outFrames > frames) outFrames = frames;

        const float deviceTarget =
            float_from_bits(atomic_load_explicit(&state->deviceGainTarget[map.device], memory_order_relaxed));
        float deviceGain = state->deviceGain[map.device];
        appGain = appStart;

        // Retardo de este dispositivo, en fotogramas.
        uint32_t delay = 0;
        if (hasRing) {
            const float delayMs =
                float_from_bits(atomic_load_explicit(&state->deviceDelayMs[map.device], memory_order_relaxed));
            delay = (uint32_t)(delayMs * (float)state->sampleRate / 1000.0f + 0.5f);
            if (delay > state->maxDelayFrames) delay = state->maxDelayFrames;
        }
        const uint32_t mask = state->ringMask;

        for (UInt32 f = 0; f < outFrames; f++) {
            appGain = ramp_step(appGain, appTarget, coefficient);
            deviceGain = ramp_step(deviceGain, deviceTarget, coefficient);
            const float gain = appGain * deviceGain;
            float l, r;
            if (hasRing) {
                const uint32_t index = (ringStart + f - delay) & mask;
                l = state->ringLeft[index];
                r = state->ringRight[index];
            } else {
                l = left[(size_t)f * leftStride];
                r = right[(size_t)f * rightStride];
            }
            float *frame = out + (size_t)f * channels;
            if (hasLeft) frame[map.leftChannel] = l * gain;
            if (hasRight) frame[map.rightChannel] = r * gain;
            if (hasMono) frame[map.monoChannel] = (l + r) * 0.5f * gain;
        }
        deviceEnd[map.device] = deviceGain;
    }

    state->appGain = appEnd;
    for (int i = 0; i < MX_MAX_DEVICES; i++) state->deviceGain[i] = deviceEnd[i];
    state->ringWrite = ringStart + frames;
    atomic_fetch_add_explicit(&state->framesRendered, frames, memory_order_relaxed);
}
