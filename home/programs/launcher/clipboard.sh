#!/usr/bin/env bash
set -uo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &>/dev/null && pwd)"
THEME="$DIR/clipboard_theme.rasi"

while true; do
	LIST="$(cliphist list)"

	if [ -z "$LIST" ]; then
		rofi -dmenu -no-custom -p "󰅍" -theme "$THEME" \
			-mesg "Clipboard history is empty" \
			</dev/null >/dev/null
		exit 0
	fi

	CHOICE="$(
		rofi -dmenu -no-custom \
			-p "󰅍" \
			-theme "$THEME" \
			-display-columns 2 \
			-kb-custom-1 "Control+Delete,Control+x" \
			-kb-custom-2 "Control+Shift+Delete" \
			-mesg "Enter: Copy  |  Ctrl+X / Ctrl+Del: Delete  |  Ctrl+Shift+Del: Clear All" \
			<<<"$LIST"
	)"
	STATUS=$?

	case "$STATUS" in
	0)
		# Decode to temp file first (binary-safe for images; never clobber clipboard on decode failure)
		if [ -n "$CHOICE" ]; then
			TMP_FILE="$(mktemp)"
			if printf '%s\n' "$CHOICE" | cliphist decode >"$TMP_FILE"; then
				wl-copy <"$TMP_FILE"
			fi
			rm -f "$TMP_FILE"
		fi
		exit 0
		;;
	10)
		# kb-custom-1: Delete selected entry and refresh list
		if [ -n "$CHOICE" ]; then
			printf '%s\n' "$CHOICE" | cliphist delete
		fi
		;;
	11)
		# kb-custom-2: Clear all history after confirmation (default: No)
		CONFIRM="$(
			printf 'No\nYes\n' | rofi -dmenu -no-custom \
				-p "󰎖" \
				-theme "$THEME" \
				-mesg "Clear all clipboard history?"
		)"
		if [ "$CONFIRM" = "Yes" ]; then
			cliphist wipe
			wl-copy --clear 2>/dev/null || true
			exit 0
		fi
		;;
	*)
		exit 0
		;;
	esac
done
