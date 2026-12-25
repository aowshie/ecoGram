"""App Store signing and TestFlight upload.

Reads its secrets from the environment:
  APP_STORE_CONNECT_KEY_ID, APP_STORE_CONNECT_ISSUER_ID, APP_STORE_CONNECT_KEY (the .p8 text)
  ECOGRAM_DISTRIBUTION_P12 (base64 of the Apple Distribution certificate with its key), ECOGRAM_DISTRIBUTION_P12_PASSWORD
"""
import base64
import json
import os
import plistlib
import secrets
import time
import urllib.parse
import urllib.request
from pathlib import Path

from .config import branding
from .shell import run

API = "https://api.appstoreconnect.apple.com/v1"
KEYCHAIN = "ecogram-signing.keychain-db"
EXTENSIONS = ("Share", "NotificationContent", "NotificationService", "Widget", "SiriIntents", "BroadcastUpload")
# Lets the notification service extension drop service pushes (read history, deleted messages) by handing iOS empty
# content. The extension takes its entitlements from its profile, so the profile must carry it.
FILTERING_ENTITLEMENT = "com.apple.developer.usernotifications.filtering"
# Lets iOS draw message notifications with the sender's avatar and the app icon in its corner. The app asks for it only
# when its profile carries it, as signing fails otherwise.
COMMUNICATION_ENTITLEMENT = "com.apple.developer.usernotifications.communication"


def _env(name: str) -> str:
    value = os.environ.get(name, "").strip()
    if not value:
        raise RuntimeError(f"{name} is not set")
    return value


def bundle_ids() -> list[str]:
    app = branding().bundle_id
    return [app, *(f"{app}.{suffix}" for suffix in EXTENSIONS)]


def _token() -> str:
    import jwt

    now = int(time.time())
    payload = {"iss": _env("APP_STORE_CONNECT_ISSUER_ID"), "iat": now, "exp": now + 15 * 60, "aud": "appstoreconnect-v1"}
    return jwt.encode(payload, _env("APP_STORE_CONNECT_KEY"), algorithm="ES256", headers={"kid": _env("APP_STORE_CONNECT_KEY_ID")})


def _get(path: str, query: dict) -> dict:
    request = urllib.request.Request(f"{API}/{path}?{urllib.parse.urlencode(query)}", headers={"Authorization": f"Bearer {_token()}"})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)


def next_build_number(version: str) -> int:
    """One more than the highest build uploaded for this version, so every new version starts at 1."""
    bundle_id = branding().bundle_id
    apps = [a for a in _get("apps", {"filter[bundleId]": bundle_id, "fields[apps]": "bundleId"})["data"] if a["attributes"]["bundleId"] == bundle_id]
    if not apps:
        raise RuntimeError(f"No App Store Connect app for {bundle_id}")
    builds = _get("builds", {"filter[app]": apps[0]["id"], "filter[preReleaseVersion.version]": version, "fields[builds]": "version", "limit": 200})
    numbers = [int(b["attributes"]["version"]) for b in builds["data"] if b["attributes"]["version"].isdigit()]
    return max(numbers, default=0) + 1


def _download_profiles(target: Path) -> None:
    wanted = set(bundle_ids())
    result = _get("profiles", {
        "filter[profileType]": "IOS_APP_STORE",
        "filter[profileState]": "ACTIVE",
        "include": "bundleId",
        "fields[bundleIds]": "identifier",
        "limit": 200,
    })
    identifiers = {item["id"]: item["attributes"]["identifier"] for item in result.get("included", []) if item["type"] == "bundleIds"}
    found: dict[str, dict] = {}
    for profile in result["data"]:
        identifier = identifiers.get(profile["relationships"]["bundleId"]["data"]["id"])
        if identifier in wanted:
            current = found.get(identifier)
            if current is None or profile["attributes"]["expirationDate"] > current["attributes"]["expirationDate"]:
                found[identifier] = profile
    missing = sorted(wanted - found.keys())
    if missing:
        raise RuntimeError(f"No active App Store provisioning profile for {', '.join(missing)}")
    target.mkdir(parents=True, exist_ok=True)
    for identifier, profile in found.items():
        (target / f"{identifier}.mobileprovision").write_bytes(base64.b64decode(profile["attributes"]["profileContent"]))
        print(f"profile {profile['attributes']['name']} for {identifier}")
    _check_notification_filtering(target / f"{branding().bundle_id}.NotificationService.mobileprovision")


