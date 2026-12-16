"""Import entry cries from the Pokémon Showdown public cry directory."""
from __future__ import annotations

import json
import time
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[2]
PLAN = ROOT / "roster_plan.json"
CRY_DIR = ROOT / "assets" / "audio" / "cries"
SOURCE_URL = "https://play.pokemonshowdown.com/audio/cries"


def download(url: str) -> bytes:
    request = Request(url, headers={"User-Agent": "PokemonGame entry cry importer"})
    for attempt in range(4):
        try:
            with urlopen(request, timeout=30) as response:
                payload = response.read()
            if len(payload) < 512 or not (payload.startswith(b"ID3") or payload[0] == 0xFF):
                raise ValueError(f"Response from {url} does not look like an MP3")
            return payload
        except HTTPError as error:
            if error.code not in (429, 500, 502, 503, 504) or attempt == 3:
                raise
        except (URLError, TimeoutError, OSError) as error:
            if attempt == 3:
                raise RuntimeError(f"Could not download {url}: {error}") from error
        time.sleep(0.5 * (attempt + 1))
    raise RuntimeError(f"Could not download {url}")


def main() -> None:
    entries = json.loads(PLAN.read_text(encoding="utf-8"))
    targets = [entry for entry in entries if 252 <= int(entry["id"]) <= 493]

    CRY_DIR.mkdir(parents=True, exist_ok=True)
    imported = 0
    retained = 0
    for entry in targets:
        dex = int(entry["id"])
        slug = str(entry["spriteid"])
        if not slug or any(char not in "abcdefghijklmnopqrstuvwxyz0123456789-" for char in slug):
            raise ValueError(f"Unsafe Showdown cry slug for #{dex}: {slug!r}")
        destination = CRY_DIR / f"{dex:04d}.mp3"
        if destination.exists():
            retained += 1
            continue
        payload = download(f"{SOURCE_URL}/{slug}.mp3")
        temporary = destination.with_suffix(".mp3.part")
        temporary.write_bytes(payload)
        temporary.replace(destination)
        imported += 1
    print(f"Imported {imported} missing Hoenn/Sinnoh cries; kept {retained} already-present files.")


if __name__ == "__main__":
    main()
