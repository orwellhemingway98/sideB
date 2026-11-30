---
target: the panel
total_score: 23
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 2
target_identity: "file:/Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/Spindle/UI/DialPanel.swift"
target_fingerprint: "sha256:bd0e044615de99087b90d3151f1aa034c72653c4dff7ddaa50f4445d0352fcfd"
target_path: /Users/mfelouro/Desktop/OMNI/01_Atelier/06_Claude/spindle/Spindle/UI/DialPanel.swift
timestamp: 2026-11-02T21-53-35Z
slug: spindle-ui-dialpanel-swift
---
# Critique: Spindle panel (DialPanel.swift, cover flip, back of cover)

Score 23/40 (Acceptable). Method: dual-agent.

| # | Heuristic | Score | Key issue |
|---|---|---|---|
| 1 | Visibility of system status | 3 | Dial has no VoiceOver value |
| 2 | Match system / real world | 3 | ⌄/⌃ hint arrows promise a drop; the cover turns sideways |
| 3 | User control and freedom | 3 | Cover turns back unasked when the album changes |
| 4 | Consistency and standards | 2 | Header uses .primary (DialPanel.swift:132) against the Label Ink Rule; hint pill vs Cover pill differ |
| 5 | Error prevention | 3 | One-click "Sign out of Spotify" inside the song list |
| 6 | Recognition rather than recall | 2 | Library/Pop out hover-only; Option+turn undiscoverable |
| 7 | Flexibility and efficiency | 1 | Only Escape works from the keyboard |
| 8 | Aesthetic and minimalist | 3 | Front disciplined; back crowded |
| 9 | Error recovery | 2 | "Couldn't read the album from Music." has no next step |
| 10 | Help and documentation | 1 | First run: one grey line; developer-facing Client ID prompt |

Priority issues
- [P1] VoiceOver reads both faces of the cover: FlipFace hides with opacity only (DialPanel.swift:676). Add accessibilityHidden(!facing), move focus after a turn, give the dial an accessibilityValue. harden
- [P1] No keyboard path beyond Escape: Space play/pause, arrows skip/scrub, Return turn the cover, up/down rows. harden
- [P2] Back of cover is generic and crowded: move sign-out out of the list (ListController.swift:153), simplify heading/footer, tint from artwork. distill
- [P2] Hint arrows contradict the turn: drawn turn glyph or words only. clarify
- [P2] Hover-only Library/Pop out (DialPanel.swift:187): show at low opacity at rest. polish

Minor: 9-10 pt text on glass; no accessibilityHidden anywhere; rows don't announce current; podcast failure text bare; "and 12 more" not reachable; source dot colour-only for sighted users; sidecar design.json has 5 undocumented colours and 7 radii outside DESIGN.md's scale.
