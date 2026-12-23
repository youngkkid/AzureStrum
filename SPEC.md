# AzureStrum — individual specification
Target: musicians developing their strumming and rhythmic accuracy offline. Bundle: com.cobaltcricket.azurestrum; iOS 18.0+. User creates a rhythm pattern, starts practice, taps against a real audible beat, finishes, records notes, reviews measurable results and repeats. No account, tracking or external permissions, or subscription.

## Screens and navigation
Root is a cobalt stage/score-card dashboard. Four bottom custom rail destinations: Stage, Patterns, Journal, Progress. Settings via gear from Stage. Pattern editor and drill details push from library, live practice pushes from Stage or detail. Session detail/edit pushes from Journal. Settings, achievements, practice stage, library, pattern editor, pattern detail, journal, session detail provide >6 functional screens.
| Screen | Content/action | Result/errors |
|---|---|---|
| Stage | BPM display, meter, sound, choose pattern; start | metronome practice; default free practice works without custom records |
| Patterns | user-created pattern collection, add, filter | editor/detail; honest empty state |
| Pattern editor | title, 40–220 BPM, meter 2/3/4/6, one down/up/rest per beat | Save validated; cancel/discard; edit/delete saved pattern |
| Pattern detail | pattern notation, BPM/meter; edit, delete, practice | actual pattern selected for drill |
| Practice | real metronome, count-in/beat visual, TAP button, live signed timing error; finish | persisted session only after at least one tap; cancel confirm |
| Journal | chronological dated sessions with average absolute deviation | details; empty state |
| Session detail | tap count, duration, timing deviation; editable notes | notes saved; confirmed delete |
| Progress | earned and locked badges, actual aggregate session statistics | unlock permanently from saved sessions |
| Settings | click sound enable, haptics enable, default BPM/meter | applied immediately / next practice, persists |

## Data and functionality
Pattern: UUID, nonblank trimmed title (1...60), BPM 40...220, meter [2,3,4,6], exact count of strokes (down/up/rest) matching meter. Switching meter trims/pads with down strokes. Distinct IDs allow repeated names. Session: UUID, date, pattern-title snapshot, BPM/meter, duration seconds, signed tap offsets in milliseconds, notes <= 1000. Pattern removal leaves historical snapshots. Delete session after confirmation; badges already earned remain. JSON atomic file write to application support; load failure surfaced, previous stable in-memory data preserved on save error. Preferences only in UserDefaults.
Practice uses monotonic CACurrentMediaTime and nearest beat at start + n × 60/BPM: signed offset (tap timestamp minus nearest beat) × 1000; negative early, positive late, absolute mean deviation shown (one decimal), initial beat is index 0. At 120 BPM, +0.47 sec = -30 ms, +0.52 sec = +20 ms; mean absolute 25 ms. The last-24 timing trace shares a fixed zero line; early bars descend, late bars rise, 40 points represents 200 ms each way, clipped for larger errors. Taps recorded only during running practice; visual beat derived from elapsed time, sound emitted on each beat (accent beat 0) with local precomputed waveforms, no microphone. Practice stops on leaving screen or background; no hidden audio. Haptics optional. Finish requires ≥1 tap, saves real duration and measured offsets; no invented accuracy. Notes editable, no forced text. Empty aggregate displays em dash.
Achievements: First Take after 1 session; In the Pocket after a session with >=8 taps and mean abs ≤70 ms; Three Sessions after 3; Long Groove after 60 cumulative practice seconds. Earned persist even after deleting a session; progress for unearned derived from current data. 
## Visual
Signal/music editorial design; cobalt #183CCF, ink #142354, cream #F9F4E8, coral #FF785A; monospaced beat numbers, heavy condensed-style system rounded/monospaced typography, tall cobalt stage, waveform and segmented rhythm grid, cream paper journal, white-on-cobalt accent with legible contrast, 44pt tap targets. Custom rail rather than generic tab template; NavigationStack uses system back and no duplicate headers. Dynamic Type flexible layouts/scroll; accessibility sizes use icon-only rail with labeled, selected accessible controls, high-contrast labels and accessibility labels, Reduce Motion disables decorative animation. Splash animated alternating beat marks, two onboarding pages explain timing and patterns, debug-only sample button. Icon: a bold cream pick silhouette, three rhythmic bars coral and cream, cobalt edge-to-edge background, flat vector, no text. Different from botanical RootFugue.
## Acceptance
- Clean Release: onboarding ends on Stage without demo data; debug-only sample action absent.
- Create pattern; whitespace title rejected; BPM/meter bounded; save, relaunch, edit, delete (confirm); journal snapshots unaffected.
- Start metronome at selected tempo; beat indicator and optional audible clicks; tap offset computed against monotonic grid; finish disabled until taps; save notes/history; delete confirmed; persistence through relaunch.
- Verify settings toggles and default tempo/meter persisted and applied.
- Achievement unlock on real threshold; status persists after delete/relaunch.
- Verify stage, pattern/detail/editor, practice, journal/detail, Progress, Settings on compact screen and larger with keyboard. Use actual simulator/runtime labels; iOS 18 runtime if installed.
- Unit test timing examples, validation/meter resizing, storage/achievement rules. UI test end-to-end pattern creation, practice, history/relaunch; independent QA tests compact and XR-size/release.

## Privacy policy
Settings opens an in-app WKWebView at https://youngkkid.github.io/ios-app-privacy-policies/azure-strum/ only after an explicit selection. Read offline opens the byte-identical bundled policy without a network request. Failed navigation falls back to the local policy and allows retry. Website storage is nonpersistent, content JavaScript disabled, and only explicit HTTPS link taps may open the system browser. Core app records stay local; no account or tracking.
