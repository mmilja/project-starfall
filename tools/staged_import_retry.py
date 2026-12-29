"""Retry only a known Windows Godot editor-import access violation.

This helper is exclusively for disposable package staging trees. It does not
accept an unsuccessful import or retry exports, assertions or game tests.
"""
from pathlib import Path
import shutil
import subprocess
import sys
from typing import Callable, TypeVar

_T = TypeVar("_T")
ACCESS_VIOLATION = {0xC0000005, -1073741819}


class GodotCommandError(subprocess.CalledProcessError):
    """Preserve the exact failing exit code and diagnostic log tail."""

    def __str__(self):
        return super().__str__() + ("\n" + str(self.output) if self.output else "")


def run_staged_import(invoke: Callable[[], _T], stage: Path, work: Path,
                      *, log: Path | None = None) -> _T:
    """Run exact import; after a Windows AV, retry once from clean import cache.

    Require a disposable package work directory, never a project checkout.
    The first failure remains in console output and a separate log when used.
    Any other error, or a second failure, propagates to the mandatory gate.
    """
    stage, work = Path(stage), Path(work)
    if (stage.is_symlink() or stage.resolve() != (work.resolve() / "game")
            or not work.name.startswith(("starfall-private-rc-", "starfall-rc7-l42-cyclic-"))
            or not (stage / "project.godot").is_file()):
        raise ValueError("Import retry requires the exact disposable package stage")
    try:
        return invoke()
    except subprocess.CalledProcessError as error:
        if sys.platform != "win32" or error.returncode not in ACCESS_VIOLATION:
            raise
        cache = stage / ".godot"
        if cache.is_symlink() or (cache.exists() and not cache.is_dir()):
            raise
        print(f"Godot staged editor import crashed (Windows access violation {error.returncode}); "
              "retrying identical import once after clearing only the generated staged cache.", flush=True)
        print(str(error), flush=True)
        if log is not None and log.is_file():
            log.replace(log.with_name(log.stem + ".first-crash" + log.suffix))
        if cache.exists():
            shutil.rmtree(cache)
        return invoke()
