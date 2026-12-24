#!/bin/sh
# Erzeugt aus den SVGs die Symbole für alle Plattformen (braucht rsvg-convert, ImageMagick und Python mit Pillow).
# Aufruf:  sh Sinus-Simulation2/assets/icon/erzeuge.sh
set -e
cd "$(dirname "$0")"
N=sinus_wellen_simulation
T="$(mktemp -d)"
rsvg-convert -w 192 -h 192 $N.svg -o ${N}_192.png                          # Android klassisch
rsvg-convert -w 432 -h 432 ${N}_vordergrund.svg -o ${N}_vordergrund_432.png  # Android adaptiv
rsvg-convert -w 432 -h 432 ${N}_hintergrund.svg -o ${N}_hintergrund_432.png
rsvg-convert -w 432 -h 432 ${N}_einfarbig.svg -o ${N}_einfarbig_432.png
rsvg-convert -w 256 -h 256 $N.svg -o ../../../packaging/linux/$N.png        # Linux (AppImage, Arch)
for g in 16 24 32 48 64 128 256; do rsvg-convert -w $g -h $g $N.svg -o "$T/$g.png"; done
magick "$T/16.png" "$T/24.png" "$T/32.png" "$T/48.png" "$T/64.png" "$T/128.png" "$T/256.png" $N.ico  # Windows
rsvg-convert -w 1024 -h 1024 $N.svg -o "$T/1024.png"
python3 -c "import sys; from PIL import Image; Image.open(sys.argv[1]).save(sys.argv[2])" "$T/1024.png" $N.icns  # macOS
rm -rf "$T"
echo fertig
