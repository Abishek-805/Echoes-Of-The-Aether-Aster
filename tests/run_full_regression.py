#!/usr/bin/env python3
"""Unified regression runner for Echoes of the Aether: Aster (Godot 4.7.2).

Runs all tests/*_contract.gd (SceneTree scripts) and tests/*_runner.tscn (physical runners),
verifying exit code == 0, no SCRIPT ERROR / Godot crash, and unchanged production saves.

Usage:
    python tests/run_full_regression.py [--godot PATH] [--contracts-only] [--runners-only] [--filter SUBSTR]
    GODOT_BIN=/path/to/Godot_console python tests/run_full_regression.py
"""
from __future__ import annotations

import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

REPO_ROOT = Path(__file__).resolve().parents[1]
TESTS_DIR = REPO_ROOT / "tests"
DEFAULT_WIN_GODOT = Path(
    r"C:\Users\ashek\Documents\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
)


def resolve_godot(cli_path: str | None) -> str:
    candidates = [
        cli_path,
        os.environ.get("GODOT_BIN"),
        shutil.which("godot4"),
        shutil.which("godot"),
        str(DEFAULT_WIN_GODOT) if DEFAULT_WIN_GODOT.exists() else None,
    ]
    for candidate in candidates:
        if candidate and Path(candidate).exists():
            return str(candidate)
        if candidate and shutil.which(candidate):
            return candidate
    raise FileNotFoundError(
        "Godot console executable not found. Pass --godot PATH or set GODOT_BIN."
    )


def production_save_hashes() -> dict[str, str]:
    """Snapshot hashes of ALL real user_data files (primary, .backup, .tmp, .cfg) for belt-and-suspenders verification."""
    appdata = os.environ.get("APPDATA")
    if not appdata:
        home = Path.home()
        candidates = [
            home / ".local" / "share" / "godot" / "app_userdata",
            home / "Library" / "Application Support" / "Godot" / "app_userdata",
        ]
    else:
        candidates = [Path(appdata) / "Godot" / "app_userdata"]

    hashes: dict[str, str] = {}
    for base in candidates:
        if not base.exists():
            continue
        for p in sorted(base.rglob("*")):
            if not p.is_file():
                continue
            if "Echoes" in str(p) or "Aster" in str(p):
                hashes[str(p)] = hashlib.sha256(p.read_bytes()).hexdigest()
    return hashes


def isolated_env(temp_root: Path) -> dict[str, str]:
    """Create a sandboxed user-data environment so Godot tests never touch real production saves or configs."""
    env = os.environ.copy()
    appdata = temp_root / "appdata"
    localappdata = temp_root / "localappdata"
    xdg_data = temp_root / "xdg_data"
    xdg_config = temp_root / "xdg_config"
    for d in (appdata, localappdata, xdg_data, xdg_config):
        d.mkdir(parents=True, exist_ok=True)
    env["APPDATA"] = str(appdata)
    env["LOCALAPPDATA"] = str(localappdata)
    env["XDG_DATA_HOME"] = str(xdg_data)
    env["XDG_CONFIG_HOME"] = str(xdg_config)
    return env


def run_case(godot: str, label: str, args: list[str], timeout_sec: int, env: dict[str, str]) -> tuple[bool, float, str]:
    t0 = time.monotonic()
    try:
        proc = subprocess.run(
            [godot, *args],
            cwd=REPO_ROOT,
            env=env,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout_sec,
        )
        elapsed = time.monotonic() - t0
        combined = (proc.stdout or "") + "\n" + (proc.stderr or "")
        ok = proc.returncode == 0 and "SCRIPT ERROR:" not in combined
        return ok, elapsed, combined.strip()
    except subprocess.TimeoutExpired:
        elapsed = time.monotonic() - t0
        return False, elapsed, f"TIMEOUT after {timeout_sec}s"


def main() -> int:
    parser = argparse.ArgumentParser(description="Run full contract & runner regression suite.")
    parser.add_argument("--godot", help="Path to Godot console executable (or set GODOT_BIN).")
    parser.add_argument("--contracts-only", action="store_true")
    parser.add_argument("--runners-only", action="store_true")
    parser.add_argument("--filter", default="", help="Only run tests whose filename contains this substring.")
    parser.add_argument("--runner-timeout", type=int, default=360)
    parser.add_argument("--contract-timeout", type=int, default=45)
    args = parser.parse_args()

    godot = resolve_godot(args.godot)
    pre_saves = production_save_hashes()

    cases: list[tuple[str, list[str], int]] = []
    if not args.runners_only:
        for p in sorted(TESTS_DIR.glob("*_contract.gd")):
            if args.filter and args.filter not in p.name:
                continue
            cases.append((f"contract/{p.name}", ["--headless", "-s", f"tests/{p.name}"], args.contract_timeout))
    if not args.contracts_only:
        for p in sorted(TESTS_DIR.glob("*_runner.tscn")):
            if args.filter and args.filter not in p.name:
                continue
            cases.append((f"runner/{p.name}", ["--headless", f"res://tests/{p.name}"], args.runner_timeout))

    print(f"Using Godot: {godot}")
    print(f"Running {len(cases)} test cases in isolated temporary user-data dir...")
    failures: list[tuple[str, str]] = []
    passed = 0
    running_saves = dict(pre_saves)
    with tempfile.TemporaryDirectory(prefix="aster_qa_userdata_") as tmp_dir:
        test_env = isolated_env(Path(tmp_dir))
        for idx, (label, cmd_args, timeout_sec) in enumerate(cases, start=1):
            ok, elapsed, out = run_case(godot, label, cmd_args, timeout_sec, test_env)
            cur_saves = production_save_hashes()
            if cur_saves != running_saves:
                ok = False
                out = (out + f"\nSAVE_ISOLATION_VIOLATION by {label}: {running_saves} -> {cur_saves}").strip()
                running_saves = cur_saves
            status = "PASS" if ok else "FAIL"
            summary_line = ""
            for line in reversed(out.splitlines()):
                if line.strip():
                    summary_line = line.strip()[:120]
                    break
            print(f"[{idx:02d}/{len(cases):02d}] {status} {label} ({elapsed:.1f}s) :: {summary_line}", flush=True)
            if ok:
                passed += 1
            else:
                failures.append((label, out))

    post_saves = production_save_hashes()
    if pre_saves != post_saves:
        failures.append(("save_isolation", f"Production save hashes changed: {pre_saves} -> {post_saves}"))

    print(f"\nSUMMARY: passed={passed} failed={len(failures)} total={len(cases)}")
    if failures:
        for label, out in failures:
            print(f"\n--- FAILURE: {label} ---\n{out[-1500:]}")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
