"""Verify that the optimized Android bundle still supports Google Sign-In."""

import json
from pathlib import Path
import sys
from zipfile import ZipFile

root = Path(__file__).resolve().parents[1]
bundle = (Path(sys.argv[1]) if len(sys.argv) > 1 else
          root / "build/app/outputs/bundle/release/app-release.aab")
config = json.loads((root / "android/app/google-services.json").read_text())
app = next(c for c in config["client"] if
           c["client_info"]["android_client_info"]["package_name"] == "com.darulasar.cdl_pro")
web_id = next(c["client_id"] for c in app["oauth_client"] if c["client_type"] == 3)
with ZipFile(bundle) as archive:
    resources = archive.read("base/resources.pb")
if not web_id or b"default_web_client_id" not in resources or web_id.encode() not in resources:
    sys.exit("Missing Google Sign-In web client resource in the release bundle")
print("Google Sign-In web client resource present in release bundle")
