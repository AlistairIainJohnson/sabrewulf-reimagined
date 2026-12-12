#!/usr/bin/env python3
"""Validate schemas and data JSON files for Sabre Wulf Reimagined."""

from __future__ import annotations

import json
import pathlib
import sys
import jsonschema

ROOT = pathlib.Path(__file__).resolve().parents[1]
SCHEMAS_DIR = ROOT / "schemas"
DATA_DIR = ROOT / "data"


def main() -> int:
    schema_files = sorted(SCHEMAS_DIR.glob("*.schema.json"))
    if not schema_files:
        print("[OK] No schemas yet (Phase 0 scaffold).")
        return 0
    for schema_path in schema_files:
        name = schema_path.name.replace(".schema.json", "")
        data_path = DATA_DIR / f"{name}.json"
        if not data_path.exists():
            print(f"[WARN] Missing data file for schema: {data_path}")
            continue
        schema = json.loads(schema_path.read_text(encoding="utf-8"))
        data = json.loads(data_path.read_text(encoding="utf-8"))
        jsonschema.validate(instance=data, schema=schema)
        print(f"[OK] {data_path.name} validated against {schema_path.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
