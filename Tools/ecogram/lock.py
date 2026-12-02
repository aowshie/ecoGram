import json
import re
from dataclasses import asdict, dataclass, replace

from .paths import UPSTREAM_LOCK
from .shell import run

COMMIT = re.compile(r"[0-9a-f]{40}")
RELEASE = re.compile(r"refs/tags/release-(\d+(?:\.\d+)*)(\^\{\})?")


@dataclass(frozen=True)
class UpstreamLock:
    repository: str
    release: str
    commit: str

    @property
    def pinned(self) -> bool:
        return bool(COMMIT.fullmatch(self.commit))


def load() -> UpstreamLock:
    return UpstreamLock(**json.loads(UPSTREAM_LOCK.read_text(encoding="utf-8")))


def save(lock: UpstreamLock) -> None:
    UPSTREAM_LOCK.write_text(json.dumps(asdict(lock), indent=2) + "\n", encoding="utf-8")


def latest_release(lock: UpstreamLock) -> tuple[str, str]:
    tags: dict[tuple[int, ...], str] = {}
    peeled: dict[tuple[int, ...], str] = {}
    for line in run(["git", "ls-remote", "--tags", lock.repository, "release-*"], capture=True).splitlines():
        commit, _, ref = line.partition("	")
        match = RELEASE.fullmatch(ref.strip())
        if match and COMMIT.fullmatch(commit):
            version = tuple(int(part) for part in match.group(1).split("."))
            (peeled if match.group(2) else tags)[version] = commit
    if not tags:
        raise RuntimeError(f"No release tags in {lock.repository}")
    version = max(tags)
    return ".".join(map(str, version)), peeled.get(version, tags[version])


def bump() -> tuple[UpstreamLock, UpstreamLock]:
    current = load()
    release, commit = latest_release(current)
    updated = replace(current, release=release, commit=commit)
    if updated != current:
        save(updated)
    return current, updated
