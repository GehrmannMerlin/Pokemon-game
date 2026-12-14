# Six Move Reach and VFX Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Five Leaf Blade-style homing rushes and one physical ranged Psycho Cut.

**Architecture:** Independently rendered projected art modules join the shared directional-rush, close attack and ranged volley presentation adapters. The existing battle engine holds all movement, targeting, status, and damage logic.

**Tech Stack:** Godot 4.7.2 / GDScript / project Gen 7 audio.

**Spec:** docs/superpowers/specs/2026-12-14-six-move-reach-design.md

- [x] Write gameplay and art RED tests.
- [x] Implement separate shadow/poison, water/head, and Flail artists; integrate five rushes.
- [x] Implement and integrate the Psycho Cut soft-lock blade.
- [x] Verify long-range and close motion, Shift/height/target loss, status/crit/HP effects, original audio, clashes, and live drawing.
- [x] Package the exact source delta and render the gameplay-data replay.
