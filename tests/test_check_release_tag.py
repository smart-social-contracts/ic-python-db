"""scripts/check_release_tag.py: release.yml's first step refuses a tag that is not
the version on main.

Each test builds a small repository whose origin/main is a local ref: no network.
"""

import subprocess
import sys
from pathlib import Path
from typing import Optional

import pytest

SCRIPT = Path(__file__).resolve().parents[1] / "scripts" / "check_release_tag.py"


def git(repo: Path, *args: str) -> None:
    subprocess.run(["git", *args], cwd=repo, check=True, capture_output=True)


def commit_version(
    repo: Path, version: str, setup_version: Optional[str] = None
) -> None:
    """Commit `version` in every version file; `setup_version` in setup.py."""
    (repo / "ic_python_db").mkdir(exist_ok=True)
    (repo / "setup.py").write_text(
        f'setup(\n    version="{setup_version or version}",\n)\n'
    )
    (repo / "pyproject.toml").write_text(f'version = "{version}"\n')
    (repo / ".bumpversion.cfg").write_text(
        f"[bumpversion]\ncurrent_version = {version}\n"
    )
    (repo / "ic_python_db" / "__init__.py").write_text(f'__version__ = "{version}"\n')
    git(repo, "add", ".")
    git(repo, "commit", "-m", f"version {version}")


def merge_to_main(repo: Path) -> None:
    git(repo, "update-ref", "refs/remotes/origin/main", "HEAD")


def check(repo: Path, tag: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        [sys.executable, str(SCRIPT), tag], cwd=repo, capture_output=True, text=True
    )


@pytest.fixture
def repo(tmp_path: Path) -> Path:
    git(tmp_path, "init", "-q", "-b", "main")
    git(tmp_path, "config", "user.email", "test@example.com")
    git(tmp_path, "config", "user.name", "Test")
    git(tmp_path, "config", "commit.gpgsign", "false")
    commit_version(tmp_path, "0.16.0")
    merge_to_main(tmp_path)
    return tmp_path


def test_passes_when_every_file_says_the_version_on_main(repo: Path) -> None:
    commit_version(repo, "0.16.1")
    merge_to_main(repo)
    git(repo, "tag", "v0.16.1")

    result = check(repo, "v0.16.1")

    assert result.returncode == 0, result.stderr


def test_names_the_file_that_disagrees(repo: Path) -> None:
    commit_version(repo, "0.16.1", setup_version="0.16.0")
    merge_to_main(repo)
    git(repo, "tag", "v0.16.1")

    result = check(repo, "v0.16.1")

    assert result.returncode != 0
    assert "setup.py says 0.16.0, the tag is v0.16.1" in result.stderr
    assert "pyproject.toml" not in result.stderr


def test_refuses_a_commit_off_main(repo: Path) -> None:
    git(repo, "checkout", "-q", "-b", "version-pr")
    commit_version(repo, "0.16.1")
    git(repo, "tag", "v0.16.1")

    result = check(repo, "v0.16.1")

    assert result.returncode != 0
    assert "not on origin/main" in result.stderr


def test_refuses_a_tag_that_does_not_exist(repo: Path) -> None:
    result = check(repo, "v0.16.1")

    assert result.returncode != 0
    assert "there is no tag v0.16.1" in result.stderr
