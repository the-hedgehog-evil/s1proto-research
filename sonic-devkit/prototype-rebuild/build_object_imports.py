#!/usr/bin/env python3
"""Build the forward Sonic 1/Sonic 2 object-placement import package.

Sonic 1 and Sonic 2 both store normal-level placements as six-byte records,
but their object pointer tables and object implementations are not the same.
This tool keeps the Sonic 1 streams byte-for-byte as reference inputs and
translates Sonic 2 records to handlers that exist in the prototype.  An
unsupported Sonic 2 object becomes an explicit invisible-solid placeholder;
that is safer than dispatching an unknown ID and is recorded in the manifest.
"""

from __future__ import annotations

import hashlib
import json
from collections import Counter
from pathlib import Path


ROOT = Path(__file__).resolve().parent
S1 = ROOT.parent / "REDACTED_LOCAL_PATH"
S2 = ROOT.parent / "REDACTED_LOCAL_PATH"
OUT = ROOT / "REDACTED_LOCAL_PATH"
RECORD_SIZE = 6
TERMINATOR = b"\xFF\xFF\x00\x00\x00\x00"

# These IDs have the same placement-level behavior in the prototype's S1
# object table. Their graphics can still differ by zone, so this is an ABI
# import, not a claim that S2 art/mappings are identical.
SHARED_IDS = {
    0x25: "ring",
    0x26: "monitor",
    0x27: "explosion",
    0x28: "animal",
    0x29: "points",
    0x36: "spikes",
    0x38: "shield",
    0x41: "spring",
}

# Explicit translations where the S2 object has a safe S1 counterpart but a
# different numeric ID or a different subtype contract.
TRANSLATIONS = {
    0x2D: (0x71, "one_way_barrier_to_invisible_barrier"),
    0x44: (0x47, "round_bumper_to_bumper"),
    0x47: (0x32, "button_to_button"),
}

# The prototype has a known safe solid-object handler at $71.  Unsupported
# objects are retained spatially and visibly classified in the manifest, but
# do not run a foreign S2 routine or pointer.
PLACEHOLDER_ID = 0x71

S1_REFERENCE_STREAMS = (
    "ghz1.bin", "ghz2.bin", "ghz3 (REV01).bin",
    "lz1 (REV01).bin", "lz2.bin", "lz3 (REV01).bin",
    "mz1 (REV01).bin", "mz2.bin", "mz3.bin",
    "slz1.bin", "slz2.bin", "slz3.bin",
    "syz1.bin", "syz2.bin", "syz3 (REV01).bin",
    "sbz1 (REV01).bin", "sbz2.bin", "sbz3.bin", "fz.bin",
)


def sha1(data: bytes) -> str:
    return hashlib.sha1(data).hexdigest()


def records(data: bytes, source: Path, require_terminator: bool) -> list[bytearray]:
    if len(data) % RECORD_SIZE:
        raise ValueError(f"{source}: length is not a multiple of 6")
    has_terminator = bool(data) and data[-RECORD_SIZE:] == TERMINATOR
    if require_terminator and not has_terminator:
        raise ValueError(f"{source}: missing six-byte object terminator")
    parsed = [bytearray(data[offset : offset + RECORD_SIZE])
              for offset in range(0, len(data), RECORD_SIZE)]
    if has_terminator:
        parsed.pop()
    return parsed


def object_id(record: bytearray) -> int:
    return record[4] & 0x7F


def import_s1_streams() -> dict[str, dict[str, object]]:
    result: dict[str, dict[str, object]] = {}
    destination = OUT / "s1"
    destination.mkdir(parents=True, exist_ok=True)
    for name in S1_REFERENCE_STREAMS:
        source = S1 / "objpos" / name
        data = source.read_bytes()
        parsed = records(data, source, require_terminator=True)
        (destination / name).write_bytes(data)
        counts = Counter(object_id(record) for record in parsed[:-1])
        result[name] = {
            "source": str(source),
            "source_sha1": sha1(data),
            "bytes": len(data),
            "placements": len(parsed),
            "object_ids": {f"0x{key:02X}": value for key, value in sorted(counts.items())},
            "mode": "preserved_sonic_1_placement_stream",
        }
    return result


