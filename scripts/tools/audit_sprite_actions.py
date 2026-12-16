"""Audit every generated SpriteCollab role atlas for missing directions and motion.

Usage:
    python scripts/tools/audit_sprite_actions.py
    python scripts/tools/audit_sprite_actions.py --json .godot/sprite_action_audit.json

The importer writes one 128-pixel-wide cell per animation frame and eight
direction rows per role atlas. A row whose cells are all identical looks frozen
in battle, so this audit fails if any row has fewer than two distinct frames.
"""
from __future__ import annotations

import argparse
import collections
import json
import pathlib
import re
import sys

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
DATA = ROOT / "assets" / "pokemon" / "data"
SPRITES = ROOT / "assets" / "pokemon" / "sprites"
CELL = 128
ROWS = 8
MODULES = {
    "starters": "starter_animations.gd",
    "kanto": "kanto_animations.gd",
    "evolutions": "evolution_animations.gd",
    "johto": "johto_animations.gd",
    "hoenn": "hoenn_animations.gd",
    "sinnoh": "sinnoh_animations.gd",
}
REQUIRED_ROLES = (
    "idle", "walk", "hop", "hurt", "down", "dash", "dodge", "clash",
    "melee", "swing", "kick", "ranged", "special", "ground",
)
ENTRY_RE = re.compile(r'\t"(\d{4}(?:-ash)?)": \{\n(.*?)\n\t\},', re.S)
ROLE_RE = re.compile(r'"([a-z]+)": \["([^"]+)",\s*(\d+),\s*\[([^\]]*)\]\]')


def parse_module(path: pathlib.Path) -> dict[str, dict[str, tuple[str, int, list[int]]]]:
    text = path.read_text(encoding="utf-8")
    body = text.split("const CLIPS := {", 1)[1].split("\n}", 1)[0]
    entries: dict[str, dict[str, tuple[str, int, list[int]]]] = {}
    for stem, block in ENTRY_RE.findall(body):
        roles: dict[str, tuple[str, int, list[int]]] = {}
        for role, atlas, hit, raw_durations in ROLE_RE.findall(block):
            durations = [int(value.strip()) for value in raw_durations.split(",") if value.strip()]
            roles[role] = (atlas, int(hit), durations)
        entries[stem] = roles
    return entries


def audit_atlas(image: Image.Image, durations: list[int], hit: int) -> dict:
    result = {
        "size": list(image.size),
        "columns": image.width // CELL,
        "rows": image.height // CELL,
        "static_rows": [],
        "blank_rows": [],
        "row_motion": [],
        "issues": [],
    }
    if image.width % CELL or image.height != ROWS * CELL:
        result["issues"].append(f"unexpected atlas size {image.size[0]}x{image.size[1]}")
        return result
    columns = result["columns"]
    if columns != len(durations):
        result["issues"].append(f"atlas has {columns} columns but metadata lists {len(durations)} frames")
    if not durations or any(duration <= 0 for duration in durations):
        result["issues"].append("frame durations must be positive")
    if not 0 <= hit < max(1, len(durations)):
        result["issues"].append(f"hit frame {hit} is outside {len(durations)} frames")
    for row in range(ROWS):
        signatures = []
        opaque_rows = 0
        for column in range(columns):
            cell = image.crop((column * CELL, row * CELL, (column + 1) * CELL, (row + 1) * CELL))
            signatures.append(cell.tobytes())
            if cell.getbbox() is not None:
                opaque_rows += 1
        distinct = len(set(signatures))
        if distinct <= 1:
            result["static_rows"].append(row)
        if opaque_rows == 0:
            result["blank_rows"].append(row)
        result["row_motion"].append(distinct)
    return result


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", type=pathlib.Path, help="write the complete JSON report")
    args = parser.parse_args()

    species = 0
    role_clips = 0
    static: list[dict] = []
    issues: list[str] = []
    action_counts: dict[str, collections.Counter] = collections.defaultdict(collections.Counter)
    motion_histogram: collections.Counter = collections.Counter()
    for group, module_name in MODULES.items():
        module_path = DATA / module_name
        if not module_path.is_file():
            issues.append(f"{module_name}: missing animation module")
            continue
        entries = parse_module(module_path)
        for stem, roles in entries.items():
            species += 1
            missing_roles = [role for role in REQUIRED_ROLES if role not in roles]
            if missing_roles:
                issues.append(f"{group}/{stem}: missing roles {', '.join(missing_roles)}")
            for role, (atlas, hit, durations) in roles.items():
                action_counts[role][atlas] += 1
                role_clips += 1
                path = SPRITES / group / stem / f"{atlas}.png"
                if not path.is_file():
                    issues.append(f"{group}/{stem}/{role}: missing {atlas}.png")
                    continue
                with Image.open(path) as raw:
                    image = raw.convert("RGBA")
                result = audit_atlas(image, durations, hit)
                motion_histogram[sum(count > 1 for count in result["row_motion"])] += 1
                for issue in result["issues"]:
                    issues.append(f"{group}/{stem}/{role}: {issue}")
                if result["static_rows"]:
                    static.append({
                        "group": group,
                        "stem": stem,
                        "role": role,
                        "atlas": atlas,
                        "static_rows": result["static_rows"],
                        "static_directions": len(result["static_rows"]),
                    })

    report = {
        "species": species,
        "role_clips": role_clips,
        "motion_coverage_histogram": dict(sorted(motion_histogram.items())),
        "static_clips": len(static),
        "static_clips_detail": static,
        "issues": issues,
        "role_action_counts": {
            role: dict(counter.most_common()) for role, counter in sorted(action_counts.items())
        },
    }
    if args.json:
        args.json.parent.mkdir(parents=True, exist_ok=True)
        args.json.write_text(json.dumps(report, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"species={species} role_clips={role_clips} coverage={report['motion_coverage_histogram']}")
    print(f"static_clips={len(static)} issues={len(issues)}")
    for item in static[:30]:
        print(f"  static: {item['group']}/{item['stem']}/{item['role']} ({item['atlas']}) rows={item['static_rows']}")
    for issue in issues[:30]:
        print(f"  issue: {issue}")
    if len(static) > 30 or len(issues) > 30:
        print("  ... see --json report for the full list")
    return 1 if static or issues else 0


if __name__ == "__main__":
    sys.exit(main())
