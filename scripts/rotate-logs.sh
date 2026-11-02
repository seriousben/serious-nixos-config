#!/run/current-system/sw/bin/bash
# Keep launchd maintenance logs from growing without bound.
#
# For each file larger than the threshold, keep one previous copy beside it as
# <file>.1 and truncate the original in place. Truncating in place matters:
# launchd holds the file descriptor open for StandardErrorPath/StandardOutPath,
# so a rename would send later writes to the old file and leave nothing at the
# expected path.
#
# Usage: ./scripts/rotate-logs.sh [OPTIONS] FILE...
#
# OPTIONS:
#     --max-size SIZE   Rotate files larger than SIZE. Accepts K, M, G suffixes.
#                       Default: 1M
#     --dry-run         Show what would be rotated without touching files
#     --verbose         Show detailed output
#     --help            Show this help message

set -euo pipefail

SCRIPT_NAME="rotate-logs"
MAX_SIZE="1M"
DRY_RUN=false
VERBOSE=false

usage() {
    cat << EOF
Usage: $0 [OPTIONS] FILE...

Rotate log files larger than a size threshold. Keeps one previous copy as
<file>.1 and truncates the original in place.

OPTIONS:
    --max-size SIZE   Rotate files larger than SIZE (K, M, G suffix). Default: 1M
    --dry-run         Show what would be rotated without touching files
    --verbose         Show detailed output
    --help            Show this help message
EOF
}

log() {
    echo "[$SCRIPT_NAME] $*" >&2
}

verbose_log() {
    if [[ "$VERBOSE" == "true" ]]; then
        log "$@"
    fi
}

# Convert a size like 1M or 512K to bytes.
parse_size() {
    local value="${1^^}"
    local number suffix
    number="$(echo "${value%[KMG]}" | tr -d ' ')"
    suffix="${value: -1}"

    if [[ ! "$number" =~ ^[0-9]+$ ]]; then
        log "ERROR: invalid size: $1"
        exit 1
    fi

    case "$suffix" in
        K) echo $((number * 1024)) ;;
        M) echo $((number * 1024 * 1024)) ;;
        G) echo $((number * 1024 * 1024 * 1024)) ;;
        [0-9]) echo "$number" ;;
        *)
            log "ERROR: invalid size suffix in: $1"
            exit 1
            ;;
    esac
}

files=()
while [[ $# -gt 0 ]]; do
    case $1 in
        --max-size)
            MAX_SIZE="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --verbose)
            VERBOSE=true
            shift
            ;;
        --help)
            usage
            exit 0
            ;;
        -*)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
        *)
            files+=("$1")
            shift
            ;;
    esac
done

if [[ ${#files[@]} -eq 0 ]]; then
    log "ERROR: no files given"
    usage >&2
    exit 1
fi

max_bytes="$(parse_size "$MAX_SIZE")"
rotated=0

for file in "${files[@]}"; do
    if [[ ! -f "$file" ]]; then
        verbose_log "Skipping missing file: $file"
        continue
    fi

    size="$(wc -c < "$file" | tr -d ' ')"
    if (( size <= max_bytes )); then
        verbose_log "Under threshold ($size bytes): $file"
        continue
    fi

    if [[ "$DRY_RUN" == "true" ]]; then
        log "DRY RUN: would rotate $file ($size bytes)"
    else
        cp "$file" "$file.1"
        : > "$file"
        verbose_log "Rotated $file ($size bytes) to $file.1"
    fi
    rotated=$((rotated + 1))
done

log "Rotated $rotated file(s) over $MAX_SIZE"
