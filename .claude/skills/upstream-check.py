#!/usr/bin/env python3
"""Report which tracked upstreams of the skills changed since they were imported.

Usage: upstream-check.py <path to UPSTREAM.md>

Reads the table under the "## 追っている上流" heading of UPSTREAM.md, one row per upstream:

    | skill | kind | source | path | pin | imported |

and prints one `skill<TAB>kind<TAB>status<TAB>detail` line per row, where status is
`unchanged`, `changed`, or `error`. It only reports; deciding what to take in is the user's.

Kinds:
    github-path     source = owner/repo, path = a path in it, pin = a commit sha prefix.
                    Changed when the newest commit touching the path is not the pin.
    github-release  source = owner/repo, pin = a tag. Changed when the latest release differs.
    gist            source = gist id, pin = a revision prefix.
    url-sha256      source = URL, pin = the sha256 of its body.
    rex-stub        pin = the stub version (`metadata.rex-stub`). Runs `rex skill setup` into a
                    scratch HOME and compares the version of the stub it writes. The body is not
                    compared: a fresh setup spells out defaults that an existing one leaves out.

A failing check is reported as `error` and the others still run. Exit status is 1 when any
row errored, otherwise 0.
"""

import hashlib
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

TABLE_HEADING = "## 追っている上流"
COLUMNS = ["skill", "kind", "source", "path", "pin", "imported"]


def read_rows(upstream_md: Path) -> list[dict]:
    rows, in_section = [], False
    for line in upstream_md.read_text().splitlines():
        if line.startswith("## "):
            in_section = line.strip() == TABLE_HEADING
            continue
        if not in_section or not line.startswith("|"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if cells == COLUMNS or set("".join(cells)) <= set("-: "):
            continue
        if len(cells) != len(COLUMNS):
            raise SystemExit(f"{upstream_md}: row has {len(cells)} cells, want {len(COLUMNS)}: {line}")
        rows.append(dict(zip(COLUMNS, cells)))
    if not rows:
        raise SystemExit(f"{upstream_md}: no rows under {TABLE_HEADING!r}")
    return rows


def gh(endpoint: str, jq: str) -> str:
    out = subprocess.run(["gh", "api", endpoint, "--jq", jq], check=True, capture_output=True, text=True)
    return out.stdout.strip()


def check_github_path(row):
    sha = gh(f"repos/{row['source']}/commits?path={row['path']}&per_page=1", ".[0].sha")
    if not sha:
        raise RuntimeError(f"no commit touches {row['path']}")
    return sha.startswith(row["pin"]), f"{row['pin']} -> {sha[:8]}"


def check_github_release(row):
    tag = gh(f"repos/{row['source']}/releases/latest", ".tag_name")
    return tag == row["pin"], f"{row['pin']} -> {tag}"


def check_gist(row):
    rev = gh(f"gists/{row['source']}", ".history[0].version")
    return rev.startswith(row["pin"]), f"{row['pin']} -> {rev[:8]}"


def check_url_sha256(row):
    with urllib.request.urlopen(row["source"], timeout=30) as resp:
        digest = hashlib.sha256(resp.read()).hexdigest()
    return digest == row["pin"], f"{row['pin'][:8]} -> {digest[:8]}"


def check_rex_stub(row, repo: Path):
    rex = shutil.which("rex")
    if rex is None and os.environ.get("REX_BIN_DIR"):
        rex = str(Path(os.environ["REX_BIN_DIR"]) / "rex")
    if rex is None or not Path(rex).exists():
        raise RuntimeError("rex not found (run inside Rex, where REX_BIN_DIR is set)")
    tracked = stub_version((repo / ".claude/skills/rex/SKILL.md").read_text())
    if tracked != row["pin"]:
        raise RuntimeError(f"tracked stub is version {tracked}, but the table pins {row['pin']}")
    with tempfile.TemporaryDirectory() as home:
        env = {**os.environ, "HOME": home}
        subprocess.run(
            [rex, "skill", "setup", "--agent", "claude", "--autostart=false"],
            check=True,
            capture_output=True,
            text=True,
            env=env,
        )
        fresh = stub_version((Path(home) / ".claude/skills/rex/SKILL.md").read_text())
    return fresh == row["pin"], f"{row['pin']} -> {fresh}"


def stub_version(text: str) -> str:
    found = re.search(r'^\s*rex-stub:\s*"?([^"\s]+)"?\s*$', text, re.MULTILINE)
    if found is None:
        raise RuntimeError("no rex-stub version in the stub's metadata")
    return found.group(1)


CHECKS = {
    "github-path": check_github_path,
    "github-release": check_github_release,
    "gist": check_gist,
    "url-sha256": check_url_sha256,
}


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: upstream-check.py <path to UPSTREAM.md>", file=sys.stderr)
        return 1
    upstream_md = Path(sys.argv[1]).resolve()
    repo = upstream_md.parents[2]
    errors = 0
    for row in read_rows(upstream_md):
        try:
            if row["kind"] == "rex-stub":
                same, detail = check_rex_stub(row, repo)
            elif row["kind"] in CHECKS:
                same, detail = CHECKS[row["kind"]](row)
            else:
                raise RuntimeError(f"unknown kind {row['kind']!r}")
            status = "unchanged" if same else "changed"
        except (subprocess.CalledProcessError, OSError, RuntimeError) as exc:
            errors += 1
            status = "error"
            stderr = getattr(exc, "stderr", None)
            detail = (stderr or str(exc)).strip().splitlines()[-1] if (stderr or str(exc)).strip() else repr(exc)
        print(f"{row['skill']}\t{row['kind']}\t{status}\t{detail}")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
