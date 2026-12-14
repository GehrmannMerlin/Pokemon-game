"""Import 40x30 list icons from the Pokémon Showdown icon sheet for new Johto entries."""
from __future__ import annotations

import json
from io import BytesIO
from pathlib import Path
from urllib.request import Request, urlopen

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PLAN = ROOT / "roster_plan.json"
ICON_DIR = ROOT / "assets" / "ui" / "showdown" / "icon"
SHEET_URL = "https://play.pokemonshowdown.com/sprites/pokemonicons-sheet.png"
JOHTO_ALREADY_PRESENT = {
    152, 153, 154, 155, 156, 157, 158, 159, 160, 169, 182, 186, 196, 197, 199, 208,
    212, 230, 233, 242,
}
EXPECTED_NEW = 80
ICON_WIDTH, ICON_HEIGHT, COLUMNS = 40, 30, 12


def download_sheet() -> Image.Image:
    request = Request(SHEET_URL, headers={"User-Agent": "PokemonGame selection icon importer"})
    with urlopen(request, timeout=30) as response:
        payload = response.read()
    image = Image.open(BytesIO(payload)).convert("RGBA")
    if image.width % ICON_WIDTH or image.height % ICON_HEIGHT:
        raise ValueError(f"Unexpected icon sheet dimensions: {image.size}")
    return image


def main() -> None:
    entries = json.loads(PLAN.read_text(encoding="utf-8"))
    johto = [entry for entry in entries if 152 <= int(entry["id"]) <= 251
             and int(entry["id"]) not in JOHTO_ALREADY_PRESENT]
    if len(johto) != EXPECTED_NEW:
        raise ValueError(f"Expected {EXPECTED_NEW} new Johto entries in roster_plan.json, found {len(johto)}")

    sheet = download_sheet()
    available = sheet.width // ICON_WIDTH * (sheet.height // ICON_HEIGHT)
    ICON_DIR.mkdir(parents=True, exist_ok=True)
    imported = 0
    retained = 0
    for entry in johto:
        dex = int(entry["id"])
        destination = ICON_DIR / f"{int(entry['playtest_id'])}.png"
        if destination.exists():
            retained += 1
            continue
        if dex >= available:
            raise ValueError(f"Icon index {dex} is outside the Showdown sheet")
        row, column = divmod(dex, COLUMNS)
        crop = sheet.crop((column * ICON_WIDTH, row * ICON_HEIGHT,
                           (column + 1) * ICON_WIDTH, (row + 1) * ICON_HEIGHT))
        crop.save(destination, format="PNG", optimize=True)
        imported += 1
    print(f"Imported {imported} missing Johto icons; kept {retained} already-present files.")


if __name__ == "__main__":
    main()
