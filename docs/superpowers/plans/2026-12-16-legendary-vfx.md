# Legendary VFX Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Ship and verify four distinct in-game legendary move effects in the cloud dev checkout.
**Architecture:** Existing combat owns damage/events; a new stateless projected CanvasItem drawing bridge and two independently authored art modules do not mutate gameplay.
**Tech Stack:** Godot 4 / GDScript; original procedural effects and screen texture shader; CC0 or existing move WAVs.
**Spec:** docs/superpowers/specs/2026-12-16-legendary-vfx.md

## Global Constraints
Keep latest cumulative tree and project AGENTS.md; no EXE, push, or destructive edit. Use unique document/file names and no unrelated balance edits.
## Review Focus
Dodge through impact; no decorative repeat hits; retained source theme on type; actual hit versus miss/clash; recovery elapsed on simulation not effect duration; HUD unaffected.
### Task 1: Combat bridge
- [ ] Add red/live test for intended area/one hit, type follows real rules, retaliation opportunity and exactly 600 frames, and miss/interrupt.
- [ ] Wire four move IDs/real events, matching art payload and existing targeting rules. Pass combat tests and previous five-ranged and Hyper Beam.
### Task 2: Celestial and ocean art
- [ ] Build drawing smoke for phase/angle edge cases; implement independent module and verify graphical draws.
### Task 3: Time and space art
- [ ] Build shader/geometry smoke; implement independent procedural module and bounded screen distortion with HUD above. Verify graphical draws.
### Task 4: Audio and visual delivery
- [ ] Resolve authorized project sound or licensed layers. Launch real battle, capture four real moves, verify MP4/GIF and cumulative backup.
