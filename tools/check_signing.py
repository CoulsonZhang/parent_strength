"""Run without arguments for project checks or pass an exported device .app and development/production."""
import os
import plistlib
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[1]
app_name = os.environ.get("APP", "engineering")
if app_name == "design":
    root /= "design"
elif app_name != "engineering":
    raise SystemExit("APP must be engineering or design")
bundle = "com.coulsonz.ParentStrength"
container = "iCloud." + bundle


def require(ok, name):
    if not ok:
        raise SystemExit("Check failed: " + name)


def check(values, env):
    require(values.get("aps-environment") == env, "APNs environment")
    require(values.get("com.apple.developer.icloud-services") == ["CloudKit"], "CloudKit")
    require(values.get("com.apple.developer.icloud-container-identifiers") == [container], "container")


project = (root / "ParentStrength.xcodeproj/project.pbxproj").read_text()
for setting in ("PRODUCT_BUNDLE_IDENTIFIER = " + bundle,
                "CODE_SIGN_ENTITLEMENTS = Config/ParentStrength.entitlements"):
    require(project.count(setting + ";") == 2, setting)
check(plistlib.loads((root / "Config/ParentStrength.entitlements").read_bytes()), "development")
info = plistlib.loads((root / "Config/Info.plist").read_bytes())
require(info.get("CKSharingSupported") is True, "CloudKit sharing")
require("remote-notification" in info.get("UIBackgroundModes", []), "background notifications")
require(container in (root / "ParentStrength/Family/CloudFamilyStore.swift").read_text(), "store ID")
print("Project signing settings OK")
if len(sys.argv) != 1:
    if len(sys.argv) != 3 or sys.argv[2] not in ("development", "production"):
        raise SystemExit("usage: check_signing.py [device.app development|production]")
    app, env = sys.argv[1:]
    subprocess.run(["codesign", "--verify", "--strict", app], check=True)
    signed = plistlib.loads(subprocess.check_output(["codesign", "-d", "--entitlements", ":-", app]))
    check(signed, env)
    require(signed.get("application-identifier", "").endswith("." + bundle), "App ID")
    require(signed.get("com.apple.developer.icloud-container-environment") == env.capitalize(),
            "CloudKit environment")
    print("Signed app entitlements OK")
