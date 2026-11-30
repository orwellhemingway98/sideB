---
target: sideB panel and cover
total_score: 27
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 0
target_identity: "file:/Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/SideB/UI/Panel.swift"
target_fingerprint: "sha256:91eb13883cf505f418d7ab7b1a2c3268a275ed6f2b6d4b9b849510c4aab4d346"
target_path: /Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/SideB/UI/Panel.swift
timestamp: 2026-11-07T00-58-25Z
slug: sideb-ui-panel-swift
---
# Critique: sideB panel and cover at 0.16.10 (after the five priority fixes)

Method: design review only (detector not applicable, native platform). Score 27/40 (Acceptable; 24 → 27). Self-review of own fixes, rendered without real glass, not yet tried in real use.

| # | Heuristic | Score | Key issue |
|---|---|---|---|
| 1 | Visibility of system status | 3 | A clicked row gives no immediate response |
| 2 | Match system / real world | 3 | "Spotify" hint says nothing about the back |
| 3 | User control and freedom | 3 | A drag can't be cancelled |
| 4 | Consistency and standards | 2 | Hover only on Resume; Pop out/Put back/Put Back/Show Mini Player; Sign in/Sign In |
| 5 | Error prevention | 3 | Steady controls and drag preview help |
| 6 | Recognition rather than recall | 2 | Keys only in README; faint corner buttons |
| 7 | Flexibility and efficiency | 3 | No key reaches Resume, chapters, speed or Pop out |
| 8 | Aesthetic and minimalist | 3 | Calmer music panel; hint pill covers cover type |
| 9 | Error recovery | 3 | Notes and Sign In Again; none in mini player |
| 10 | Help and documentation | 2 | No key list in the app |

Priority issues (no P0 or P1)
- [P2] Clicking a song gives no immediate response, made slower by the Web API fix: up to a 10 s timeout before fallback (SpotifyClient timeoutInterval), row highlight waits for a poll. harden
- [P2] Keys are invisible and don't reach Resume, chapters, speed or Pop out. clarify
- [P2] Mini player left behind: no title, no keys, no failure notes, no Find a Show. shape
- [P2] Hover and tooltips are patchy: only Resume lights, list rows have no tooltip for cut-off titles. polish
- [P2] Cover overlays: hint at full strength covers cover type, corners at 35%, "Spotify" hint repeats the source line. quieter

Minor: mini player naming; Sign in/Sign In casing; with music playing and no paused episode the queue is unreachable from the panel; one-line title leaves a 33 pt gap above the line, worth checking on glass; pill text skips labelColor, unverified on glass; DESIGN.md says one pill and contradicts its mini player on hover-only controls; hint pill lacks the documented 1 pt tracking.
