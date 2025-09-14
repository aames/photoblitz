#!/bin/bash

# Extract EXIF timestamps from JPG files in a directory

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

echo "Extracting EXIF timestamps from JPG files in: $DIRECTORY"
echo ""
echo "All timestamp fields (Apple Photos might use any of these):"
echo ""
printf "%-25s %-20s %-20s %-20s %-20s %-20s %-20s %-20s %-20s %-20s\n" "Filename" "DateTimeOriginal" "DateTime" "DateTimeDigitized" "CreateDate" "FileModifyDate" "GPSDateTime" "ContentCreateDate" "MediaCreateDate" "TrackCreateDate"
printf "%-25s %-20s %-20s %-20s %-20s %-20s %-20s %-20s %-20s %-20s\n" "$(printf '%.0s-' {1..25})" "$(printf '%.0s-' {1..20})" "$(printf '%.0s-' {1..20})" "$(printf '%.0s-' {1..20})" "$(printf '%.0s-' {1..20})" "$(printf '%.0s-' {1..20})" "$(printf '%.0s-' {1..20})" "$(printf '%.0s-' {1..20})" "$(printf '%.0s-' {1..20})" "$(printf '%.0s-' {1..20})"

# Create CSV file
CSV_FILE="$DIRECTORY/exif_timestamps.csv"
echo "Filename,DateTimeOriginal,DateTime,DateTimeDigitized,CreateDate,FileModifyDate,GPSDateTime,ContentCreateDate,MediaCreateDate,TrackCreateDate,FullPath" > "$CSV_FILE"

# Find all JPG files and process them
find "$DIRECTORY" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | sort | while read -r file; do
    filename=$(basename "$file")
    
    # Extract ALL possible timestamps that Apple Photos might use
    datetime_original=$(exiftool -s -s -s -DateTimeOriginal "$file" 2>/dev/null || echo "N/A")
    datetime=$(exiftool -s -s -s -DateTime "$file" 2>/dev/null || echo "N/A")
    datetime_digitized=$(exiftool -s -s -s -DateTimeDigitized "$file" 2>/dev/null || echo "N/A")
    create_date=$(exiftool -s -s -s -CreateDate "$file" 2>/dev/null || echo "N/A")
    file_modify_date=$(exiftool -s -s -s -FileModifyDate "$file" 2>/dev/null || echo "N/A")
    
    # GPS and other timestamps Apple Photos might prioritize
    gps_datetime=$(exiftool -s -s -s -GPSDateTime "$file" 2>/dev/null || echo "N/A")
    content_create_date=$(exiftool -s -s -s -ContentCreateDate "$file" 2>/dev/null || echo "N/A")
    media_create_date=$(exiftool -s -s -s -MediaCreateDate "$file" 2>/dev/null || echo "N/A")
    track_create_date=$(exiftool -s -s -s -TrackCreateDate "$file" 2>/dev/null || echo "N/A")
    
    # Check subsecond timestamps that might affect ordering
    subsec_time_original=$(exiftool -s -s -s -SubSecTimeOriginal "$file" 2>/dev/null || echo "N/A")
    subsec_time_digitized=$(exiftool -s -s -s -SubSecTimeDigitized "$file" 2>/dev/null || echo "N/A")
    
    # Timezone information that Apple Photos might use
    offset_time=$(exiftool -s -s -s -OffsetTime "$file" 2>/dev/null || echo "N/A")
    offset_time_original=$(exiftool -s -s -s -OffsetTimeOriginal "$file" 2>/dev/null || echo "N/A")
    offset_time_digitized=$(exiftool -s -s -s -OffsetTimeDigitized "$file" 2>/dev/null || echo "N/A")
    timezone=$(exiftool -s -s -s -TimeZone "$file" 2>/dev/null || echo "N/A")
    gps_timezone=$(exiftool -s -s -s -GPSTimeStamp "$file" 2>/dev/null || echo "N/A")
    
    # Print to table
    printf "%-25s %-20s %-20s %-20s %-20s %-20s %-20s %-20s %-20s %-20s\n" "$filename" "$datetime_original" "$datetime" "$datetime_digitized" "$create_date" "$file_modify_date" "$gps_datetime" "$content_create_date" "$media_create_date" "$track_create_date"
    
    # Add to CSV
    echo "\"$filename\",\"$datetime_original\",\"$datetime\",\"$datetime_digitized\",\"$create_date\",\"$file_modify_date\",\"$gps_datetime\",\"$content_create_date\",\"$media_create_date\",\"$track_create_date\",\"$file\"" >> "$CSV_FILE"
