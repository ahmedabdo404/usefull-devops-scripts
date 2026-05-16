#!/usr/bin/env bash
FILENAME="$1"

if [ -z "$FILENAME" ]; then
        echo "Error: no argument inserted"
        echo "Usage: $0 file.txt"
        exit 1
fi

if [[ "$FILENAME" != *.txt ]]; then
	echo "file is not in txt format, use file in txt format as an argument"
	exit 1
fi


while IFS= read -r line; do
	# Check 1: Skip empty lines (zero-length)
if [ [ -z "$line" ] ]; then
		continue
	fi

	# Check 2: Skip lines starting with # (comments)
	if [[ "$line" == \#* ]]; then
		echo "Skipping comment: $line"
	continue
	fi
	
	# valid server entry
	echo "Pinging server: $line"
	ping -c 1 "$line"

	echo "-----------------------------"
done < "$FILENAME"
