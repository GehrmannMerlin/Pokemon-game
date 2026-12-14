"""Import the Gen 5-style Showdown animations used by the selection screen."""
from __future__ import annotations

import json
import math
import os
import re
import shutil
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor, as_completed
from http.client import IncompleteRead
from io import BytesIO
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import Request, urlopen

from PIL import Image, ImageSequence

ROOT = Path(__file__).resolve().parents[2]
ROSTER_PLAN = ROOT / "roster_plan.json"
ATLAS_DIR = ROOT / "assets" / "ui" / "showdown" / "ani"
METADATA_PATH = ROOT / "assets" / "ui" / "showdown" / "dex_sprites.gd"
SOURCE_URL = "https://play.pokemonshowdown.com/sprites"

EXPECTED_ROSTER_SIZE = 326
EXPECTED_IMPORT_SIZE = 314
EXPECTED_JOHTO_IMPORT_SIZE = 80
RETAIN_EXISTING = {
    657, 65802, 650, 655, 723, 724, 726, 812, 815, 865, 900, 979,
}
JOHTO_ALREADY_PRESENT = {
    152, 153, 154, 155, 156, 157, 158, 159, 160, 169, 182, 186, 196, 197, 199, 208,
    212, 230, 233, 242,
}
JOHTO_IMPORT_IDS = set(range(152, 252)) - JOHTO_ALREADY_PRESENT
DEFAULT_WORKERS = 8
ATLAS_MAX_COLUMNS = 10


class RollbackError(RuntimeError):
    """Raised when staged assets could not be fully restored."""


def load_roster_entries(path: Path) -> list[dict]:
    entries = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(entries, list) or len(entries) != EXPECTED_ROSTER_SIZE:
        raise ValueError(f"Expected {EXPECTED_ROSTER_SIZE} roster entries in {path}")

    playtest_ids = [int(entry["playtest_id"]) for entry in entries]
    if len(set(playtest_ids)) != len(playtest_ids):
        raise ValueError("roster_plan.json contains duplicate playtest_id values")
    if not RETAIN_EXISTING.issubset(playtest_ids):
        raise ValueError("roster_plan.json no longer contains the full retained-entry list")

    import_entries = [entry for entry in entries if int(entry["playtest_id"]) not in RETAIN_EXISTING]
    if len(import_entries) != EXPECTED_IMPORT_SIZE:
        raise ValueError(f"Expected {EXPECTED_IMPORT_SIZE} importable entries, found {len(import_entries)}")

    for entry in import_entries:
        sprite_id = str(entry["spriteid"])
        if not re.fullmatch(r"[a-z0-9-]+", sprite_id):
            raise ValueError(f"Unsafe Showdown spriteid for {entry['playtest_id']}: {sprite_id!r}")
        if entry.get("dir", "") not in ("", "-shiny"):
            raise ValueError(f"Unexpected sprite directory suffix for {entry['playtest_id']}: {entry['dir']!r}")

    johto_entries = [entry for entry in import_entries if int(entry["id"]) in JOHTO_IMPORT_IDS]
    if len(johto_entries) != EXPECTED_JOHTO_IMPORT_SIZE:
        raise ValueError(
            f"Expected {EXPECTED_JOHTO_IMPORT_SIZE} new Johto entries, found {len(johto_entries)}"
        )
    return johto_entries


def download_gif(url: str) -> bytes:
    request = Request(url, headers={"User-Agent": "PokemonGame selection sprite importer"})
    for attempt in range(4):
        try:
            with urlopen(request, timeout=30) as response:
                payload = response.read()
            if not payload:
                raise ValueError(f"Empty GIF response from {url}")
            return payload
        except HTTPError as error:
            if error.code not in (429, 500, 502, 503, 504) or attempt == 3:
                raise
        except (IncompleteRead, URLError, TimeoutError, OSError) as error:
            if attempt == 3:
                raise RuntimeError(f"Download failed from {url} after 4 attempts: {error}") from error
        time.sleep(0.5 * (attempt + 1))
    raise RuntimeError(f"Could not download {url}")


