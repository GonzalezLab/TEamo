#!/usr/bin/env python3
"""Replace git LFS pointer files with their real content.

Some submodules (e.g. MCHelper/db/allDatabases.clustered_rename.fa.zip) store
large files with git LFS. When the repository is cloned without git-lfs, only a
small text pointer is checked out. This script downloads the real objects
through the GitHub LFS batch API, which only needs the oid/size written in the
pointer (no commit or .git directory required, so it also works in Docker
builds), and verifies their SHA-256 before replacing the pointer.

Usage:
    python3 scripts/fetch_lfs_files.py <submodule_path> <file> [<file> ...]

The LFS endpoint is derived from the submodule URL in .gitmodules. Files that
are not LFS pointers are left untouched.
"""

import configparser
import hashlib
import json
import os
import re
import sys
import urllib.request

LFS_SPEC = "version https://git-lfs.github.com/spec/v1"
LFS_MEDIA = "application/vnd.git-lfs+json"


def read_pointer(path):
    """Return (oid, size) if path is an LFS pointer, else None."""
    try:
        if os.path.getsize(path) > 1024:
            return None
        with open(path, encoding="utf-8") as fh:
            text = fh.read()
    except (OSError, UnicodeDecodeError):
        return None
    if not text.startswith(LFS_SPEC):
        return None
    oid = re.search(r"^oid sha256:([0-9a-f]{64})$", text, re.M)
    size = re.search(r"^size (\d+)$", text, re.M)
    if not oid or not size:
        return None
    return oid.group(1), int(size.group(1))


def submodule_https_url(submodule):
    """Read the submodule URL from .gitmodules and turn it into an https URL."""
    cfg = configparser.ConfigParser()
    cfg.read(".gitmodules")
    url = cfg[f'submodule "{submodule}"']["url"]
    url = re.sub(r"^git@github\.com:", "https://github.com/", url)
    if not url.endswith(".git"):
        url += ".git"
    return url


def lfs_download_href(repo_url, oid, size):
    body = json.dumps({
        "operation": "download",
        "transfers": ["basic"],
        "objects": [{"oid": oid, "size": size}],
    }).encode()
    req = urllib.request.Request(
        repo_url + "/info/lfs/objects/batch",
        data=body,
        headers={"Accept": LFS_MEDIA, "Content-Type": LFS_MEDIA},
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        obj = json.load(resp)["objects"][0]
    if "error" in obj:
        raise RuntimeError(f"LFS server error: {obj['error']}")
    action = obj["actions"]["download"]
    return action["href"], action.get("header", {})


def download(href, headers, dest, oid, size):
    tmp = dest + ".lfs-download"
    sha = hashlib.sha256()
    req = urllib.request.Request(href, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=300) as resp, open(tmp, "wb") as out:
            while True:
                chunk = resp.read(1 << 20)
                if not chunk:
                    break
                sha.update(chunk)
                out.write(chunk)
        if os.path.getsize(tmp) != size or sha.hexdigest() != oid:
            raise RuntimeError("downloaded file does not match the LFS pointer (size/sha256)")
        os.replace(tmp, dest)
    finally:
        if os.path.exists(tmp):
            os.remove(tmp)


def main(argv):
    if len(argv) < 3:
        print(__doc__)
        return 1
    submodule, files = argv[1], argv[2:]
    repo_url = None
    failed = False
    for path in files:
        pointer = read_pointer(path)
        if pointer is None:
            continue
        oid, size = pointer
        repo_url = repo_url or submodule_https_url(submodule)
        print(f"{path} is a git LFS pointer, downloading {size / 1e6:.1f} MB from {repo_url} ...")
        try:
            href, headers = lfs_download_href(repo_url, oid, size)
            download(href, headers, path, oid, size)
            print(f"{path} downloaded and verified")
        except Exception as exc:  # report every file, then fail
            print(f"ERROR: could not download {path}: {exc}", file=sys.stderr)
            failed = True
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
