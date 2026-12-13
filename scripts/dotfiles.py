"""Apply one generation's home files as the owner of the home directory."""

import fcntl
import json
import os
import secrets
import shutil
import stat
import sys
from contextlib import contextmanager
from pathlib import Path

STATE = ".local/state/everything-nix"
REGULAR = object()
DIRECTORY = os.O_DIRECTORY | os.O_NOFOLLOW | os.O_RDONLY


def parts(target):
    if not isinstance(target, str) or "\0" in target:
        raise ValueError("invalid destination")
    names = target.split("/")
    if any(n in ("", ".", "..") for n in names):
        raise ValueError(f"unsafe path: {target!r}")
    return names


@contextmanager
def directory(root, names, create=False):
    """Walk relative to open directories, never through a symlink."""
    fd = os.dup(root)
    try:
        for name in names:
            if create:
                try:
                    os.mkdir(name, 0o700, dir_fd=fd)
                except FileExistsError:
                    pass
            try:
                child = os.open(name, DIRECTORY, dir_fd=fd)
            except FileNotFoundError:
                if create:
                    raise
                yield None
                return
            os.close(fd)
            fd = child
        yield fd
    finally:
        os.close(fd)


def read_state(fd):
    try:
        handle = os.open("ownership.json", os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=fd)
    except FileNotFoundError:
        return {"version": 1, "links": {}, "seeds": []}
    with os.fdopen(handle) as stream:
        state = json.load(stream)
    if not (
        isinstance(state, dict)
        and state.keys() == {"version", "links", "seeds"}
        and type(state["version"]) is int and state["version"] == 1
        and isinstance(state["links"], dict)
        and isinstance(state["seeds"], list)
    ):
        raise ValueError("unsupported ownership record")
    for path in [*state["links"], *state["seeds"]]:
        parts(path)
    seeds = set(state["seeds"])
    if len(seeds) != len(state["seeds"]) or seeds.intersection(state["links"]):
        raise ValueError("conflicting ownership records")
    for path, sources in state["links"].items():
        if not (
            isinstance(sources, list) and 1 <= len(sources) <= 2
            and all(isinstance(s, str) and os.path.isabs(s) for s in sources)
        ):
            raise ValueError(f"invalid ownership record: {path}")
    return state


def save_state(fd, state):
    tmp = ".new-" + secrets.token_hex(12)
    handle = os.open(tmp, os.O_CREAT | os.O_EXCL | os.O_WRONLY, 0o600, dir_fd=fd)
    with os.fdopen(handle, "w") as stream:
        json.dump(state, stream, sort_keys=True)
        stream.flush()
        os.fsync(stream.fileno())
    os.replace(tmp, "ownership.json", src_dir_fd=fd, dst_dir_fd=fd)
    os.fsync(fd)


def current(fd, name):
    if fd is None:
        return None
    try:
        mode = os.stat(name, dir_fd=fd, follow_symlinks=False).st_mode
    except FileNotFoundError:
        return None
    if stat.S_ISLNK(mode):
        return os.readlink(name, dir_fd=fd)
    if stat.S_ISREG(mode):
        return REGULAR
    raise FileExistsError(f"not a regular file or link: {name}")


def seed(fd, name, source):
    tmp = ".seed-" + secrets.token_hex(12)
    mode = 0o700 if os.access(source, os.X_OK) else 0o600
    handle = os.open(tmp, os.O_CREAT | os.O_EXCL | os.O_WRONLY, mode, dir_fd=fd)
    try:
        with os.fdopen(handle, "wb") as dest, open(source, "rb") as src:
            shutil.copyfileobj(src, dest)
        os.link(tmp, name, src_dir_fd=fd, dst_dir_fd=fd)
    finally:
        os.unlink(tmp, dir_fd=fd)


def apply(home, state_dir, files):
    state = read_state(state_dir)
    links = state["links"]
    seeds = set(state["seeds"])
    desired = {}
    for entry in files:
        path, source = entry["target"], entry["source"]
        if path in desired or not os.path.isabs(source) or not Path(source).is_file():
            raise ValueError(f"duplicate target or invalid source: {path}")
        desired[path] = entry

    changes = []
    for path in sorted(links.keys() | desired.keys()):
        *parents, name = parts(path)
        if path == STATE or path.startswith(STATE + "/"):
            raise ValueError(f"reserved path: {path}")
        with directory(home, parents) as fd:
            old = current(fd, name)
        entry = desired.get(path)
        writable = entry and entry["writable"]
        if writable and path in seeds and old in (None, REGULAR):
            continue
        if old is not None:
            if old is REGULAR or old not in links.get(path, []) or writable:
                raise FileExistsError(f"unmanaged or changed destination: {path}")
        if old != (entry["source"] if entry else None):
            changes.append((path, old, entry))

    # Journal both sides of each change so an interrupted switch can be retried.
    for path, old, entry in changes:
        *parents, name = parts(path)
        with directory(home, parents, create=True) as fd:
            if current(fd, name) != old:
                raise FileExistsError(f"destination changed during switch: {path}")
            if entry and entry["writable"]:
                seed(fd, name, entry["source"])
                links.pop(path, None)
                seeds.add(path)
                state["seeds"] = sorted(seeds)
                save_state(state_dir, state)
            else:
                new = entry["source"] if entry else None
                if path in seeds:
                    seeds.remove(path)
                    state["seeds"] = sorted(seeds)
                links[path] = [p for p in (old, new) if p]
                save_state(state_dir, state)
                if old is not None:
                    if current(fd, name) != old:
                        raise FileExistsError(f"link changed during switch: {path}")
                    os.unlink(name, dir_fd=fd)
                if new:
                    os.symlink(new, name, dir_fd=fd)

    final = {
        "version": 1,
        "links": {p: [f["source"]] for p, f in desired.items() if not f["writable"]},
        "seeds": sorted(seeds),
    }
    if final != state:
        save_state(state_dir, final)


def main(home, manifest):
    if os.geteuid() == 0:
        raise PermissionError("must run as the target user, not root")
    root = os.open(home, DIRECTORY)
    try:
        if os.fstat(root).st_uid != os.geteuid():
            raise PermissionError("home directory owner mismatch")
        with directory(root, parts(STATE), create=True) as fd:
            fcntl.flock(fd, fcntl.LOCK_EX)
            apply(root, fd, json.loads(Path(manifest).read_text()))
    finally:
        os.close(root)


if __name__ == "__main__":
    main(*sys.argv[1:])
