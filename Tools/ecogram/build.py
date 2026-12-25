import hashlib
import json
import os
import plistlib
import shutil
import sys
import tempfile
import zipfile
from pathlib import Path

from . import appstore as appstore_api, bazel, config, sideload, workspace
from .shell import run


def _versions(tree: Path) -> dict:
    return json.loads((tree / "versions.json").read_text(encoding="utf-8"))


def _check_xcode(versions: dict) -> str:
    xcode = run(["xcodebuild", "-version"], capture=True).strip()
    if xcode.splitlines()[0] != f"Xcode {versions['xcode']}":
        raise RuntimeError(f"Xcode {versions['xcode']} is required, found {xcode.splitlines()[0]}")
    return xcode


def _run_number() -> int:
    return int(os.environ.get("GITHUB_RUN_NUMBER", "0"))


def _run_attempt() -> int:
    return int(os.environ.get("GITHUB_RUN_ATTEMPT", "1"))


def _build_number() -> int:
    run_number, attempt = _run_number(), _run_attempt()
    if not 0 <= run_number < 10_000 or not 1 <= attempt <= 9:
        raise RuntimeError(f"Run {run_number} attempt {attempt} does not fit the build number")
    return 100_000 + run_number * 10 + attempt


def _build_name() -> str:
    attempt = _run_attempt()
    return f"{_run_number()}" + (f".{attempt}" if attempt > 1 else "")


def _app_info(ipa: Path, bundle_id: str) -> dict:
    with zipfile.ZipFile(ipa) as archive:
        if archive.testzip():
            raise RuntimeError("IPA archive is corrupt")
        plists = [n for n in archive.namelist() if n.count("/") == 2 and n.endswith(".app/Info.plist")]
        if len(plists) != 1:
            raise RuntimeError("IPA must contain exactly one application")
        info = plistlib.loads(archive.read(plists[0]))
    if info.get("CFBundleIdentifier") != bundle_id:
        raise RuntimeError(f"IPA bundle id is {info.get('CFBundleIdentifier')}, expected {bundle_id}")
    return {key: info.get(key) for key in ("CFBundleIdentifier", "CFBundleDisplayName", "CFBundleShortVersionString", "CFBundleVersion")}


def _write_configuration(tree: Path, appstore: bool) -> Path:
    path = tree / "build-input/ecogram-configuration.json"
    path.parent.mkdir(exist_ok=True)
    path.touch(mode=0o600)
    path.chmod(0o600)
    path.write_text(json.dumps(config.make_configuration(appstore=appstore)), encoding="utf-8")
    return path


def _remove_configuration(tree: Path) -> None:
    (tree / "build-input/ecogram-configuration.json").unlink(missing_ok=True)
    (tree / "build-input/configuration-repository/variables.bzl").unlink(missing_ok=True)


def run_simulator_build(tree: Path, output: Path) -> Path:
    """Builds a debug app for the iOS Simulator from the current EcoGram sources."""
    if sys.platform != "darwin":
        raise RuntimeError("iOS builds require macOS with Xcode")
    tree, output = tree.resolve(), output.resolve()
    versions = _versions(tree)
    _check_xcode(versions)
    brand = config.branding()
    config.telegram_credentials()
    workspace.install_sources(tree)
    try:
        configuration_file = _write_configuration(tree, appstore=False)
        with bazel.unsigned_build(tree, bazel.SIMULATOR_RC):
            make = [sys.executable, "-u", "build-system/Make/Make.py", f"--bazel={bazel.locate(tree, versions)}"]
            if cache := os.environ.get("ECOGRAM_BAZEL_CACHE"):
                make.append(f"--cacheDir={cache}")
            run([*make, "build", f"--configurationPath={configuration_file}", "--xcodeManagedCodesigning",
                 f"--buildNumber={_build_number()}", "--configuration=debug_sim_arm64"], cwd=tree)
    finally:
        _remove_configuration(tree)
    built = tree / "bazel-bin/Telegram/Telegram.ipa"
    if not built.is_file():
        raise RuntimeError("Build finished without bazel-bin/Telegram/Telegram.ipa")
    _app_info(built, brand.bundle_id)
    output.mkdir(parents=True, exist_ok=True)
    target = output / f"{brand.artifact_prefix}.app"
    with tempfile.TemporaryDirectory(dir=output) as temporary:
        run(["ditto", "-x", "-k", built, temporary])
        app = next((Path(temporary) / "Payload").glob("*.app"))
        if target.exists():
            shutil.rmtree(target)
        app.rename(target)
    print(f"built {target}")
    return target


