"""Fetch credited, standard-form PMD SpriteCollab animation inputs for #0252–0493."""
from __future__ import annotations

import concurrent.futures
import json
import re
import shutil
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "美术资源归档" / "SpriteCollab第三第四世代" / "sprite"
API = "https://spriteserver.pmdcollab.org/graphql"
ROLES = {
    "idle": ("Idle", "DeepBreath", "LookUp", "Nod", "Walk"), "walk": ("Walk", "Attack", "Hop"),
    "hop": ("Hop", "LeapForth", "Walk", "Rotate"),
    "hurt": ("Hurt", "Pain", "Cringe", "Idle", "Walk", "Attack", "Hop"),
    "down": ("Faint", "Sleep", "Hurt", "Idle", "Walk"),
    "dash": ("Charge", "QuickStrike", "Attack", "Strike", "Swing", "Walk"),
    "dodge": ("Rotate", "Twirl", "Hop", "Walk"), "clash": ("Double", "SpAttack", "Shoot", "Attack", "Walk"),
    "melee": ("Attack", "Strike", "Swing", "Walk"), "swing": ("Slice", "Swing", "Strike", "Attack", "Walk"),
    "kick": ("Kick", "Strike", "Attack", "Swing", "Walk"),
    "ranged": ("Shoot", "SpAttack", "Emit", "Ricochet", "Strike", "Attack", "Swing", "Walk"),
    "special": ("SpAttack", "Shoot", "Emit", "Ricochet", "Strike", "Attack", "Swing", "Walk"),
    "ground": ("Rumble", "Slam", "SpAttack", "Strike", "Attack", "Swing", "Walk"),
}
EXTRA_ACTIONS = ("DeepBreath", "LookUp", "Nod", "Pain", "Cringe", "QuickStrike")


def request(url: str, payload: bytes | None = None, content_type: str | None = None) -> bytes:
    headers = {"User-Agent": "PokemonGame noncommercial sprite importer"}
    if content_type:
        headers["Content-Type"] = content_type
    req = urllib.request.Request(url, data=payload, headers=headers)
    for attempt in range(5):
        try:
            with urllib.request.urlopen(req, timeout=45) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            if error.code not in (429, 500, 502, 503, 504) or attempt == 4:
                raise
        except (urllib.error.URLError, TimeoutError, OSError):
            if attempt == 4:
                raise
        time.sleep(0.5 * (attempt + 1))
    raise RuntimeError(url)


def get_entries() -> list[dict]:
    ids = list(range(252, 494))
    query = """query Gen34 {
      monster(filter: [%s]) {
        id name rawId
        forms {
          path name fullName
          sprites {
            required animDataXml
            actions { ... on Sprite { action animUrl shadowsUrl } ... on CopyOf { action copyOf } }
            creditPrimary { name contact }
            creditSecondary { name contact }
          }
          portraits {
            emotions { emotion url }
            creditPrimary { name contact }
            creditSecondary { name contact }
          }
        }
      }
    }""" % ",".join(map(str, ids))
    result = json.loads(request(API, json.dumps({"query": query}).encode(), "application/json"))
    return result["data"]["monster"]


def chosen_actions(form: dict, dex: int) -> tuple[str, ...]:
    actions = {item["action"]: item for item in (form["sprites"].get("actions") or []) if "action" in item}
    xml_data = request(form["sprites"]["animDataXml"])
    root = ET.fromstring(xml_data)
    manifest = {node.findtext("Name"): node for node in root.findall("./Anims/Anim")}
    selected: list[str] = []
    for options in [*ROLES.values(), ("Fly", "Hover", "Float", "Hop")]:
        for name in options:
            if name not in manifest:
                continue
            current = name
            seen = set()
            while current in manifest and (alias := manifest[current].findtext("CopyOf")):
                if alias in seen:
                    raise ValueError(f"#{dex:04d}: animation alias loop at {alias}")
                seen.add(alias)
                current = alias
            if current not in selected:
                selected.append(current)
            break
    for name in EXTRA_ACTIONS:
        if name not in manifest:
            continue
        current = name
        seen = set()
        while current in manifest and (alias := manifest[current].findtext("CopyOf")):
            if current in seen:
                raise ValueError(f"#{dex:04d}: animation alias loop at {current}")
            seen.add(current)
            current = alias
        if current not in selected:
            selected.append(current)
    return tuple(selected)


