#!/usr/bin/env python3
"""Validate staged Project Overdrive GLB assets and write an auditable inventory."""

from __future__ import annotations

import hashlib
import json
import struct
import sys
from pathlib import Path

ROOT = Path("asset_source_library")
ATTR = ROOT / "attribution"
MIN_GLB_BYTES = 20


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def validate_glb(path: Path) -> dict:
    size = path.stat().st_size
    if size < MIN_GLB_BYTES:
        raise ValueError(f"too small to be a valid GLB ({size} bytes)")
    with path.open("rb") as stream:
        header = stream.read(12)
    magic, version, declared_length = struct.unpack("<4sII", header)
    if magic != b"glTF":
        raise ValueError("missing glTF binary signature")
    if version != 2:
        raise ValueError(f"unsupported GLB version {version}; expected 2")
    if declared_length != size:
        raise ValueError(
            f"header declares {declared_length} bytes but file contains {size}"
        )
    return {
        "path": path.as_posix(),
        "bytes": size,
        "sha256": sha256_file(path),
        "glb_version": version,
    }


def main() -> int:
    if not ROOT.is_dir():
        print(f"ERROR: {ROOT} does not exist", file=sys.stderr)
        return 2

    files = sorted(path for path in ROOT.rglob("*") if path.is_file() and path.suffix.lower() == ".glb")
    if not files:
        print("ERROR: no GLB assets found", file=sys.stderr)
        return 2

    inventory = []
    failures = []
    for path in files:
        try:
            inventory.append(validate_glb(path))
        except (OSError, ValueError, struct.error) as exc:
            failures.append({"path": path.as_posix(), "error": str(exc)})

    attribution_files = sorted(
        path for path in ATTR.rglob("*") if path.is_file()
    ) if ATTR.exists() else []
    attribution_text = "\n".join(
        path.read_text(encoding="utf-8", errors="replace")
        for path in attribution_files
        if path.suffix.lower() in {".md", ".txt"}
    ).lower()

    missing_source_notes = []
    vinish_root = ROOT / "vinish"
    for path in files:
        try:
            path.relative_to(vinish_root)
        except ValueError:
            continue
        pack_root = next(
            (parent for parent in path.parents if (parent / "SOURCE.txt").exists()),
            None,
        )
        if pack_root is None:
            missing_source_notes.append((path.parent / "SOURCE.txt").as_posix())

    report = {
        "asset_root": ROOT.as_posix(),
        "glb_count": len(files),
        "valid_glb_count": len(inventory),
        "invalid_glb_count": len(failures),
        "total_bytes": sum(item["bytes"] for item in inventory),
        "attribution_files": [path.as_posix() for path in attribution_files],
        "missing_vinish_source_notes": sorted(set(missing_source_notes)),
        "assets": inventory,
        "failures": failures,
    }
    ATTR.mkdir(parents=True, exist_ok=True)
    (ATTR / "asset_inventory.json").write_text(
        json.dumps(report, indent=2) + "\n", encoding="utf-8"
    )
    (ATTR / "asset_inventory.txt").write_text(
        "\n".join(
            f'{item["path"]}\t{item["bytes"]}\t{item["sha256"]}'
            for item in inventory
        ) + "\n",
        encoding="utf-8",
    )

    print(
        f'Validated {len(inventory)}/{len(files)} GLBs; '
        f'{report["total_bytes"]} bytes total.'
    )
    if missing_source_notes:
        print("WARNING: missing Vinish source notes:")
        for note in sorted(set(missing_source_notes)):
            print(f"  {note}")
    if failures:
        for failure in failures:
            print(f'INVALID: {failure["path"]}: {failure["error"]}')
        return 1
    print("GLB integrity checks passed. Review per-source license files before runtime use.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
