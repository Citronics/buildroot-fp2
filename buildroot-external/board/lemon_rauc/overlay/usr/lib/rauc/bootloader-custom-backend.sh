#!/bin/sh
# RAUC custom bootloader backend: keeps the slot state that boot.scr reads,
# bootstate.txt on the first partition of the image (FAT, mounted on
# /mnt/bootstate). Same variables and meaning as RAUC's U-Boot backend:
# BOOT_ORDER lists the slots by priority, BOOT_<slot>_LEFT the boot attempts
# left to each (3 for a good slot, 0 for a bad one).
set -eu

STATE=/mnt/bootstate/bootstate.txt

load() {
	BOOT_ORDER="A B"
	BOOT_A_LEFT=3
	BOOT_B_LEFT=3
	[ -f "$STATE" ] || return 0
	# U-Boot's "env export -t" ends the file with a NUL
	eval "$(tr -d '\000' < "$STATE" |
		sed -n -E "s/^(BOOT_ORDER|BOOT_[AB]_LEFT)=([AB 0-9]*)$/\1='\2'/p")"
}

save() {
	printf 'BOOT_A_LEFT=%s\nBOOT_B_LEFT=%s\nBOOT_ORDER=%s\n' \
		"$BOOT_A_LEFT" "$BOOT_B_LEFT" "$BOOT_ORDER" > "$STATE.new"
	sync
	mv "$STATE.new" "$STATE"
	sync
}

check_slot() {
	case "${1:-}" in
	A|B) ;;
	*) echo "bootloader-custom-backend: invalid slot '${1:-}'" >&2; exit 1 ;;
	esac
}

left() { eval "echo \$BOOT_$1_LEFT"; }
set_left() { eval "BOOT_$1_LEFT=$2"; }

load
case "${1:-}" in
get-primary)
	for slot in $BOOT_ORDER; do
		if [ "$(left "$slot")" -gt 0 ]; then
			echo "$slot"
			exit 0
		fi
	done
	exit 1
	;;
set-primary)
	check_slot "${2:-}"
	other=A
	[ "$2" = A ] && other=B
	BOOT_ORDER="$2 $other"
	set_left "$2" 3
	save
	;;
get-state)
	check_slot "${2:-}"
	if [ "$(left "$2")" -gt 0 ]; then echo good; else echo bad; fi
	;;
set-state)
	check_slot "${2:-}"
	case "${3:-}" in
	good) set_left "$2" 3 ;;
	bad) set_left "$2" 0 ;;
	*) echo "bootloader-custom-backend: invalid state '${3:-}'" >&2; exit 1 ;;
	esac
	save
	;;
get-current)
	sed -n 's/.*rauc\.slot=\([AB]\).*/\1/p' /proc/cmdline
	;;
*)
	echo "usage: $0 get-primary | set-primary SLOT | get-state SLOT | set-state SLOT good|bad | get-current" >&2
	exit 1
	;;
esac
