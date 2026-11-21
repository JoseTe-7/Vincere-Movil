# Rebranding notes

## What changed
- Visible product name changed to VincereHandball in app metadata, Spanish/English localizations, Android notification title, local web viewer fallback, camera name and stored clip/recording names.
- Android application ID and namespace changed to `com.vincerehandball.mobile`.
- Local network discovery service changed to `_vincerehandball._tcp` for this branded build. All clients in a session must use a compatible VincereHandball build.
- Replaced the launcher icon, splash artwork, favicon and PWA icons with the Vincere mark.
- Updated Material color theme to midnight navy with cyan and magenta accents; added a brand lockup to the role-selection screen.
- Renamed the Flutter app package to `vincere_handball` and updated its imports.

## What was intentionally kept
- Capture pipeline, Android/Kotlin plugin package names, MediaCodec/Camera2 implementation, WebRTC signaling, HTTP/WebSocket API shape, and internal MethodChannel names. These identifiers are implementation details and are retained to minimize regression risk.
- Legacy template serialization identifier `instantreplay.template` so existing exported tag templates remain importable.
- Original Apache-2.0 license and upstream attribution.

## Not part of this edition
- Python desktop recorder integration.
- Windows host mode.
- Cross-device cloud synchronization.
- Team/player/handball exercise management from VincereHandball Grabadora.