def decode_gif(payload: bytes, source_url: str) -> tuple[list[Image.Image], list[int]]:
    frames: list[Image.Image] = []
    durations: list[int] = []
    with Image.open(BytesIO(payload)) as animation:
        if animation.format != "GIF":
            raise ValueError(f"Expected a GIF from {source_url}, received {animation.format!r}")
        canvas_size = animation.size
        for frame_number, frame in enumerate(ImageSequence.Iterator(animation)):
            rgba = frame.convert("RGBA").copy()
            if rgba.size != canvas_size:
                raise ValueError(f"Frame {frame_number} in {source_url} has an inconsistent canvas")
            raw_duration = frame.info.get("duration", animation.info.get("duration"))
            if raw_duration is None:
                raise ValueError(f"Frame {frame_number} in {source_url} has no duration")
            frames.append(rgba)
            durations.append(max(0, int(raw_duration)))

    if not frames:
        raise ValueError(f"No frames found in {source_url}")

    visible_bounds: tuple[int, int, int, int] | None = None
    for frame in frames:
        alpha_bounds = frame.getchannel("A").getbbox()
        if alpha_bounds is None:
            continue
        if visible_bounds is None:
            visible_bounds = alpha_bounds
        else:
            visible_bounds = (
                min(visible_bounds[0], alpha_bounds[0]),
                min(visible_bounds[1], alpha_bounds[1]),
                max(visible_bounds[2], alpha_bounds[2]),
                max(visible_bounds[3], alpha_bounds[3]),
            )
    if visible_bounds is None:
        raise ValueError(f"All frames are transparent in {source_url}")

    return [frame.crop(visible_bounds) for frame in frames], durations


