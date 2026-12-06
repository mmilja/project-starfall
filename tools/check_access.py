"""Exercise settings in two game processes sharing one isolated user profile."""
import os
from pathlib import Path
import subprocess
import sys
import tempfile

repo = Path(__file__).resolve().parents[1]
command = [sys.argv[1], "--headless", "--path", str(repo / "game"), "--fixed-fps", "60",
           "--script", str(repo / "tools/access_smoke.gd")]
with tempfile.TemporaryDirectory() as directory:
    env = dict(os.environ, APPDATA=directory, XDG_DATA_HOME=directory)
    for args in ([], ["--", "--relaunch"]):
        subprocess.run(command + args, env=env, check=True, timeout=45)
