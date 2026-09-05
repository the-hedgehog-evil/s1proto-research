#!/usr/bin/env python3
"""Run package-local checks that do not require the commercial ROM."""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def run(path: str):
    subprocess.run([sys.executable, str(ROOT / path)], cwd=ROOT, check=True)


def main() -> int:
    run("REDACTED_LOCAL_PATH")
    run("REDACTED_LOCAL_PATH")
    run("REDACTED_LOCAL_PATH")
    subprocess.run(["bash", str(ROOT / "REDACTED_LOCAL_PATH")], cwd=ROOT, check=True)
    required = [
        ROOT / "README.md",
        ROOT / "REDACTED_LOCAL_PATH",
        ROOT / "REDACTED_LOCAL_PATH",
        ROOT / "REDACTED_LOCAL_PATH",
        ROOT / "REDACTED_LOCAL_PATH",
    ]
    missing = [str(path.relative_to(ROOT)) for path in required if not path.exists()]
    if missing:
        print("missing:", ", ".join(missing), file=sys.stderr)
        return 1
    print("package-local checks passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
