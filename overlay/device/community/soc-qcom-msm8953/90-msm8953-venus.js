// Enable zero-copy Venus V4L2-M2M hardware decode via system libavcodec.
pref("media.hardware-video-decoding.force-enabled", true);
// Venus lacks AV1 hardware decode.
pref("media.av1.enabled", false);
// Firefox 161 lacks media.prefer-ffmpeg, so bundled FFVPX handles MSE VP9 in
// software instead of delegating to vp9_v4l2m2m. Prefer H.264 for MSE streams.
pref("media.mediasource.vp9.enabled", false);
