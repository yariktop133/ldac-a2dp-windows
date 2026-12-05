# Sony WH-1000XM5 device binding

Adds the observed WH-1000XM5 USB-IF DeviceID VID `0x054C`, PID `0x0DF0` to the
existing INF for A2DP `110B`, AVRCP `110E` and its idle target record `110C`.
Existing JBL Live 780NC bindings remain unchanged. No generic Bluetooth match,
codec preference, signing requirement or runtime code changes are introduced.
This does not add WF-1000XM5 earbuds or other Sony models.

On one Acer Swift SF314-512 with Intel Bluetooth, this binding initialized all
three Sony profile devnodes without a problem code. The headset negotiated
LDAC stereo, 96 kHz, 24-bit encoder input, MTU 895 and 200 ms reported sink delay.
AVRCP reported absolute volume. The user confirmed a quiet stereo tone through
the driver. ABR reduced bitrate below HQ; sustained 990 kbps is not established.

The source-machine adaptation also contains service fixes submitted separately.
The hardware result therefore validates the Sony binding in that adaptation,
not every behavior of the unchanged upstream service in isolation. This PR
deliberately adds only hardware IDs and this evidence note.

Untested: other adapters, broad sleep/reconnect and microphone coexistence,
all media buttons, extended interference, Driver Verifier/HLK for this adaptation.
Follow the existing development-driver precautions: this is not a Sony-certified
or Microsoft production-signed driver, and test signing has system-wide effects.
Retain standard audio and a recoverable test installation. INF rebuild/re-signing
is required; do not edit a signed package's INF in place.