def pack_atlas(frames: list[Image.Image], durations: list[int]) -> tuple[Image.Image, dict]:
    if not frames or len(frames) != len(durations):
        raise ValueError("Frames and durations must be non-empty and have matching lengths")

    frame_size = frames[0].size
    if any(frame.size != frame_size for frame in frames):
        raise ValueError("All cropped frames must have one consistent canvas size")

    unique_frames: list[Image.Image] = []
    indices_by_pixels: dict[bytes, int] = {}
    sequence: list[int] = []
    for frame in frames:
        pixels = frame.tobytes()
        index = indices_by_pixels.get(pixels)
        if index is None:
            index = len(unique_frames)
            indices_by_pixels[pixels] = index
            unique_frames.append(frame)
        sequence.append(index)

    columns = min(ATLAS_MAX_COLUMNS, len(unique_frames))
    rows = math.ceil(len(unique_frames) / columns)
    width, height = frame_size
    atlas = Image.new("RGBA", (columns * width, rows * height), (0, 0, 0, 0))
    for index, frame in enumerate(unique_frames):
        atlas.paste(frame, ((index % columns) * width, (index // columns) * height))

    metadata = {
        "w": width,
        "h": height,
        "cols": columns,
        "unique": len(unique_frames),
        "ms": durations,
        "seq": sequence,
    }
    return atlas, metadata


def metadata_line(playtest_id: int, metadata: dict) -> str:
    serialized = json.dumps(metadata, ensure_ascii=True, separators=(",", ":"))
    return f'\t"{playtest_id}": {serialized},'


def replace_metadata_entries(original: str, updates: dict[int, dict]) -> str:
    result = original
    for playtest_id, metadata in updates.items():
        pattern = re.compile(rf'^[ \t]*"{playtest_id}": \{{[^\n]*\}},$', re.MULTILINE)
        result, replaced = pattern.subn(metadata_line(playtest_id, metadata), result)
        if replaced > 1:
            raise ValueError(f"Expected at most one metadata row for {playtest_id}, found {replaced}")
        if replaced == 0:
            closing_brace = result.rfind("}")
            if closing_brace < 0:
                raise ValueError("Could not find the end of dex_sprites.gd data")
            result = result[:closing_brace] + metadata_line(playtest_id, metadata) + "\n" + result[closing_brace:]
    return result


def source_for(entry: dict) -> str:
    source_directory = "gen5ani-shiny" if entry.get("dir") == "-shiny" else "gen5ani"
    sprite_id = quote(str(entry["spriteid"]), safe="-")
    return f"{SOURCE_URL}/{source_directory}/{sprite_id}.gif"


def import_one(entry: dict, staging_atlas_dir: Path) -> tuple[int, dict]:
    playtest_id = int(entry["playtest_id"])
    url = source_for(entry)
    payload = download_gif(url)
    frames, durations = decode_gif(payload, url)
    atlas, metadata = pack_atlas(frames, durations)
    atlas.save(staging_atlas_dir / f"{playtest_id}.png", format="PNG", optimize=True)
    return playtest_id, metadata


def commit_staged_files(stage_root: Path, updates: dict[int, dict], metadata_text: str) -> None:
    atlas_stage = stage_root / "ani"
    backup_root = stage_root / "backup"
    backup_atlas = backup_root / "ani"
    backup_root.mkdir(parents=True)
    backup_atlas.mkdir()

    metadata_stage = stage_root / "dex_sprites.gd"
    metadata_stage.write_text(metadata_text, encoding="utf-8", newline="\n")

    existing_atlases: set[int] = set()
    for playtest_id in updates:
        original_atlas = ATLAS_DIR / f"{playtest_id}.png"
        if original_atlas.exists():
            existing_atlases.add(playtest_id)
            shutil.copy2(original_atlas, backup_atlas / original_atlas.name)
    shutil.copy2(METADATA_PATH, backup_root / METADATA_PATH.name)

    replaced_paths: list[Path] = []
    try:
        for playtest_id in updates:
            destination = ATLAS_DIR / f"{playtest_id}.png"
            replaced_paths.append(destination)
            os.replace(atlas_stage / destination.name, destination)
        replaced_paths.append(METADATA_PATH)
        os.replace(metadata_stage, METADATA_PATH)
    except BaseException as original_error:
        rollback_errors: list[str] = []
        for destination in reversed(replaced_paths):
            try:
                if destination == METADATA_PATH:
                    os.replace(backup_root / METADATA_PATH.name, destination)
                elif int(destination.stem) in existing_atlases:
                    os.replace(backup_atlas / destination.name, destination)
                elif destination.exists():
                    destination.unlink()
            except BaseException as rollback_error:
                rollback_errors.append(f"{destination}: {rollback_error}")
        if rollback_errors:
            details = "; ".join(rollback_errors)
            raise RollbackError(
                f"Rollback incomplete; recover remaining originals from {backup_root}. {details}"
            ) from original_error
        raise


def main() -> None:
    entries = load_roster_entries(ROSTER_PLAN)
    metadata_before = METADATA_PATH.read_text(encoding="utf-8")
    metadata_ids = {int(value) for value in re.findall(r'^\s*"(\d+)":', metadata_before, re.MULTILINE)}
    pending_entries = []
    for entry in entries:
        playtest_id = int(entry["playtest_id"])
        atlas_exists = (ATLAS_DIR / f"{playtest_id}.png").exists()
        metadata_exists = playtest_id in metadata_ids
        if atlas_exists and metadata_exists:
            continue
        if atlas_exists and not metadata_exists:
            raise ValueError(f"Refusing to overwrite existing atlas {playtest_id} with missing metadata")
        pending_entries.append(entry)

    imported_metadata: dict[int, dict] = {}

    stage_root = Path(tempfile.mkdtemp(prefix=".showdown-selection-sprites-", dir=ROOT))
    preserve_stage = False
    try:
        staging_atlas_dir = stage_root / "ani"
        staging_atlas_dir.mkdir()

        with ThreadPoolExecutor(max_workers=DEFAULT_WORKERS) as executor:
            futures = [executor.submit(import_one, entry, staging_atlas_dir) for entry in pending_entries]
            for future in as_completed(futures):
                playtest_id, metadata = future.result()
                imported_metadata[playtest_id] = metadata

        if set(imported_metadata) != {int(entry["playtest_id"]) for entry in pending_entries}:
            raise ValueError("Imported atlas IDs do not match the missing Johto assets")

        metadata_after = replace_metadata_entries(metadata_before, imported_metadata)
        commit_staged_files(stage_root, imported_metadata, metadata_after)
    except RollbackError:
        preserve_stage = True
        raise
    finally:
        if not preserve_stage:
            shutil.rmtree(stage_root, ignore_errors=True)

    print(f"Imported {len(imported_metadata)} missing Johto Gen 5-style animations.")
    print(f"Retained {len(RETAIN_EXISTING)} existing animations without a Gen 5 animation source.")
    print("Updated only new Johto atlas timing metadata; the selection layout was not changed.")


if __name__ == "__main__":
    main()
