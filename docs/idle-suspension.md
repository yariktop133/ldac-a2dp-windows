# Optional suspension of silent open endpoints

The existing default intentionally keeps an open Windows endpoint streaming to
avoid link restart stalls. This PR preserves that behavior by default.

Set `"suspendOnSilence": true` in a device's ProgramData/LdacA2dp/settings.json
entry to suspend after `holdSeconds` without source signal, even if an application
keeps its endpoint open or supplies zero/dither PCM. The JSON property survives
settings-UI saves; there is no new UI control. Presets restore the default false.
Changing only the hold/idle policy does not recreate the encoder.

Activity is sampled before synthetic silence/warm-up. Integer endpoint input
allows one LSB at its valid precision, scaled conservatively for service volume;
float uses exact zero. Other sources retain the existing 1e-4 threshold. PCM
samples are not changed, but integer signals entirely within one LSB can be
classified as silence. Short gaps still use the existing silence fill.

On one WH-1000XM5/Intel Bluetooth PC, the enabled variant stopped submitting
media packets in settled silence while Windows kept its stream open, then resumed
for quiet tones. Exact-zero detection alone failed because 16-bit mixer silence
contained +/- one LSB. This demonstrates idle media reduction, not measured
Wi-Fi throughput, RF airtime or broad hardware compatibility.

**Tradeoff:** the existing 0.3–2 s warm-up and source-backlog discard remain.
Resuming can omit the beginning of music or short game/notification sounds.
Kernel PCM-overflow counters increased around START in probes; media-send success
does not imply gapless PCM. Use false/default when prompt onset matters. No
new JBL hardware run or systematic sleep/resume evaluation was performed.

Tests cover startup without signal, hold boundaries, repeated zero/empty reads,
very quiet float activity, integer dither/two-LSB input, resumed activity and
default/JSON policy parsing. Unit tests do not replace listening tests.
