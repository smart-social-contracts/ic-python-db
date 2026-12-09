#!/usr/bin/env python3
"""Refuse a release tag that is not the version on main.

    python3 scripts/check_release_tag.py v0.16.1

release.yml runs this before it tests or builds anything. It passes only when every
version file at the tagged commit says the tag's version, and that commit is on
origin/main: a version PR merged on green, then tagged. Run `git fetch origin` first
when you run it by hand, or it compares with the origin/main you last fetched.
"""

import re
import subprocess
import sys

# Each file that holds the version, and the pattern that finds it there.
VERSION_FILES = {
    "setup.py": r'^\s*version="([^"]*)"',
    "pyproject.toml": r'^version = "([^"]*)"',
    ".bumpversion.cfg": r"^current_version = (\S+)",
    "ic_python_db/__init__.py": r'^__version__ = "([^"]*)"',
}


def git(*args: str) -> subprocess.CompletedProcess:
    return subprocess.run(["git", *args], capture_output=True, text=True)


def tagged_commit(tag: str) -> str | None:
    result = git("rev-parse", "--verify", "--quiet", f"refs/tags/{tag}^{{commit}}")
    return result.stdout.strip() if result.returncode == 0 else None


def version_in(commit: str, path: str, pattern: str) -> str | None:
    result = git("show", f"{commit}:{path}")
    if result.returncode != 0:
        return None
    match = re.search(pattern, result.stdout, re.MULTILINE)
    return match.group(1) if match else None


def is_on_main(commit: str) -> bool:
    result = git("merge-base", "--is-ancestor", commit, "origin/main")
    # 1 is "not an ancestor"; above that git failed, e.g. there is no origin/main.
    if result.returncode > 1:
        sys.exit(f"cannot compare with origin/main: {result.stderr.strip()}")
    return result.returncode == 0


def problems(tag: str) -> list[str]:
    commit = tagged_commit(tag)
    if commit is None:
        return [f"there is no tag {tag}"]
    found = []
    for path, pattern in VERSION_FILES.items():
        version = version_in(commit, path, pattern)
        if f"v{version}" != tag:
            found.append(f"{path} says {version or 'no version'}, the tag is {tag}")
    if not is_on_main(commit):
        found.append(
            f"{tag} is at {commit[:12]}, which is not on origin/main: "
            "tag the merge commit of the version PR"
        )
    return found


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    tag = sys.argv[1]
    found = problems(tag)
    if found:
        sys.exit("\n".join(f"{tag} cannot be released: {p}" for p in found))
    files = ", ".join(VERSION_FILES)
    print(f"{tag} is the version in {files}, at a commit on origin/main")


if __name__ == "__main__":
    main()
