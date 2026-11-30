---
target: sideB panel and cover
total_score: 24
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 3
target_identity: "file:/Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/SideB/UI/Panel.swift"
target_fingerprint: "sha256:c767f8a3161d550b0ca983c9cfa2c1db0c9a12f4e530f2656c03bff7cfad0523"
target_path: /Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/SideB/UI/Panel.swift
timestamp: 2026-11-07T00-05-15Z
slug: sideb-ui-panel-swift
---
# Critique: sideB panel and cover at 0.16.5

Method: design review only (detector not applicable, native platform). Score 24/40 (Acceptable). Rendered states had no real glass or motion.

| # | Heuristic | Score | Key issue |
|---|---|---|---|
| 1 | Visibility of system status | 2 | Drag shows no target time; strip can't show paused; music commands fail silently |
| 2 | Match system / real world | 3 | "Up Next" under music is the podcast queue; "Spotify" hint |
| 3 | User control and freedom | 3 | Escape is layered well; a drag can't be cancelled |
| 4 | Consistency and standards | 2 | Pop out / Show Mini Player / Put back naming; hover only on the Resume row |
| 5 | Error prevention | 2 | Controls move under the pointer when a title wraps |
| 6 | Recognition rather than recall | 2 | Keys only in README; faint corner buttons; right-click-only menu |
| 7 | Flexibility and efficiency | 3 | Keys and scroll are good; none in mini player, none for Resume or Up Next |
| 8 | Aesthetic and minimalist | 3 | Busy music panel carries two podcast rows |
| 9 | Error recovery | 2 | Try Again exists for podcasts and lists, nothing for failed music commands |
| 10 | Help and documentation | 2 | Lesson and setup copy are good; no in-app key list |

Specificity: cover, flip, tinted back and glass are authored; below the title still reads as Control Center.

Priority issues
- [P1] Playback controls jump about 18 pt when a title wraps: Panel titles lineLimit(2) with no reserved height, top-anchored window. layout
- [P1] Dragging the line shows no target time: dragFraction is local, times read displayPosition (Transport.swift). harden
- [P1] Music commands fail silently, and an old Spotify sign-in falls back with no message (MusicRemote.command). clarify, harden
- [P2] Menu bar strip can't show paused or name what's playing: no isPlaying, toolTip or accessibility value (StatusStrip.swift). polish
- [P2] Bottom of the music panel: Up Next is the podcast queue, shown under music with Resume; 548 pt, thumbnails 28 and 24 pt so text columns differ by 4 pt. distill

Minor: mini player never shows a title and takes no keys; naming of Pop out/Put back; list rows have no hover or tooltip; "Spotify" hint repeats the source line; pill() and chapter menu skip labelColor; mini times 10 pt medium against caption 11; DESIGN.md's rule against hover-only controls contradicts its mini player spec; hint pill covers cover type at full strength.

Questions: should controls hold still even if one-line titles leave a gap? Does the podcast queue belong in the music panel? What would the strip say at a glance if it had one more pixel of meaning?
