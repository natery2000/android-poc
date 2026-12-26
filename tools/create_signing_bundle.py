"""Run once on an owner-controlled computer with Java keytool installed.
Keep the resulting JSON offline/private. Set it as the Actions repository
secret GRAVENWAKE_SIGNING_BUNDLE. Never place it in the repository.
"""
import argparse
import base64
import json
import os
from pathlib import Path
import secrets
import subprocess
import tempfile

parser = argparse.ArgumentParser()
parser.add_argument("output", type=Path, help="Path outside the repository; keep private")
args = parser.parse_args()
if args.output.exists():
    raise SystemExit("Refusing to overwrite an existing signing bundle")
password = secrets.token_urlsafe(36)
alias = "gravenwake"
with tempfile.TemporaryDirectory() as directory:
    keystore = Path(directory) / "signing.p12"
    env = dict(os.environ, GRAVENWAKE_KEYPASS=password)
    subprocess.run([
        "keytool", "-genkeypair", "-storetype", "PKCS12", "-keystore", str(keystore),
        "-storepass:env", "GRAVENWAKE_KEYPASS", "-alias", alias, "-keyalg", "RSA",
        "-keysize", "3072", "-validity", "10000", "-dname", "CN=Gravenwake Prototype",
        "-noprompt"
    ], env=env, check=True)
    fd = os.open(args.output, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as out:
        json.dump({"alias": alias, "password": password, "keystore": base64.b64encode(keystore.read_bytes()).decode()}, out)
        out.write("\n")
print("Private signing bundle created. Save it securely and set it as the repository's Actions secret.")