def fetch_species(monster: dict) -> tuple[int, int, list[str]]:
    dex = int(monster["id"])
    forms = monster.get("forms") or []
    form = next((item for item in forms if item.get("path", "") == ""), forms[0] if forms else None)
    if not form or not form.get("sprites", {}).get("required"):
        return dex, 0, ["missing standard-form PMD sprites"]
    sprite = form["sprites"]
    folder = DEST / f"{dex:04d}"
    folder.mkdir(parents=True, exist_ok=True)
    issues: list[str] = []
    try:
        manifest = request(sprite["animDataXml"])
        (folder / "AnimData.xml").write_bytes(manifest)
        names = chosen_actions(form, dex)
        lookup = {item.get("action"): item for item in (sprite.get("actions") or []) if item.get("action")}
        downloaded = 0
        for action in names:
            metadata = lookup.get(action)
            if metadata is None:
                issues.append(f"{action}: missing action URLs")
                continue
            for suffix, key in (("Anim", "animUrl"), ("Shadow", "shadowsUrl")):
                url = metadata.get(key)
                if not url:
                    issues.append(f"{action}: missing {key}")
                    continue
                out = folder / f"{action}-{suffix}.png"
                if not out.exists():
                    out.write_bytes(request(url))
                downloaded += 1
        portrait_set = next((p for p in (form.get("portraits", {}).get("emotions") or [])
                             if p.get("emotion", "").lower() == "normal"), None)
        if portrait_set and portrait_set.get("url"):
            out = folder / "portrait.png"
            if not out.exists():
                out.write_bytes(request(portrait_set["url"]))
        else:
            issues.append("missing normal portrait")
        credits = {
            "pokedex": dex,
            "name": monster.get("name"),
            "form": form.get("fullName", form.get("name")),
            "sprites": {"source": "PMD Sprite Repository", "url": f"https://sprites.pmdcollab.org/#/{dex:04d}",
                        "anim_data": sprite.get("animDataXml"),
                        "credit_primary": sprite.get("creditPrimary"), "credit_secondary": sprite.get("creditSecondary")},
            "portrait": {"source": "PMD Sprite Repository",
                         "credit_primary": form.get("portraits", {}).get("creditPrimary"),
                         "credit_secondary": form.get("portraits", {}).get("creditSecondary")},
            "license": "CC BY-NC 4.0 for custom community material; retain upstream attribution. Official Chunsoft assets remain subject to their original rights.",
            "actions": list(names),
        }
        (folder / "credits.json").write_text(json.dumps(credits, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        return dex, downloaded, issues
    except Exception as error:
        issues.append(f"fetch failed: {type(error).__name__}: {error}")
        return dex, 0, issues


def main() -> None:
    entries = get_entries()
    expected = set(range(252, 494))
    if {int(item["id"]) for item in entries} != expected:
        raise ValueError("SpriteCollab did not return the full requested #0252–0493 range")
    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=10) as executor:
        futures = [executor.submit(fetch_species, item) for item in entries]
        for future in concurrent.futures.as_completed(futures):
            dex, count, issues = future.result()
            results.append({"id": dex, "files": count, "issues": issues})
            print(f"#{dex:04d}: {count} image files" + (f"; {len(issues)} notes" if issues else ""), flush=True)
    report = {"source": "https://sprites.pmdcollab.org/", "api": API,
              "range": [252, 493], "species": sorted(results, key=lambda row: row["id"])}
    DEST.parent.mkdir(parents=True, exist_ok=True)
    (DEST.parent / "import_report.json").write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    credits_path = ROOT / "assets" / "pokemon" / "spritecollab-credits.txt"
    credit_text = credits_path.read_text(encoding="utf-8") if credits_path.exists() else "PMD Sprite Repository\nhttps://sprites.pmdcollab.org/\nhttps://github.com/PMDCollab/SpriteCollab\n\n"
    credited_ids = {int(value) for value in re.findall(r"(?m)^(\d{4})\s", credit_text)}
    for dex in range(252, 494):
        credit_file = DEST / f"{dex:04d}" / "credits.json"
        if dex in credited_ids or not credit_file.exists():
            continue
        info = json.loads(credit_file.read_text(encoding="utf-8"))
        def names(value) -> str:
            if isinstance(value, list):
                return ", ".join(filter(None, (names(item) for item in value)))
            if isinstance(value, dict):
                return str(value.get("name") or "")
            return ""
        sprite_authors = ", ".join(filter(None, [names(info["sprites"].get("credit_primary")), names(info["sprites"].get("credit_secondary"))])) or "not listed"
        portrait_authors = ", ".join(filter(None, [names(info["portrait"].get("credit_primary")), names(info["portrait"].get("credit_secondary"))])) or "not listed"
        credit_text += f"{dex:04d}  Sprites: {sprite_authors}  Portrait: {portrait_authors}\n"
    credits_path.write_text(credit_text, encoding="utf-8", newline="\n")
    source_license = ROOT / "美术资源归档" / "SpriteCollab御三家" / "LICENSE.md"
    if source_license.exists() and not (DEST.parent / "LICENSE.md").exists():
        shutil.copy2(source_license, DEST.parent / "LICENSE.md")
    failed = [item for item in results if any(note.startswith("fetch failed:") for note in item["issues"])]
    print(f"Fetched inputs for {len(results) - len(failed)}/{len(results)} species; see import_report.json for any missing details.")
    if failed:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
