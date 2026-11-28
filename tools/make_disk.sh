#!/bin/sh
# Build the bootable 720K QUANOID floppy image from scratch with mtools.
#
# Usage: make_disk.sh <prg> <out.st> [extra-dir]
#
# Image layout:
#   ::QUANOID.PRG        - the game, for double-click boot from the desktop
#   ::AUTO/QUANOID.PRG   - the same PRG, for AUTO-folder autoboot
#   ::CONTROLS.TXT, ::README.TXT, etc. - any control/readme files from
#       extra-dir, kept loose in the root next to the PRG
#   ::DATA/...            - every other file found in extra-dir, with its
#       sub-path under extra-dir preserved under DATA/
#
# extra-dir (default: releases/extra, if it exists) is a staging folder for
# anything besides the compiled PRG that should ship on the disk. It starts
# out empty/absent; drop files in there and they are sorted automatically on
# the next build - no Makefile or script changes needed.
set -e

PRG="$1"
IMG="$2"
EXTRA="${3:-releases/extra}"

if [ -z "$PRG" ] || [ -z "$IMG" ]; then
    echo "usage: $0 <prg> <out.st> [extra-dir]" >&2
    exit 1
fi

rm -f "$IMG"
# 80 tracks x 2 heads x 9 sectors/track x 512 bytes = 737280 bytes (720K),
# the standard Atari ST double-sided floppy format.
mformat -i "$IMG" -C -t 80 -h 2 -s 9 -v QUANOID ::
mmd -i "$IMG" ::AUTO
mcopy -i "$IMG" "$PRG" ::QUANOID.PRG
mcopy -i "$IMG" "$PRG" ::AUTO/QUANOID.PRG

if [ -d "$EXTRA" ]; then
    find "$EXTRA" -type f | while IFS= read -r f; do
        rel=$(echo "$f" | sed "s|^$EXTRA/||")
        base=$(basename "$f")
        case "$base" in
            [Cc][Oo][Nn][Tt][Rr][Oo][Ll][Ss]*|[Rr][Ee][Aa][Dd][Mm][Ee]*)
                # controls/readme files stay loose in the root
                mcopy -i "$IMG" "$f" "::$base"
                ;;
            *)
                # everything else goes under DATA/, mirroring its
                # sub-directory under extra-dir
                dir=$(dirname "$rel")
                path="DATA"
                mmd -i "$IMG" "::$path" 2>/dev/null || true
                if [ "$dir" != "." ]; then
                    oldifs=$IFS
                    IFS=/
                    for d in $dir; do
                        path="$path/$d"
                        mmd -i "$IMG" "::$path" 2>/dev/null || true
                    done
                    IFS=$oldifs
                fi
                mcopy -i "$IMG" "$f" "::$path/$base"
                ;;
        esac
    done
fi
