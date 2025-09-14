#!/bin/bash

# Set OffsetTimeOriginal EXIF field for all JPG files in a directory
# Usage: ./set_offset_time_bulk.sh /path/to/directory "+01:00"

if [ $# -ne 2 ]; then
    echo "Usage: $0 <directory_path> <offset_time>"
    echo "Example: $0 /path/to/photos '+01:00'"
    echo "Example: $0 /path/to/photos '-05:00'"
    exit 1
fi

DIRECTORY="$1"
OFFSET_TIME="$2"

# Check if directory exists
if [ ! -d "$DIRECTORY" ]; then
    echo "Error: Directory '$DIRECTORY' does not exist."
    exit 1
fi

# Check if exiftool is available
if ! command -v exiftool &> /dev/null; then
    echo "Error: exiftool is not installed. Install with: brew install exiftool"
    exit 1
fi

# Validate offset format (should be like +01:00 or -05:00)
if ! echo "$OFFSET_TIME" | grep -E '^[+-][0-9]{2}:[0-9]{2}$' > /dev/null; then
    echo "Error: Offset time must be in format '+HH:MM' or '-HH:MM' (e.g., '+01:00', '-05:00')"
    exit 1
fi

# Count JPG files first
file_count=$(find "$DIRECTORY" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | wc -l)

if [ "$file_count" -eq 0 ]; then
    echo "No JPG files found in '$DIRECTORY'"
    exit 0
fi

echo "Setting OffsetTimeOriginal to '$OFFSET_TIME' for $file_count JPG files in: $DIRECTORY"
echo ""

# Process all JPG files
success_count=0
error_count=0

find "$DIRECTORY" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | sort | while read -r file; do
    filename=$(basename "$file")
    echo -n "Processing: $filename... "
    
    # Set the OffsetTimeOriginal field
    if exiftool -OffsetTimeOriginal="$OFFSET_TIME" -overwrite_original "$file" > /dev/null 2>&1; then
        echo "✓"
        ((success_count++))
    else
        echo "✗ FAILED"
        ((error_count++))
    fi
done

echo ""
echo "Completed processing $file_count files"
echo "Use ./check_offset_times.sh '$DIRECTORY' to verify the changes"