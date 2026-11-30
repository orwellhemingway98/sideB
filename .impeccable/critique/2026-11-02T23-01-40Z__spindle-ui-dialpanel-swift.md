---
target: the panel
total_score: 25
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 2
target_identity: "file:/Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/Spindle/UI/DialPanel.swift"
target_fingerprint: "sha256:e278dd960e4f5ffe339a0e288bb1f4d426f9989a9c63bf2a00eaccf4fe3c6510"
target_path: /Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/Spindle/UI/DialPanel.swift
timestamp: 2026-11-02T23-01-40Z
slug: spindle-ui-dialpanel-swift
closed: true
---
# Critique: Spindle panel at 0.9.5 (second run)

Score 25/40 (Acceptable; was 23). Method: dual-agent.

| # | Heuristic | Score | Key issue |
|---|---|---|---|
| 1 | Visibility of system status | 3 | Podcast failure is bare 11 pt text, no action (DialPanel.swift:85) |
| 2 | Match system / real world | 3 | "Spotify" hint names a service, not what's on the back |
| 3 | User control and freedom | 3 | A stray click on the ring jumps playback |
| 4 | Consistency and standards | 2 | Return has two meanings; sign-in on the back but sign-out in the menu; titles still .primary (DialPanel.swift:133) |
| 5 | Error prevention | 3 | Ring takes any click as a jump |
| 6 | Recognition rather than recall | 2 | Keys invisible; corners faint; turning the disc never hinted |
| 7 | Flexibility and efficiency | 3 | Keys, rotate, scroll, drag, Option+turn |
| 8 | Aesthetic and minimalist | 3 | Worst-case stack (failure + chapters + Resume + Up Next) |
| 9 | Error recovery | 2 | Read failures and sign-in expiry have no retry |
| 10 | Help and documentation | 1 | No key reference; developer-facing Client ID prompt |

Priority issues
- [P1] Light appearance likely broken (inferred): nothing forces dark; labelColor turns black on the dark Cover Tint and white row/halo inks sit on light glass. Force darkAqua on panel and floating dial, or give inks light values. harden
- [P1] First run / nothing playing says only "Find a show in Library" (DialPanel.swift:94), ignoring Music and Spotify. onboard
- [P2] Source told apart by red vs green 6 pt dot only. colorize
- [P2] Errors and Spotify flow are dead ends: no Try Again; no Sign In in the menu. clarify
- [P2] VoiceOver on the back: labelled "List", focus moves on a 0.35 s timer before the 0.5 spring ends, current row lacks .isSelected. harden

Minor: Unicode ↗ ↙ for Pop out/Put back; turn mark reads as undo/redo; heading truncates with no tooltip; tab switch not grouped for VoiceOver; chapter menu label falls back to the first chapter; podcast Up Next shows under a song. Sidecar specimens use 8 colours and 6 radii outside DESIGN.md (doc drift only).
