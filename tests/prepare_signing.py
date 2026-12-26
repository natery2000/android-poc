"""Read an owner-controlled Actions signing bundle, without logging credentials."""
import base64
import json
import os
from pathlib import Path
import re

bundle = json.loads(os.environ["GRAVENWAKE_SIGNING_BUNDLE"])
password = bundle["password"]
alias = bundle["alias"]
if not re.fullmatch(r"[A-Za-z0-9_-]{24,128}", password) or not re.fullmatch(r"[A-Za-z0-9_-]{1,64}", alias):
    raise ValueError("Invalid signing bundle format")
# Mask the extracted secrets before writing shell environment variables.
print(f"::add-mask::{password}", flush=True)
print(f"::add-mask::{bundle['keystore']}", flush=True)
data = base64.b64decode(bundle["keystore"], validate=True)
path = Path.home() / ".android" / "gravenwake-signing.p12"
path.parent.mkdir(parents=True, exist_ok=True)
fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
with os.fdopen(fd, "wb") as out:
    out.write(data)
with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as env:
    env.write(f"GODOT_ANDROID_KEYSTORE_DEBUG_PATH={path}\n")
    env.write(f"GODOT_ANDROID_KEYSTORE_DEBUG_USER={alias}\n")
    env.write(f"GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD={password}\n")
    env.write(f"GODOT_ANDROID_KEYSTORE_RELEASE_PATH={path}\n")
    env.write(f"GODOT_ANDROID_KEYSTORE_RELEASE_USER={alias}\n")
    env.write(f"GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD={password}\n")
