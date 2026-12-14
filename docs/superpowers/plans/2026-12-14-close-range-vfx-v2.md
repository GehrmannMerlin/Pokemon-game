# Tracking and Ground Coverage Revision Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add same-target chase behavior to Poison Jab and Aqua Tail; make Bulldoze cover at least 25% of the playable court.

**Architecture:** Reuse existing same-target charge, impact, and voice lifecycle. Define one Bulldoze area helper for targeting, warning, and contact; clip its shape to the playable rectangle.

**Tech Stack:** Godot 4.7.2 / GDScript.

**Spec:** docs/superpowers/specs/2026-12-14-close-range-vfx-v2-design.md

- [x] Add initially failing chase/coverage cases.
- [x] Implement chase with direction-aware wakes and unique confirmed hits.
- [x] Implement and integrate precise Bulldoze coverage, AI checks and projected area.
- [x] Run rendering callbacks, gameplay and asset sound regression.
- [x] Package verified source delta and battle replay.
