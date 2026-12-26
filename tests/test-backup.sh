#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BACKUP_SCRIPT="$PROJECT_DIR/backup.sh"

TEST_ROOT=$(mktemp -d)
trap 'rm -rf "$TEST_ROOT"' EXIT

SOURCE="$TEST_ROOT/source"
DEST="$TEST_ROOT/backups"

mkdir -p "$SOURCE"
echo "Automated backup test" > "$SOURCE/example.txt"

get_permissions() {
    if stat -f '%Lp' "$1" >/dev/null 2>&1; then
        stat -f '%Lp' "$1"
    else
        stat -c '%a' "$1"
    fi
}

echo "Test 1: Create a backup"

"$BACKUP_SCRIPT" "$SOURCE" "$DEST"

ARCHIVE_COUNT=$(find "$DEST" -maxdepth 1 \
    -type f -name 'backup_*.tar.gz' | wc -l | tr -d ' ')

[[ "$ARCHIVE_COUNT" -eq 1 ]] || {
    echo "FAIL: Expected one backup, found $ARCHIVE_COUNT"
    exit 1
}

echo "PASS: Backup created"

echo "Test 2: Verify archive contents"

ARCHIVE=$(find "$DEST" -maxdepth 1 \
    -type f -name 'backup_*.tar.gz' | head -n 1)

tar -tzf "$ARCHIVE" | grep -q 'example.txt'

echo "PASS: Archive contains expected file"

echo "Test 3: Reject missing source"

if "$BACKUP_SCRIPT" "$TEST_ROOT/missing" "$DEST"; then
    echo "FAIL: Missing source was accepted"
    exit 1
fi

echo "PASS: Missing source rejected"

echo "Test 4: Verify secure archive permissions"

ARCHIVE_MODE=$(get_permissions "$ARCHIVE")

[[ "$ARCHIVE_MODE" == "600" ]] || {
    echo "FAIL: Archive permissions are $ARCHIVE_MODE instead of 600"
    exit 1
}

echo "PASS: Archive permissions are restricted"

echo "Test 5: Verify secure log permissions"

LOG_MODE=$(get_permissions "$DEST/backup.log")

[[ "$LOG_MODE" == "600" ]] || {
    echo "FAIL: Log permissions are $LOG_MODE instead of 600"
    exit 1
}

echo "PASS: Log permissions are restricted"

echo "Test 6: Reject backup destination inside source"

if "$BACKUP_SCRIPT" "$SOURCE" "$SOURCE/nested-backups"; then
    echo "FAIL: Backup inside source directory was accepted"
    exit 1
fi

echo "PASS: Nested backup destination rejected"

echo "Test 7: Verify temporary files are cleaned up"

TEMP_COUNT=$(find "$DEST" -maxdepth 1 -type f \
    \( -name '.backup-tmp.*' -o -name '.retention-list.*' \) | wc -l | tr -d ' ')

[[ "$TEMP_COUNT" -eq 0 ]] || {
    echo "FAIL: Temporary files remain"
    exit 1
}

echo "PASS: Temporary files cleaned up"

echo "Test 8: Retain seven backups"

for _ in {1..7}; do
    sleep 1
    "$BACKUP_SCRIPT" "$SOURCE" "$DEST" > /dev/null
done

ARCHIVE_COUNT=$(find "$DEST" -maxdepth 1 \
    -type f -name 'backup_*.tar.gz' | wc -l | tr -d ' ')

[[ "$ARCHIVE_COUNT" -eq 7 ]] || {
    echo "FAIL: Expected seven backups, found $ARCHIVE_COUNT"
    exit 1
}

echo "PASS: Seven-backup retention verified"

echo "All tests passed!"
