#!/usr/bin/env python3
"""Seed private Nestor profiles before the first container replacement."""
import os
from pathlib import Path
import shutil
import sqlite3
import sys
import tempfile
import time

PROFILES = (".t3", ".codex", ".config/Codex", ".config/t3code-v2",
            ".local/share/com.t3tools.T3Code")
SKIP = {"SingletonLock", "SingletonCookie", "SingletonSocket", "DevToolsActivePort",
        "Cache", "Code Cache", "GPUCache", "Crashpad", "Crash Reports", "LOCK",
        "auth.json", "Cookies", "Login Data", "secrets", "clerk", "relay-clients",
        "server-owner.sqlite", "server-runtime.json", "provider-processes",
        "thread-writer-locks", "shell_snapshots", "tmp", "logs", "cache", "caches"}


def copy_file(src, dst):
    with open(src, "rb") as f:
        sqlite = f.read(16) == b"SQLite format 3\0"
    if not sqlite:
        return shutil.copy2(src, dst)
    # Chromium keeps some browser databases exclusively locked. Its app state
    # lives in IndexedDB and Local Storage, not browser history or autofill.
    if Path.home() / ".config" in Path(src).parents:
        return
    deadline = time.monotonic() + 30

    def progress(status, remaining, total):
        if time.monotonic() > deadline:
            raise TimeoutError(f"Database busy: {src}")

    db = sqlite3.connect(Path(src).as_uri() + "?mode=ro", uri=True)
    out = sqlite3.connect(dst)
    try:
        db.backup(out, pages=512, progress=progress)
        if out.execute("PRAGMA quick_check").fetchone() != ("ok",):
            raise RuntimeError(f"Invalid database: {src}")
    finally:
        out.close()
        db.close()
    shutil.copymode(src, dst)


def ignore(directory, names):
    return [n for n in names if n in SKIP or n.endswith(("-wal", "-shm", "-journal", ".lock"))
            or not ((Path(directory) / n).is_file() or (Path(directory) / n).is_dir()
                    or (Path(directory) / n).is_symlink())]


def snapshot(home, root):
    os.umask(0o077)
    root.mkdir(mode=0o700, parents=True, exist_ok=True)
    if root.is_symlink() or root.stat().st_uid != os.getuid():
        raise ValueError("Expected a private directory owned by the current user")
    root.chmod(0o700)
    target = root / "seed"
    if target.exists() or target.is_symlink() or (root / "profiles").exists():
        raise FileExistsError("Already initialized. Refusing to replace desktop state.")
    with tempfile.TemporaryDirectory(dir=root) as tmp:
        stage = Path(tmp) / "seed"
        for name in PROFILES:
            src = home / name
            if src.is_symlink():
                raise ValueError(f"Profile already linked: {src}")
            if src.is_dir():
                shutil.copytree(src, stage / name, symlinks=True, ignore=ignore, copy_function=copy_file)
        if not stage.exists():
            raise ValueError("No desktop profiles found")
        stage.rename(target)
    print(f"Snapshot ready: {target}")


if __name__ == "__main__":
    snapshot(Path.home(), Path(sys.argv[1]).absolute())
