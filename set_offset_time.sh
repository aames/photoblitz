#!/bin/bash

# Set OffsetTimeOriginal EXIF field for a JPG file
# Usage: ./set_offset_time.sh /path/to/file.jpg "+01:00"

if [ $# -ne 2 ]; then
    echo "Usage: $0 <file_path> <offset_time>"
    echo "Example: $0 /path/to/photo.jpg '+01:00'"
    echo "Example: $0 /path/to/photo.jpg '-05:00'"
    exit 1
fi

FILE_PATH="$1"
OFFSET_TIME="$2"

# Check if file exists
if [ ! -f "$FILE_PATH" ]; then
    echo "Error: File '$FILE_PATH' does not exist."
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

echo "Setting OffsetTimeOriginal to '$OFFSET_TIME' for: $(basename "$FILE_PATH")"

# Set the OffsetTimeOriginal field
exiftool -OffsetTimeOriginal="$OFFSET_TIME" -overwrite_original "$FILE_PATH"

if [ $? -eq 0 ]; then
    echo "✓ Successfully updated OffsetTimeOriginal"
    
    # Verify the change
    new_offset=$(exiftool -s -s -s -OffsetTimeOriginal "$FILE_PATH" 2>/dev/null || echo "N/A")
    echo "  Current OffsetTimeOriginal: $new_offset"
else
    echo "✗ Failed to update OffsetTimeOriginal"
    exit 1
fi