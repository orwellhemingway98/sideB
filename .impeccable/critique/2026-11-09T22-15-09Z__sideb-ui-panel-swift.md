---
target: sideB panel and cover
total_score: 29
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 0
target_identity: "file:/Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/SideB/UI/Panel.swift"
target_fingerprint: "sha256:203d2f4c57a968f3848326cc03822c762cfa7ca0e7edd1087fa4b4686874cf0f"
target_path: /Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/SideB/UI/Panel.swift
timestamp: 2026-11-09T22-15-09Z
slug: sideb-ui-panel-swift
---
# Critique: sideB panel, cover and mini player at 0.16.15 (after every earlier priority)

Method: design review only (detector not applicable, native platform). Score 29/40 (Good; 24 → 27 → 29). Self-review of own fixes; flat renders; nothing yet tried in real use, including the Spotify window fix.

| # | Heuristic | Score | Key issue |
|---|---|---|---|
| 1 | Visibility of system status | 3 | Clicked rows light at once; cover and title still wait for the app |
| 2 | Match system / real world | 3 | "Details" and "Resume podcast" read plainly |
| 3 | User control and freedom | 3 | Esc drops a drag; no undo for a seek |
| 4 | Consistency and standards | 2 | One feature named Pop out, Put back, Put Back, Show/Hide Mini Player; Sign in/Sign In |
| 5 | Error prevention | 3 | Mini player focus can swallow typing |
| 6 | Recognition rather than recall | 3 | Keys listed and R shown; scroll gestures still taught once |
| 7 | Flexibility and efficiency | 3 | Keys in panel and mini player |
| 8 | Aesthetic and minimalist | 3 | Quieter hint and music panel |
| 9 | Error recovery | 3 | Notes in panel and mini player |
| 10 | Help and documentation | 3 | Keyboard Shortcuts list; omits scroll and Option-scroll |

Priority issues (no P0 or P1)
- [P2] Mini player keeps keyboard focus after a click: Space or R meant for another app plays, pauses or resumes. Decide from real use: keep, or keys only under the pointer. harden
- [P2] One feature, five names (Panel.swift:250, 567; MiniPlayer.swift:191, 333; StatusMenu.swift:20), plus Sign in/Sign In casing. clarify
- [P2] Scroll gestures hidden: scrub-scroll and Option-scroll volume only in a one-time lesson (ScrollLesson.swift:24); the shortcuts list omits them. clarify
- [P3] DESIGN.md drifted: "one pill" (line 100), and "Don't hide controls until hover" (line 316) contradicts the mini player; hint tracking undocumented in code. document
- [P3] Panel monitor swallows R (and other panel keys) even when they do nothing. polish

Corrected: the Keyboard Shortcuts alert does not pause updates (timer runs in common modes).
Minor: sign-in note covers the mini player's art until renewed; 2.5 s Spotify timeout can play a song twice on a slow network; first-run Spotify setup still needs a developer app.
