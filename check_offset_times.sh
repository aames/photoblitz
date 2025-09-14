#!/bin/bash

# Check OffsetTimeOriginal for all JPG files in a directory
# Usage: ./check_offset_times.sh /path/to/directory

if [ $# -ne 1 ]; then
    echo "Usage: $0 <directory_path>"
    exit 1
fi

DIRECTORY="$1"

if [ ! -d "$DIRECTORY" ]; then
    echo "Error: Directory '$DIRECTORY' does not exist."
    exit 1
fi

# Check if exiftool is available
if ! command -v exiftool &> /dev/null; then
    echo "Error: exiftool is not installed. Install with: brew install exiftool"
    exit 1
fi

echo "Checking OffsetTimeOriginal for JPG files in: $DIRECTORY"
echo ""
printf "%-50s %-20s\n" "Filename" "OffsetTimeOriginal"
printf "%-50s %-20s\n" "$(printf '%.0s-' {1..50})" "$(printf '%.0s-' {1..20})"

# Find all JPG files and check their offset times
find "$DIRECTORY" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | sort | while read -r file; do
    filename=$(basename "$file")
    offset_time=$(exiftool -s -s -s -OffsetTimeOriginal "$file" 2>/dev/null || echo "N/A")
    
    printf "%-50s %-20s\n" "$filename" "$offset_time"
done