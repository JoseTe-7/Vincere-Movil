# VincereHandball

Instant replay for handball matches and training. This Android edition is based on the original InstantReplay project and keeps its Camera and Viewer workflow: continuous capture, rolling replay buffer, instant clip saving, local streaming, QR pairing, slow-motion and frame-by-frame review, tags and clip library. It also includes local team, player and jersey-number management. The Android minimum SDK is API 27 (Android 8.1).

See [README.es.md](README.es.md) for the full setup guide in Spanish. The app works locally over Wi-Fi and does not require Internet during a session.

Android 8.1/9 use the legacy Camera2 session and public `Movies/VincereHandball` storage path, which requires the runtime read/write storage permissions. Android 10+ keeps the MediaStore implementation. The API 27 path is prepared but still needs a physical API 27 device test.

Original project attribution and licensing: see `LICENSE`, `NOTICE` and `REBRANDING.md`.


## iOS

The iOS app currently runs the Viewer role. Custom clip editing/export (intros, labels, titles, notes slides, ZIP and merged videos) is implemented with AVFoundation. The Android Camera role and YouTube capture/download tools remain Android-only until native iOS equivalents are implemented. See [IOS_SETUP.md](IOS_SETUP.md) and the beginner [GitHub Actions iOS guide](GUIA_GITHUB_ACTIONS_IOS_PASO_A_PASO.md).