def translate_s2_stream(source: Path, destination: Path) -> dict[str, object]:
    data = source.read_bytes()
    # Sonic 2 object files are length-delimited by the assembled zone table;
    # unlike the S1 streams they normally do not carry a terminal null record.
    # Accept either form and always emit the S1 sentinel in the translated
    # stream.
    parsed = records(data, source, require_terminator=False)
    translated = bytearray()
    counts: Counter[str] = Counter()
    id_counts: Counter[str] = Counter()
    mappings: dict[str, dict[str, object]] = {}

    for record in parsed:
        source_id = object_id(record)
        source_key = f"0x{source_id:02X}"
        id_counts[source_key] += 1
        if source_id in SHARED_IDS:
            target_id = source_id
            category = "shared_s1_handler"
            detail = SHARED_IDS[source_id]
            target_subtype = record[5]
        elif source_id in TRANSLATIONS:
            target_id, detail = TRANSLATIONS[source_id]
            category = "translated_s1_handler"
            target_subtype = 0 if source_id == 0x2D else record[5]
        else:
            target_id = PLACEHOLDER_ID
            category = "unsupported_s2_placeholder"
            detail = "s1_invisible_barrier"
            target_subtype = 0

        output = bytearray(record)
        output[4] = (record[4] & 0x80) | target_id
        output[5] = target_subtype
        translated.extend(output)
        counts[category] += 1
        mappings.setdefault(source_key, {
            "source_id": source_id,
            "target_id": target_id,
            "detail": detail,
            "category": category,
            "records": 0,
        })["records"] += 1

    translated.extend(TERMINATOR)

    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_bytes(translated)
    return {
        "source": str(source),
        "source_sha1": sha1(data),
        "translated_sha1": sha1(translated),
        "source_bytes": len(data),
        "translated_bytes": len(translated),
        "placements": len(parsed),
        "counts": dict(sorted(counts.items())),
        "source_object_counts": dict(sorted(id_counts.items())),
        "id_mappings": {key: mappings[key] for key in sorted(mappings)},
    }


def build() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    s1_manifest = import_s1_streams()
    s2_manifest: dict[str, dict[str, object]] = {}
    s2_out = OUT / "s2"
    for source in sorted((S2 / "REDACTED_LOCAL_PATH").glob("*.bin")):
        destination = s2_out / source.name
        s2_manifest[source.name] = translate_s2_stream(source, destination)

    manifest = {
        "format": "six_byte_sonic_object_placement_records",
        "source_s1": str(S1 / "objpos"),
        "source_s2": str(S2 / "REDACTED_LOCAL_PATH"),
        "placeholder_id": f"0x{PLACEHOLDER_ID:02X}",
        "placeholder_handler": "Sonic 1 Invisibarrier",
        "shared_ids": {f"0x{key:02X}": value for key, value in sorted(SHARED_IDS.items())},
        "translations": {
            f"0x{key:02X}": {"target_id": f"0x{value[0]:02X}", "detail": value[1]}
            for key, value in sorted(TRANSLATIONS.items())
        },
        "s1_streams": s1_manifest,
        "s2_streams": s2_manifest,
        "runtime_stream": "REDACTED_LOCAL_PATH",
        "runtime_status": "translated_stream_embedded_by_forward_scourge_build",
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    runtime = s2_manifest["DEZ_1.bin"]
    print(json.dumps({
        "manifest": str(OUT / "manifest.json"),
        "runtime_stream": str(OUT / "REDACTED_LOCAL_PATH"),
        "runtime_sha1": runtime["translated_sha1"],
        "runtime_counts": runtime["counts"],
    }, sort_keys=True))


if __name__ == "__main__":
    build()
