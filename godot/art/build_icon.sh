#!/bin/sh
# Builds front/icon.png and front/icon.ico from a photograph of Biscuit. Needs Godot and ImageMagick.
# GODOT=/path/to/godot sh art/build_icon.sh   (from the godot folder)
set -e
mkdir -p shots
"$GODOT" --path . --resolution 1024x1024 -s art/shoot_icon.gd </dev/null
rays=""
for turn in 0 30 60 90 120 150 180 210 240 270 300 330; do
	rays="$rays <path d='M512 560 L380 -900 L644 -900 Z' transform='rotate($turn 512 560)'/>"
done
cat > shots/badge.svg <<S
<svg xmlns='http://www.w3.org/2000/svg' width='1024' height='1024'><rect width='1024' height='1024' fill='#35b8e6'/><g fill='#7fdcf5'>$rays</g></svg>
S
cat > shots/mask.svg <<S
<svg xmlns='http://www.w3.org/2000/svg' width='1024' height='1024'><rect x='24' y='24' width='976' height='976' rx='220' fill='#fff'/></svg>
S
cat > shots/edge.svg <<S
<svg xmlns='http://www.w3.org/2000/svg' width='1024' height='1024'><rect x='40' y='40' width='944' height='944' rx='206' fill='none' stroke='#fff5de' stroke-width='32'/></svg>
S
magick shots/badge.svg \( shots/icon_face.png -resize 1024x1024 \) -composite \
	\( -background none shots/mask.svg -alpha extract \) -alpha off -compose CopyOpacity -composite \
	\( -background none shots/edge.svg \) -compose Over -composite -resize 512x512 -depth 8 front/icon.png
magick front/icon.png -define icon:auto-resize=256,128,64,48,32,16 front/icon.ico
