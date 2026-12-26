#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

RETENTION_COUNT=7
TEMP_ARCHIVE=""
RETENTION_LIST=""

cleanup() {
    if [[ -n "$TEMP_ARCHIVE" ]]; then rm -f -- "$TEMP_ARCHIVE"; fi
    if [[ -n "$RETENTION_LIST" ]]; then rm -f -- "$RETENTION_LIST"; fi
    return 0
}

trap cleanup EXIT

fail() {
    local message="$1"

    if [[ -n "${LOG_FILE:-}" ]]; then
        printf '[%s] ERROR: %s\n' \
            "$(date '+%Y-%m-%d %H:%M:%S')" "$message" |
            tee -a "$LOG_FILE" >&2
    else
        printf 'ERROR: %s\n' "$message" >&2
    fi

    exit 1
}

log() {
    printf '[%s] %s\n' \
        "$(date '+%Y-%m-%d %H:%M:%S')" "$*" |
        tee -a "$LOG_FILE"
}

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 SOURCE_DIRECTORY BACKUP_DIRECTORY"
    exit 1
fi

SOURCE_DIR="$1"
BACKUP_DIR="$2"

if [[ ! -d "$SOURCE_DIR" || ! -r "$SOURCE_DIR" || ! -x "$SOURCE_DIR" ]]; then
    fail "Source directory is missing or inaccessible."
fi

SOURCE_DIR=$(cd "$SOURCE_DIR" && pwd -P) ||
    fail "Cannot resolve source directory."

mkdir -p -- "$BACKUP_DIR" ||
    fail "Cannot create backup directory."

BACKUP_DIR=$(cd "$BACKUP_DIR" && pwd -P) ||
    fail "Cannot resolve backup directory."

case "$BACKUP_DIR/" in
    "$SOURCE_DIR/"*)
        fail "Backup directory must not be inside source directory."
        ;;
esac

SOURCE_NAME=$(basename "$SOURCE_DIR")

SAFE_SOURCE_NAME=$(printf '%s' "$SOURCE_NAME" |
    sed 's/[^A-Za-z0-9._-]/_/g')

LOG_FILE="$BACKUP_DIR/backup.log"

TIMESTAMP=$(date '+%Y-%m-%d_%H-%M-%S')

ARCHIVE="$BACKUP_DIR/backup_${TIMESTAMP}_${SAFE_SOURCE_NAME}.tar.gz"

counter=1

while [[ -e "$ARCHIVE" ]]; do
    ARCHIVE="$BACKUP_DIR/backup_${TIMESTAMP}_${counter}_${SAFE_SOURCE_NAME}.tar.gz"
    counter=$((counter + 1))
done

log "Starting backup: $SOURCE_DIR"

# Create a temporary archive inside the destination directory.
TEMP_ARCHIVE=$(mktemp "$BACKUP_DIR/.backup-tmp.XXXXXX") ||
    fail "Cannot create temporary archive."

# Create the archive without exposing an incomplete final archive.
if ! tar -czf "$TEMP_ARCHIVE" \
    -C "$(dirname "$SOURCE_DIR")" "$SOURCE_NAME"; then
    fail "Backup creation failed."
fi

# Verify archive integrity before publishing it.
if ! tar -tzf "$TEMP_ARCHIVE" > /dev/null; then
    fail "Backup integrity verification failed."
fi

# Atomically publish the completed archive.
mv -- "$TEMP_ARCHIVE" "$ARCHIVE" ||
    fail "Cannot move verified archive into place."

TEMP_ARCHIVE=""

log "Backup created and verified: $ARCHIVE"

# Find archives belonging to this source.
shopt -s nullglob
archives=("$BACKUP_DIR"/backup_*_"$SAFE_SOURCE_NAME".tar.gz)
shopt -u nullglob

# Keep the seven newest archives.
if (( ${#archives[@]} > RETENTION_COUNT )); then

    RETENTION_LIST=$(mktemp "$BACKUP_DIR/.retention-list.XXXXXX") ||
        fail "Cannot create temporary retention list."

    if ! ls -t "${archives[@]}" > "$RETENTION_LIST"; then
        fail "Cannot sort backup archives."
    fi

    count=0

    while IFS= read -r OLD_ARCHIVE; do
        count=$((count + 1))

        if (( count > RETENTION_COUNT )); then
            if rm -- "$OLD_ARCHIVE"; then
                log "Removed old backup: $(basename "$OLD_ARCHIVE")"
            else
                fail "Could not remove old backup: $OLD_ARCHIVE"
            fi
        fi
    done < "$RETENTION_LIST"

    rm -f -- "$RETENTION_LIST"
    RETENTION_LIST=""
fi

log "Backup operation completed successfully."
