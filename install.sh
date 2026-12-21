#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SKILL_NAME="gauth"

link_skill() {
    local target_root="$1"
    mkdir -p "$target_root"
    local dest="$target_root/$SKILL_NAME"
    if [[ -L "$dest" ]]; then
        local current
        current="$(readlink -f "$dest" || true)"
        if [[ "$current" == "$REPO_DIR" ]]; then
            echo "ok: $dest already points to $REPO_DIR"
            return 0
        fi
        ln -sfn "$REPO_DIR" "$dest"
        echo "updated: $dest -> $REPO_DIR"
    elif [[ -e "$dest" ]]; then
        echo "error: $dest exists and is not a symlink; remove it first" >&2
        return 1
    else
        ln -s "$REPO_DIR" "$dest"
        echo "installed: $dest -> $REPO_DIR"
    fi
}

link_skill "$HOME/.agents/skills"
if [[ -d "$HOME/.claude" ]]; then
    link_skill "$HOME/.claude/skills"
fi
