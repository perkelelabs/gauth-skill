#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_NAME="gauth"

unlink_skill() {
    local dest="$1/$SKILL_NAME"
    if [[ -L "$dest" ]]; then
        local current
        current="$(readlink -f "$dest" || true)"
        if [[ "$current" == "$REPO_DIR" ]]; then
            rm -f "$dest"
            echo "removed: $dest"
        else
            echo "skip: $dest points to $current (not $REPO_DIR)"
        fi
    fi
}

unlink_skill "$HOME/.agents/skills"
unlink_skill "$HOME/.claude/skills"