def _profile_entitlements(profile: Path) -> dict:
    data = profile.read_bytes()
    start, end = data.find(b"<?xml"), data.rfind(b"</plist>")
    if start < 0 or end < 0:
        raise RuntimeError(f"{profile.name} holds no readable property list")
    return plistlib.loads(data[start:end + len(b"</plist>")]).get("Entitlements", {})


def _check_notification_filtering(profile: Path) -> None:
    if _profile_entitlements(profile).get(FILTERING_ENTITLEMENT) is not True:
        raise RuntimeError(
            f"{profile.stem} profile lacks {FILTERING_ENTITLEMENT}: turn on Notification Service Extension Filtering "
            "for that App ID under Additional Capabilities in the developer portal, then regenerate its App Store profile"
        )


def allows_communication_notifications(signing: Path) -> bool:
    profile = signing / "profiles" / f"{branding().bundle_id}.mobileprovision"
    allowed = _profile_entitlements(profile).get(COMMUNICATION_ENTITLEMENT) is True
    if not allowed:
        print(
            f"::warning::{profile.stem} profile lacks {COMMUNICATION_ENTITLEMENT}, notifications come without avatars: turn on "
            "Communication Notifications for that App ID in the developer portal, then regenerate its App Store profile"
        )
    return allowed


def _import_certificate(certs: Path) -> None:
    p12 = certs / "distribution.p12"
    p12.write_bytes(base64.b64decode(_env("ECOGRAM_DISTRIBUTION_P12")))
    p12.chmod(0o600)
    password = secrets.token_hex(16)
    if KEYCHAIN in run(["security", "list-keychains", "-d", "user"], capture=True):
        run(["security", "delete-keychain", KEYCHAIN], capture=True)
    run(["security", "create-keychain", "-p", password, KEYCHAIN])
    run(["security", "set-keychain-settings", "-lut", "21600", KEYCHAIN])
    run(["security", "unlock-keychain", "-p", password, KEYCHAIN])
    run(["security", "import", p12, "-k", KEYCHAIN, "-P", os.environ.get("ECOGRAM_DISTRIBUTION_P12_PASSWORD", ""), "-T", "/usr/bin/codesign", "-T", "/usr/bin/security"], capture=True)
    run(["security", "set-key-partition-list", "-S", "apple-tool:,apple:,codesign:", "-s", "-k", password, KEYCHAIN], capture=True)
    existing = [line.strip().strip('"') for line in run(["security", "list-keychains", "-d", "user"], capture=True).splitlines() if line.strip()]
    run(["security", "list-keychains", "-d", "user", "-s", KEYCHAIN, *[k for k in existing if not k.endswith(KEYCHAIN)]])
    identities = run(["security", "find-identity", "-v", "-p", "codesigning", KEYCHAIN], capture=True)
    if "Apple Distribution" not in identities and "iPhone Distribution" not in identities:
        raise RuntimeError("ECOGRAM_DISTRIBUTION_P12 holds no Apple Distribution identity")
    p12.unlink()


def prepare_signing(directory: Path) -> Path:
    """Fills directory with profiles/ and certs/ in the layout Make.py's --codesigningInformationPath expects."""
    directory = directory.resolve()
    _download_profiles(directory / "profiles")
    (directory / "certs").mkdir(parents=True, exist_ok=True)
    _import_certificate(directory / "certs")
    return directory


def upload(ipa: Path) -> None:
    key_id = _env("APP_STORE_CONNECT_KEY_ID")
    keys = Path.home() / ".appstoreconnect/private_keys"
    keys.mkdir(parents=True, exist_ok=True)
    key = keys / f"AuthKey_{key_id}.p8"
    key.write_text(_env("APP_STORE_CONNECT_KEY") + "\n", encoding="utf-8")
    key.chmod(0o600)
    try:
        run(["xcrun", "altool", "--upload-app", "--type", "ios", "--file", ipa.resolve(),
             "--apiKey", key_id, "--apiIssuer", _env("APP_STORE_CONNECT_ISSUER_ID"), "--output-format", "normal"])
    finally:
        key.unlink(missing_ok=True)
    print(f"uploaded {ipa.name} to App Store Connect, it shows up in TestFlight once processed")
