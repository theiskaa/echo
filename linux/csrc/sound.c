/*
 * What this computer plays, recorded, and what comes from another computer, played: one PipeWire stream at a time, in
 * 32-bit floats at 48 kHz, interleaved. In C, as PipeWire's formats are built by inline functions of its headers.
 */
#include <stdbool.h>
#include <stdint.h>
#include <stdlib.h>

#include <pipewire/pipewire.h>
#include <spa/param/audio/format-utils.h>

#define RATE 48000
/* How long PipeWire is given to start a stream, in seconds. Not measured: it takes some 20 ms where it works. */
#define START_LIMIT 5

struct echo_sound {
    struct pw_thread_loop *loop;
    struct pw_stream *stream;
    bool plays;
    uint32_t frame;
    enum { STARTING, GOING, OVER } is;
    double speed;
    double (*samples)(void *owner, float *samples, uint32_t frames, uint64_t at);
    void (*ended)(void *owner);
    void *owner;
};

static void on_state(void *data, enum pw_stream_state old, enum pw_stream_state state, const char *error)
{
    struct echo_sound *sound = data;
    (void)old;
    (void)error;
    if (state == PW_STREAM_STATE_STREAMING && sound->is == STARTING) {
        sound->is = GOING;
    } else if (state == PW_STREAM_STATE_ERROR || (state == PW_STREAM_STATE_UNCONNECTED && sound->is == GOING)) {
        const bool went = sound->is == GOING;
        sound->is = OVER;
        if (went)
            sound->ended(sound->owner);
    }
    pw_thread_loop_signal(sound->loop, false);
}

static void on_process(void *data)
{
    struct echo_sound *sound = data;
    struct pw_buffer *buffer;
    /* One at a time where it plays: what is filled ahead only comes later. */
    while ((buffer = pw_stream_dequeue_buffer(sound->stream)) != NULL) {
        struct spa_data *held = &buffer->buffer->datas[0];
        if (held->data == NULL) {
            pw_stream_queue_buffer(sound->stream, buffer);
            continue;
        }
        if (!sound->plays) {
            const uint32_t from = SPA_MIN(held->chunk->offset, held->maxsize);
            const uint32_t size = SPA_MIN(held->chunk->size, held->maxsize - from);
            sound->samples(sound->owner, SPA_PTROFF(held->data, from, float), size / sound->frame, buffer->time);
            pw_stream_queue_buffer(sound->stream, buffer);
            continue;
        }
        uint32_t frames = held->maxsize / sound->frame;
        if (buffer->requested != 0)
            frames = SPA_MIN(frames, buffer->requested);
        const double speed = sound->samples(sound->owner, held->data, frames, 0);
        held->chunk->offset = 0;
        held->chunk->stride = (int32_t)sound->frame;
        held->chunk->size = frames * sound->frame;
        pw_stream_queue_buffer(sound->stream, buffer);
        /* PipeWire's rate is what it plays for what it is given: over 1 is slower. It is never just 1, from the first
         * buffer on, as its resampler steps aside there and what plays jumps by a part of a sample: on a tone of 1 kHz
         * that was a click a thousand times the step that a change of a thousandth leaves while it is kept on. */
        if (speed != sound->speed) {
            sound->speed = speed;
            pw_stream_set_rate(sound->stream, 1.0 / speed + 1e-6);
        }
        return;
    }
}

static const struct pw_stream_events events = {
    PW_VERSION_STREAM_EVENTS,
    .state_changed = on_state,
    .process = on_process,
};

void echo_sound_close(struct echo_sound *sound)
{
    pw_thread_loop_lock(sound->loop);
    sound->is = OVER;
    if (sound->stream != NULL)
        pw_stream_destroy(sound->stream);
    pw_thread_loop_unlock(sound->loop);
    pw_thread_loop_stop(sound->loop);
    pw_thread_loop_destroy(sound->loop);
    free(sound);
}

/* Opens a stream and waits until it goes; NULL when it doesn't. `samples` is handed each buffer: to read, with when it
 * was recorded, or to fill, answering how fast it is to play. It is never called again once the stream is closed, nor
 * is `ended`, which is called if PipeWire ends it. */
struct echo_sound *echo_sound_open(bool plays, uint32_t channels, const char *title,
                                   double (*samples)(void *, float *, uint32_t, uint64_t), void (*ended)(void *),
                                   void *owner)
{
    pw_init(NULL, NULL);
    struct echo_sound *sound = calloc(1, sizeof(*sound));
    if (sound == NULL)
        return NULL;
    sound->loop = pw_thread_loop_new("echo-sound", NULL);
    if (sound->loop == NULL || pw_thread_loop_start(sound->loop) != 0) {
        if (sound->loop != NULL)
            pw_thread_loop_destroy(sound->loop);
        free(sound);
        return NULL;
    }
    sound->plays = plays;
    sound->frame = channels * (uint32_t)sizeof(float);
    sound->samples = samples;
    sound->ended = ended;
    sound->owner = owner;

    pw_thread_loop_lock(sound->loop);
    /* What is recorded goes to the speakers, and never comes from the microphone: with `stream.capture.sink` the stream
     * is linked to an output or to nothing. */
    struct pw_properties *names = pw_properties_new(
        PW_KEY_APP_NAME, "Echo", PW_KEY_APP_ID, "dev.theiskaa.echo", PW_KEY_NODE_NAME, "echo", PW_KEY_MEDIA_NAME, title,
        PW_KEY_MEDIA_TYPE, "Audio", PW_KEY_MEDIA_CATEGORY, plays ? "Playback" : "Capture",
        PW_KEY_STREAM_CAPTURE_SINK, plays ? "false" : "true", NULL);
    if (names != NULL)
        sound->stream = pw_stream_new_simple(pw_thread_loop_get_loop(sound->loop), "Echo", names, &events, sound);
    bool goes = false;
    if (sound->stream != NULL) {
        uint8_t room[512];
        struct spa_pod_builder builder = SPA_POD_BUILDER_INIT(room, sizeof(room));
        struct spa_audio_info_raw format = SPA_AUDIO_INFO_RAW_INIT(.format = SPA_AUDIO_FORMAT_F32, .rate = RATE,
                                                                   .channels = channels);
        if (channels == 1) {
            format.position[0] = SPA_AUDIO_CHANNEL_MONO;
        } else {
            format.position[0] = SPA_AUDIO_CHANNEL_FL;
            format.position[1] = SPA_AUDIO_CHANNEL_FR;
        }
        const struct spa_pod *formats[] = {spa_format_audio_raw_build(&builder, SPA_PARAM_EnumFormat, &format)};
        /* The speaker asks for its sound on PipeWire's own thread, which waits here only while a packet is
         * copied. */
        const enum pw_stream_flags flags = PW_STREAM_FLAG_AUTOCONNECT | PW_STREAM_FLAG_MAP_BUFFERS |
                                           (plays ? PW_STREAM_FLAG_RT_PROCESS : PW_STREAM_FLAG_NONE);
        if (pw_stream_connect(sound->stream, plays ? PW_DIRECTION_OUTPUT : PW_DIRECTION_INPUT, PW_ID_ANY, flags,
                              formats, 1) == 0) {
            while (sound->is == STARTING && pw_thread_loop_timed_wait(sound->loop, START_LIMIT) == 0) {
            }
            goes = sound->is == GOING;
        }
    }
    pw_thread_loop_unlock(sound->loop);
    if (!goes) {
        echo_sound_close(sound);
        return NULL;
    }
    return sound;
}
