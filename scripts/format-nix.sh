#!/run/current-system/sw/bin/bash
# Format or check every tracked Nix file. One place owns the file list.
#
# Usage:
#   ./scripts/format-nix.sh            # rewrite files in place
#   ./scripts/format-nix.sh --check    # exit non-zero when a file is unformatted

set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo_root"

mapfile -t files < <(git ls-files '*.nix')

if [[ ${#files[@]} -eq 0 ]]; then
    echo "no tracked Nix files found" >&2
    exit 1
fi

if [[ "${1:-}" == "--check" ]]; then
    nixfmt --check "${files[@]}"
else
    nixfmt "${files[@]}"
fi
