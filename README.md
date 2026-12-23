# AzureStrum
A local, native SwiftUI rhythm studio for musicians. Design and playback of saved strumming patterns, audible accent metronome, measured tap-timing practice, journal and earned achievements. No backend, account or permissions; no audio recording. Practice works offline; the optional Privacy Policy viewer can request its public HTTPS page.

## Open
Open AzureStrum.xcodeproj in Xcode 27.3 (or a compatible Xcode with iOS 18+ SDK), choose the shared AzureStrum scheme and an installed iPhone simulator. For a physical iPhone, select your own signing team in Signing & Capabilities; no provisioning account or signing key is included. Bundle ID com.cobaltcricket.azurestrum, app name AzureStrum, deployment 18.0.

## Practice
Set BPM and beats per bar in Stage or pick a saved pattern. Open practice, start the click, tap to the beat; tap deviations are measured against a monotonic beat grid. Stop and save the actual take, then edit its notes in Journal. Metronome audio is a locally constructed, accented repeating PCM waveform. The device's silent mode and audio routing can affect audibility; no microphone is needed. Switch sound/haptics and initial free-practice defaults in Settings.

## Architecture
Domain.swift: data types, validation, pure timing mathematics and achievement rules. LocalStorage.swift: atomic local Codable ledger. Studio.swift: app MVVM state, persistence and preferences; PracticeClock handles monotonic clock and local AVAudioPlayer. Views grouped by feature, custom cobalt rail and editorial score design. Storage errors retain the existing saved file. Preferences use UserDefaults and Privacy Manifest contains its declared reason.

## Tests
Run the shared scheme tests on one simulator, disable parallel simulator testing where hosts have limited resources. Tests exercise signed timing offsets, pattern validation, persistence, unlock logic, valid WAV structure and a UI practice journey. Release is sample-free; Debug offers an optional demonstration pattern on onboarding only. No hidden network behavior.
See SPEC.md and QA.md for acceptance and observed limits. The icon is opaque 1024×1024 AI-directed local vector rendering; ICON_PROMPT.md contains the brief for optional separate image generation.

## Privacy policy
Settings opens an in-app WKWebView at https://youngkkid.github.io/ios-app-privacy-policies/azure-strum/ only after an explicit selection. Read offline opens the byte-identical bundled policy without a network request. Failed navigation falls back to the local policy and allows retry. Website storage is nonpersistent, content JavaScript disabled, and only explicit HTTPS link taps may open the system browser. Core app records stay local; no account or tracking.
