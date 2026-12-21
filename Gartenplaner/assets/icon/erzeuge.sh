#!/bin/sh
# Erzeugt aus den SVGs die Symbole für alle Plattformen (braucht rsvg-convert und ImageMagick).
# Aufruf aus diesem Ordner:  sh erzeuge.sh
set -e
cd "$(dirname "$0")"
rsvg-convert -w 192 -h 192 gartenplaner.svg -o gartenplaner_192.png                         # Android klassisch
rsvg-convert -w 432 -h 432 gartenplaner_vordergrund.svg -o gartenplaner_vordergrund_432.png  # Android adaptiv
rsvg-convert -w 432 -h 432 gartenplaner_hintergrund.svg -o gartenplaner_hintergrund_432.png
rsvg-convert -w 432 -h 432 gartenplaner_einfarbig.svg -o gartenplaner_einfarbig_432.png
rsvg-convert -w 256 -h 256 gartenplaner.svg -o ../../../packaging/linux/gartenplaner.png     # Linux (AppImage, Arch)
for g in 16 24 32 48 64 128 256; do rsvg-convert -w $g -h $g gartenplaner.svg -o /tmp/gp_ico_$g.png; done
magick /tmp/gp_ico_16.png /tmp/gp_ico_24.png /tmp/gp_ico_32.png /tmp/gp_ico_48.png /tmp/gp_ico_64.png \
	/tmp/gp_ico_128.png /tmp/gp_ico_256.png gartenplaner.ico                                    # Windows
rm -f /tmp/gp_ico_*.png
echo fertig
