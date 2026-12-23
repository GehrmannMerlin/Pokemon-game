"""Build the species gender table from PokeAPI's pokemon_species.csv snapshot.

Source (cached under .godot/gen34_source_cache, matching battle_learnsets.json):
  https://github.com/PokeAPI/pokeapi/tree/master/data/v2/csv

gender_rate is expressed in eighths of female Pokémon: -1 means genderless,
0 means always male, 8 means always female. All 1025 species are written so a
later roster addition does not silently fall back to an unknown ratio.
"""
from __future__ import annotations

import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CACHE = ROOT / ".godot" / "gen34_source_cache"
OUT = ROOT / "assets" / "pokemon" / "data" / "species_gender.json"
DATA_REVISION = "pokeapi-csv-cache-2026-12-14"
SOURCE_URL = "https://github.com/PokeAPI/pokeapi/blob/master/data/v2/csv/pokemon_species.csv"


def main() -> None:
    source = CACHE / "pokemon_species.csv"
    if not source.exists():
        raise SystemExit(f"missing PokeAPI cache: {source}")
    rates: dict[str, int] = {}
    with source.open("r", encoding="utf-8", newline="") as handle:
        for row in csv.DictReader(handle):
            species_id = int(row["id"])
            rate = int(row["gender_rate"])
            if rate < -1 or rate > 8:
                raise SystemExit(f"invalid gender_rate for species {species_id}: {rate}")
            rates[str(species_id)] = rate
    if len(rates) != 1025:
        raise SystemExit(f"expected 1025 species rows, got {len(rates)}")
    document = {
        "schema_version": 1,
        "data_revision": DATA_REVISION,
        "source": {
            "dataset": "PokeAPI pokemon_species.csv",
            "url": SOURCE_URL,
            "field": "gender_rate",
            "meaning": "雌性八分比；-1 无性别，0 仅雄性，8 仅雌性，1–7 为雌性概率 n/8",
        },
        "species_count": len(rates),
        "gender_rate_by_species": rates,
    }
    OUT.write_text(json.dumps(document, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {OUT.relative_to(ROOT)}: {len(rates)} species, revision {DATA_REVISION}")


if __name__ == "__main__":
    main()
