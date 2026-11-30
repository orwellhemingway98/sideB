---
target: the panel and mini player
total_score: 25
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 2
target_identity: "file:/Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/Spindle/UI/DialPanel.swift"
target_fingerprint: "sha256:ca5d67c368dcbd3b843b7058b1f09adea59d5887d2c91e8fa3735815c5749839"
target_path: /Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/Spindle/UI/DialPanel.swift
timestamp: 2026-11-03T01-05-08Z
slug: spindle-ui-dialpanel-swift
---
# Critique: Spindle panel and mini player at 0.13.6 (after the dial was replaced)

Score 25/40 (Acceptable; 23 → 25 → 25). Method: dual-agent.

| # | Heuristic | Score | Key issue |
|---|---|---|---|
| 1 | Visibility of system status | 3 | |
| 2 | Match system / real world | 3 | |
| 3 | User control and freedom | 3 | |
| 4 | Consistency and standards | 2 | Pop out / Show Mini Player / Put Back name one thing three ways |
| 5 | Error prevention | 2 | A single click on the line seeks, no undo |
| 6 | Recognition rather than recall | 2 | Keys, Option+scroll volume, right-click-only Put Back |
| 7 | Flexibility and efficiency | 3 | |
| 8 | Aesthetic and minimalist | 3 | Podcast panel stacks ~12 targets |
| 9 | Error recovery | 3 | Try Again added |
| 10 | Help and documentation | 1 | Lesson only teaches scrolling |

Specificity: panel ~60% own (cover flip, tinted back, develop-in, tinted glass); below the title is Control Center; mini player ~20% (iPhone card). Docs still describe a dial.

Priority issues
- [P1] Mini player times truncate past an hour: fixed 40/44 pt widths (FloatingDial.swift:163-165). harden
- [P1] One click on the line seeks with no undo: DragGesture minimumDistance 0 (Transport.swift:48). harden
- [P2] Volume borrows the progress line; mini shows a bare "40%". clarify
- [P2] Podcast speed button overlaps forward's hit area (ZStack, DialPanel.swift:232). layout
- [P2] Nothing distinctive below the cover; North Star/positioning still a dial. bolder, then shape

Minor: no .help on truncated titles; playing row lacks .isSelected; "Cover" label lacks title; mini player empty state has no Find a Show; mini player can't take keys; stale "disc"/"halo" comments and Dial* type names; DESIGN.md Volume token 17 pt vs 11 pt in code; design.json specimens out of date.
