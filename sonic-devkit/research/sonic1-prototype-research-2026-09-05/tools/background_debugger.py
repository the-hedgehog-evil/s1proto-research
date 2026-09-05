#!/usr/bin/env python3
"""Run a bounded, non-interactive BlastEm GDB-remote evidence session.

This speaks the POSIX GDB remote packet protocol directly. It is intentionally
small and independent of the project's larger development tools.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import select
import subprocess
import time
from pathlib import Path


def packet(payload: str) -> bytes:
    checksum = sum(payload.encode("ascii")) & 0xFF
    return ("$%s#%02x" % (payload, checksum)).encode("ascii")


class RemoteBlastEm:
    def __init__(self, rom: Path, frames: int):
        self.process = subprocess.Popen(
            ["blastem", "-D", "-t", "-b", str(frames), str(rom)],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        assert self.process.stdin and self.process.stdout and self.process.stderr
        self.stdin = self.process.stdin
        self.stdout = self.process.stdout
        self.stderr = self.process.stderr
        self.buffer = b""

    def read_packet(self, timeout: float = 5.0):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            start = self.buffer.find(b"$")
            if start >= 0:
                end = self.buffer.find(b"#", start + 1)
                if end >= 0 and len(self.buffer) >= end + 3:
                    payload = self.buffer[start + 1 : end]
                    self.buffer = self.buffer[end + 3 :]
                    self.stdin.write(b"+")
                    self.stdin.flush()
                    return payload.decode("ascii", errors="replace")
                if start:
                    self.buffer = self.buffer[start:]
            ready, _, _ = select.select([self.stdout], [], [], max(0.0, deadline - time.monotonic()))
            if ready:
                chunk = os.read(self.stdout.fileno(), 8192)
                if not chunk:
                    return None
                self.buffer += chunk
        return None

    def command(self, payload: str, timeout: float = 5.0):
        self.stdin.write(packet(payload))
        self.stdin.flush()
        return self.read_packet(timeout)

    def close(self):
        if self.process.poll() is None:
            self.process.terminate()
            try:
                self.process.wait(timeout=2)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait(timeout=2)
        return self.stderr.read().decode("utf-8", errors="replace")[-4000:]


def registers(value: str | None):
    if not value or len(value) < 18 * 8:
        return None
    words = [int(value[index : index + 8], 16) for index in range(0, 18 * 8, 8)]
    return {
        **{"d%d" % index: words[index] for index in range(8)},
        **{"a%d" % index: words[8 + index] for index in range(8)},
        "sr": words[16],
        "pc": words[17],
    }


def memory(remote: RemoteBlastEm, address: int, length: int):
    value = remote.command("m%x,%x" % (address, length))
    if not value or len(value) < length * 2:
        return None
    try:
        return bytes.fromhex(value[: length * 2]).hex()
    except ValueError:
        return None


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("rom", type=Path)
    parser.add_argument("--frames", type=int, default=180000)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    data = args.rom.read_bytes()
    report = {
        "rom": str(args.rom),
        "size": len(data),
        "sha1": hashlib.sha1(data).hexdigest(),
        "command": ["blastem", "-D", "-t", "-b", str(args.frames), str(args.rom)],
        "writes_to_rom": False,
        "breakpoints": ["0x000206", "0x00036A", "0x00038E", "0x000B0A", "0x002BCE"],
        "events": [],
        "findings": [],
    }
    remote = RemoteBlastEm(args.rom, args.frames)
    try:
        report["qSupported"] = remote.command("qSupported")
        report["initial_registers"] = registers(remote.command("g"))
        for address in (0x0206, 0x036A, 0x038E, 0x0B0A, 0x2BCE):
            report.setdefault("breakpoint_replies", []).append(
                {"address": "0x%06X" % address, "reply": remote.command("Z0,%x,2" % address)}
            )
        for _ in range(12):
            stop = remote.command("c", timeout=8.0)
            if stop is None:
                report["findings"].append("No further breakpoint stop within the bounded timeout")
                break
            regs = registers(remote.command("g"))
            event = {"stop": stop, "registers": regs}
            if regs:
                event["pc"] = "0x%06X" % (regs["pc"] & 0xFFFFFF)
            event["ram_f600_20"] = memory(remote, 0xFFFFF600, 0x20)
            event["ram_fe00_20"] = memory(remote, 0xFFFFFE00, 0x20)
            report["events"].append(event)
    finally:
        report["stderr_tail"] = remote.close()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(report, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
