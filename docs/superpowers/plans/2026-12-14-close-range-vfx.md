# Close-range VFX Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add contextual Poison Jab, Aqua Tail, and Bulldoze VFX without changing combat.

**Architecture:** Three procedural screen-space artists with phase-driven geometry. A shared close-range adapter projects world anchors and sends keyed, time-bounded events from the existing combat callbacks.

**Tech Stack:** Godot 4 / GDScript / existing Gen 7 audio assets.

**Spec:** docs/superpowers/specs/2026-12-14-close-range-vfx-design.md

- [x] Run a battle test first for cast, hit, miss, actual poison/speed drop, max debuff and grounded range.
- [x] Independently implement the three geometry renderers and their local checks.
- [x] Wire cast/windup poses in existing presentation paths, damage effects only on actual target HP loss, and marker effects only after successful resolution.
- [x] Verify the normal audio mapping and avoid doubling shared hit sound.
- [x] Rerun battle and visual geometry tests, check representative previews, and package the changed source.
