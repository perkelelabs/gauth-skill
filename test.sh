#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$REPO_DIR"

echo "1) Checking shell script syntax..."
bash -n install.sh uninstall.sh test.sh

echo "2) Checking for em/en dashes..."
if grep -rnP '[\x{2013}\x{2014}]' SKILL.md README.md install.sh uninstall.sh test.sh LICENSE; then
    echo "error: found em/en dash" >&2
    exit 1
fi

echo "3) Checking for leaked personal identifiers or secrets..."
if grep -rnE 'mattipaksula|matti\.paksula|unlost-matti|personal-oauth-518406|587054872955|GOCSPX-[A-Za-z0-9_-]{10,}' \
    SKILL.md README.md install.sh uninstall.sh; then
    echo "error: found personal identifier or real secret" >&2
    exit 1
fi

echo "4) Validating SKILL.md frontmatter and embedded Python snippets..."
python3 - <<'PY'
import pathlib, re

text = pathlib.Path("SKILL.md").read_text(encoding="utf-8")
m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
assert m, "SKILL.md missing YAML frontmatter"
fm = m.group(1)
assert re.search(r"^name:\s*gauth\s*$", fm, re.M), "frontmatter must define name: gauth"
assert re.search(r"^description:\s*", fm, re.M), "frontmatter must define description"

snippets = re.findall(r"python3 -c '\n(.*?)\n'", text, re.S)
assert len(snippets) >= 5, f"expected at least 5 python3 snippets, found {len(snippets)}"
for i, code in enumerate(snippets, 1):
    compile(code, f"SKILL.md:snippet-{i}", "exec")
print(f"ok: validated frontmatter and compiled {len(snippets)} Python snippets")
PY

echo "5) Testing install.sh and uninstall.sh in isolated HOME..."
TMP_HOME="$(mktemp -d)"
trap 'rm -rf "$TMP_HOME"' EXIT
mkdir -p "$TMP_HOME/.claude"
HOME="$TMP_HOME" ./install.sh
test "$(readlink -f "$TMP_HOME/.agents/skills/gauth")" = "$REPO_DIR"
test "$(readlink -f "$TMP_HOME/.claude/skills/gauth")" = "$REPO_DIR"
HOME="$TMP_HOME" ./install.sh
HOME="$TMP_HOME" ./uninstall.sh
test ! -e "$TMP_HOME/.agents/skills/gauth"
test ! -e "$TMP_HOME/.claude/skills/gauth"

echo "ALL TESTS PASSED"