done

echo ""
echo "Results saved to: $CSV_FILE"
echo ""

# Detailed analysis of ContentCreateDate formats (matching Finder behavior)
echo "=== CONTENT CREATE DATE ANALYSIS ==="
find "$DIRECTORY" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | sort | while read -r file; do
    filename=$(basename "$file")
    content_create_date=$(exiftool -s -s -s -ContentCreateDate "$file" 2>/dev/null || echo "N/A")
    
    # Get additional detail about the ContentCreateDate field
    content_create_details=$(exiftool -ContentCreateDate "$file" 2>/dev/null | grep "Content Create Date" || echo "No ContentCreateDate found")
    
    echo "File: $filename"
    echo "  Raw ContentCreateDate: $content_create_date"
    echo "  Full EXIF entry: $content_create_details"
    echo ""
done
echo ""

# Timezone analysis - could explain Apple Photos ordering differences
echo "=== TIMEZONE ANALYSIS ==="
find "$DIRECTORY" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | sort | while read -r file; do
    filename=$(basename "$file")
    datetime_original=$(exiftool -s -s -s -DateTimeOriginal "$file" 2>/dev/null || echo "N/A")
    offset_time_original=$(exiftool -s -s -s -OffsetTimeOriginal "$file" 2>/dev/null || echo "N/A")
    offset_time=$(exiftool -s -s -s -OffsetTime "$file" 2>/dev/null || echo "N/A")
    timezone=$(exiftool -s -s -s -TimeZone "$file" 2>/dev/null || echo "N/A")
    
    echo "File: $filename"
    echo "  DateTimeOriginal: $datetime_original"
    echo "  OffsetTimeOriginal: $offset_time_original"
    echo "  OffsetTime: $offset_time"
    echo "  TimeZone: $timezone"
    
    # Calculate UTC time if offset is available
    if [ "$offset_time_original" != "N/A" ] && [ "$datetime_original" != "N/A" ]; then
        echo "  → With timezone: $datetime_original $offset_time_original"
    fi
    echo ""
done
echo ""

# Check filename order vs all timestamp field orders
echo "=== ORDER CHECKS ==="

# Get files in filename order
filename_order=$(find "$DIRECTORY" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | sort | while read -r file; do basename "$file"; done)

# Function to check order match
check_timestamp_order() {
    local field_name="$1"
    local exif_field="$2"
    
    temp_file=$(mktemp)
    find "$DIRECTORY" -maxdepth 1 -type f \( -iname "*.jpg" -o -iname "*.jpeg" \) | while read -r file; do
        filename=$(basename "$file")
        timestamp=$(exiftool -s -s -s -"$exif_field" "$file" 2>/dev/null || echo "0000:00:00 00:00:00")
        echo "$timestamp|$filename"
    done | sort > "$temp_file"
    
    timestamp_order=$(cat "$temp_file" | cut -d'|' -f2)
    rm "$temp_file"
    
    if [ "$filename_order" = "$timestamp_order" ]; then
        echo "✓ File order matches $field_name order"
    else
        echo "⚠ File order does NOT match $field_name order"
    fi
}

# Check all timestamp fields
check_timestamp_order "DateTimeOriginal" "DateTimeOriginal"
check_timestamp_order "DateTime" "DateTime"
check_timestamp_order "DateTimeDigitized" "DateTimeDigitized"
check_timestamp_order "CreateDate" "CreateDate"
check_timestamp_order "FileModifyDate" "FileModifyDate"
check_timestamp_order "GPSDateTime" "GPSDateTime"
check_timestamp_order "ContentCreateDate" "ContentCreateDate"
check_timestamp_order "MediaCreateDate" "MediaCreateDate"
check_timestamp_order "TrackCreateDate" "TrackCreateDate"