def run_build(tree: Path, output: Path, configuration: str, signing: Path | None = None) -> Path:
    """Builds an unsigned IPA for sideloading, or with signing (a --codesigningInformationPath directory) an App Store IPA."""
    if sys.platform != "darwin":
        raise RuntimeError("iOS builds require macOS with Xcode")
    tree, output = tree.resolve(), output.resolve()
    versions = _versions(tree)
    xcode = _check_xcode(versions)
    brand = config.branding()
    appstore = signing is not None
    if appstore:
        number = appstore_api.next_build_number(versions["app"])
        build_name = str(number)
        print(f"App Store build {versions['app']} ({number})")
    elif os.environ.get("ECOGRAM_MATCH_APPSTORE") == "1" or os.environ.get("ECOGRAM_STORE_NUMBER"):
        # Built beside a TestFlight build, or for one already uploaded: its number, in the sideload form the app decodes.
        store = int(os.environ["ECOGRAM_STORE_NUMBER"]) if os.environ.get("ECOGRAM_STORE_NUMBER") else appstore_api.next_build_number(versions["app"])
        number = 100_000 + store * 10 + 1
        build_name = str(store)
        print(f"Sideload build {versions['app']} ({store}), beside the App Store build")
    else:
        number = _build_number()
        build_name = _build_name()
    output.mkdir(parents=True, exist_ok=True)
    avatars = appstore and appstore_api.allows_communication_notifications(signing)
    configuration_file = _write_configuration(tree, appstore=appstore)
    try:
        with bazel.signed_build(tree, communication_notifications=avatars) if appstore else bazel.unsigned_build(tree):
            make = [sys.executable, "-u", "build-system/Make/Make.py", f"--bazel={bazel.locate(tree, versions)}"]
            if cache := os.environ.get("ECOGRAM_BAZEL_CACHE"):
                make.append(f"--cacheDir={cache}")
            if appstore:
                common = [f"--configurationPath={configuration_file}", f"--codesigningInformationPath={signing.resolve()}", f"--buildNumber={number}"]
            else:
                common = [f"--configurationPath={configuration_file}", "--xcodeManagedCodesigning", f"--buildNumber={number}"]
                run([*make, "generateProject", *common, "--disableProvisioningProfiles"], cwd=tree)
            run([*make, "build", *common, f"--configuration={configuration}"], cwd=tree)
    finally:
        _remove_configuration(tree)
    built = tree / "bazel-bin/Telegram/Telegram.ipa"
    if not built.is_file():
        raise RuntimeError("Build finished without bazel-bin/Telegram/Telegram.ipa")
    suffix = "-appstore" if appstore else ""
    target = output / f"{brand.artifact_prefix}-{versions['app']}-{build_name}{suffix}.ipa"
    shutil.copyfile(built, target)
    target.chmod(0o644)
    if appstore:
        with zipfile.ZipFile(target) as archive:
            extensions = sorted({n.split("/")[3] for n in archive.namelist() if n.count("/") >= 4 and n.split("/")[2] == "PlugIns"})
    else:
        extensions = sideload.embed_entitlements(target, brand.team_id)
    manifest = {
        "app": _app_info(target, brand.bundle_id),
        "build_number": number,
        "build_name": build_name,
        "configuration": configuration,
        "distribution": "appstore" if appstore else "sideload",
        "extensions": extensions,
        "ipa": target.name,
        "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
        "upstream": run(["git", "rev-parse", "ecogram-base"], cwd=tree, capture=True).strip(),
        "versions": versions,
        "xcode": xcode.splitlines()[0],
    }
    (output / "build-manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"built {target.name}")
    return target
