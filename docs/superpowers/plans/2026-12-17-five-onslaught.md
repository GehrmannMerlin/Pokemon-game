# Five Onslaught VFX Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox syntax for tracking.

**Goal:** Connect five distinguishable, reproducible new battle effects and real-time mechanics to the cloud playtest.
**Architecture:** Existing move data and battle actor physics own results. The native art renderer receives positions and confirmed events; sounds use a small dedicated module. Batch tests use the real battle scene with gameplay conditions and a deterministic graphical replay.
**Tech Stack:** Godot 4.8 / GDScript, transparent PNG or procedural geometry, CC0 or original WAV, ffmpeg.
**Spec:** docs/superpowers/specs/2026-12-17-five-onslaught-design.md

## Global Constraints
- Build from the exact current cumulatively restored work, leave unrelated work intact; no commit, export, or push for this request.
- Secondary indicators only reflect genuine status and critical receipts. Existing protections, switching, heights, accuracy, one PP per cast and Skill Link remain authoritative.
- New visual events are bounded, expire, clear on setup and do not render pending projectiles.

## Review Focus
- Long diagonal paths, elevation, and dodges: verify collision aligns with the drawn trajectory.
- KO or replacement during a sequence: stable target identity, no attacks on replacements, no false confirmed markers.
- Replayed phase or inherited baseline: no duplicate legacy audio/generic projectiles; earlier tests remain green.
- Tri Attack's three visual lobes never create more than one damage receipt.
- Rock Blast successive real hits, including Skill Link and early termination, each have their own impact.

- [x] Add regression tests for the shared event queue, individual move logic and art key frames; capture initial failure.
- [x] Generate deterministic visual assets; integrate the new screen-space renderer and bound live state.
- [x] Implement the ranged and ground/melee move semantics using existing real-time shared logic; add narrowly scoped audio overrides and test.
- [x] Produce representative real battle captures; verify identity, hit timing, status, recordings and cumulative restore.
