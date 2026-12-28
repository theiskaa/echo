#include <stdint.h>
#include <stdlib.h>
#include <limits.h>

#include <libavcodec/avcodec.h>
#include <libavutil/frame.h>
#include <libavutil/log.h>
#include <libavutil/opt.h>
#include <libavutil/pixfmt.h>
#include <libswscale/swscale.h>

// The screen's pixels go in as the compositor gives them (four bytes a pixel, or three), are converted to BT.709 video-range
// 4:4:4, which is what Echo's viewers draw, and are encoded by the GPU as HEVC with no reordering and one quantizer.
typedef struct EchoHevcEncoder {
    AVCodecContext *ctx;
    AVFrame *frame;
    AVPacket *pkt;
    struct SwsContext *sws;
    int src_h;
    int64_t count;
} EchoHevcEncoder;

void echo_hevc_enc_destroy(EchoHevcEncoder *enc) {
    if (!enc) return;
    if (enc->sws) sws_freeContext(enc->sws);
    if (enc->frame) av_frame_free(&enc->frame);
    if (enc->pkt) av_packet_free(&enc->pkt);
    if (enc->ctx) avcodec_free_context(&enc->ctx);
    free(enc);
}

// `src_format`: 0 for bytes B, G, R, x (wl_shm's XRGB8888 and ARGB8888), 1 for R, G, B, x (XBGR8888 and ABGR8888),
// 2 for R, G, B (BGR888), 3 for B, G, R (RGB888).
// Returns NULL when the GPU's HEVC encoder can't start at this size.
EchoHevcEncoder *echo_hevc_enc_create(
    int32_t src_w,
    int32_t src_h,
    int32_t src_format,
    int32_t dst_w,
    int32_t dst_h,
    int32_t qp
) {
    av_log_set_level(AV_LOG_ERROR);
    const AVCodec *codec = avcodec_find_encoder_by_name("hevc_nvenc");
    if (!codec) return NULL;

    EchoHevcEncoder *enc = calloc(1, sizeof(EchoHevcEncoder));
    if (!enc) return NULL;
    enc->src_h = src_h;
    enc->ctx = avcodec_alloc_context3(codec);
    enc->frame = av_frame_alloc();
    enc->pkt = av_packet_alloc();
    if (!enc->ctx || !enc->frame || !enc->pkt) {
        echo_hevc_enc_destroy(enc);
        return NULL;
    }

    AVCodecContext *ctx = enc->ctx;
    ctx->width = dst_w;
    ctx->height = dst_h;
    ctx->pix_fmt = AV_PIX_FMT_YUV444P;
    ctx->time_base = (AVRational){1, 60};
    ctx->framerate = (AVRational){60, 1};
    ctx->color_range = AVCOL_RANGE_MPEG;
    ctx->colorspace = AVCOL_SPC_BT709;
    ctx->color_primaries = AVCOL_PRI_BT709;
    ctx->color_trc = AVCOL_TRC_BT709;
    ctx->max_b_frames = 0;
    // Key frames only when asked: one costs as much as many frames of typing.
    ctx->gop_size = INT_MAX;

    // Without any of these the stream loses 4:4:4, adds delay or sends key frames unasked.
    const char *options[][2] = {
        {"profile", "rext"}, {"preset", "p1"}, {"tune", "ull"},  {"zerolatency", "1"},
        {"rc", "constqp"},   {"delay", "0"},   {"forced-idr", "1"},
    };
    for (size_t i = 0; i < sizeof(options) / sizeof(options[0]); i++) {
        if (av_opt_set(ctx->priv_data, options[i][0], options[i][1], 0) < 0) {
            echo_hevc_enc_destroy(enc);
            return NULL;
        }
    }
    if (av_opt_set_int(ctx->priv_data, "qp", qp, 0) < 0 || avcodec_open2(ctx, codec, NULL) < 0) {
        echo_hevc_enc_destroy(enc);
        return NULL;
    }

    enc->frame->format = AV_PIX_FMT_YUV444P;
    enc->frame->width = dst_w;
    enc->frame->height = dst_h;
    if (av_frame_get_buffer(enc->frame, 0) < 0) {
        echo_hevc_enc_destroy(enc);
        return NULL;
    }

    // Scaled smoothly only when the viewer shows the screen smaller; pixel for pixel otherwise.
    int filter = (src_w == dst_w && src_h == dst_h) ? SWS_POINT : SWS_BICUBIC;
    static const enum AVPixelFormat formats[] = {AV_PIX_FMT_BGR0, AV_PIX_FMT_RGB0, AV_PIX_FMT_RGB24, AV_PIX_FMT_BGR24};
    if (src_format < 0 || src_format > 3) {
        echo_hevc_enc_destroy(enc);
        return NULL;
    }
    enc->sws = sws_getContext(
        src_w, src_h, formats[src_format],
        dst_w, dst_h, AV_PIX_FMT_YUV444P,
        filter | SWS_ACCURATE_RND, NULL, NULL, NULL
    );
    if (!enc->sws) {
        echo_hevc_enc_destroy(enc);
        return NULL;
    }
    // Full-range RGB in, BT.709 video range out.
    const int *bt709 = sws_getCoefficients(SWS_CS_ITU709);
    sws_setColorspaceDetails(enc->sws, bt709, 1, bt709, 0, 0, 1 << 16, 1 << 16);
    return enc;
}

// Encodes one picture. `stride` is negative, and `pixels` the last row, for a picture stored bottom up.
// Returns 1 with the access unit in `out` (Annex B, good until the next call), 0 when the encoder gave none, and a
// negative number when it failed.
int32_t echo_hevc_enc_encode(
    EchoHevcEncoder *enc,
    const uint8_t *pixels,
    int32_t stride,
    int32_t force_key,
    const uint8_t **out,
    int32_t *out_len,
    int32_t *is_key
) {
    if (!enc || !pixels || !out || !out_len || !is_key) return -1;
    av_packet_unref(enc->pkt);
    if (av_frame_make_writable(enc->frame) < 0) return -2;

    const uint8_t *src[4] = {pixels, NULL, NULL, NULL};
    int src_stride[4] = {stride, 0, 0, 0};
    sws_scale(enc->sws, src, src_stride, 0, enc->src_h, enc->frame->data, enc->frame->linesize);

    enc->frame->pts = enc->count++;
    enc->frame->pict_type = force_key ? AV_PICTURE_TYPE_I : AV_PICTURE_TYPE_NONE;
    int ret = avcodec_send_frame(enc->ctx, enc->frame);
    if (ret < 0) return ret;
    ret = avcodec_receive_packet(enc->ctx, enc->pkt);
    if (ret == AVERROR(EAGAIN)) return 0;
    if (ret < 0) return ret;

    *out = enc->pkt->data;
    *out_len = enc->pkt->size;
    *is_key = (enc->pkt->flags & AV_PKT_FLAG_KEY) != 0;
    return 1;
}
