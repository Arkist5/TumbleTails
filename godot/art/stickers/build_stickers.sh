#!/bin/sh
# Turns the photographs from shoot_stickers.gd into die-cut stickers: a coloured badge with rays, the animal
# leaning out of it, a white edge all round. Needs ImageMagick. sh art/stickers/build_stickers.sh [ids]   (from godot/)
set -e
out=front/stickers/art
if [ "${1-}" = ports ]; then out=front/ui/ports; fi
mkdir -p $out shots/stickers/tmp
hue_of() { grep "id = &\"$1\"" front/stickers/sticker_book.gd | sed 's/.*hue = "\([0-9a-f]*\)".*/\1/'; }
make() {
	id=$1; hue=${3:-$(hue_of "$id")}; t=shots/stickers/tmp/$id
	case $2 in
	0) shape="<circle cx='256' cy='268' r='196'/>" ;;
	1) shape="<rect x='66' y='84' width='380' height='368' rx='96'/>" ;;
	2) shape="<path d='M256 56 L310 98 L378 92 L396 158 L456 192 L432 256 L458 318 L398 354 L380 420 L312 416 L256 460 L200 416 L132 420 L114 354 L54 318 L80 256 L56 192 L116 158 L134 92 L202 98 Z' stroke-linejoin='round' stroke-width='26' stroke='#H'/>" ;;
	3) shape="<path d='M256 74 Q300 62 440 92 Q462 330 256 466 Q50 330 72 92 Q212 62 256 74 Z' stroke-linejoin='round' stroke-width='18' stroke='#H'/>" ;;
	esac
	shape=$(echo "$shape" | sed "s/#H/#$hue/")
	rays=""
	for turn in 0 30 60 90 120 150 180 210 240 270 300 330; do rays="$rays<path d='M256 300 L214 -260 L298 -260 Z' transform='rotate($turn 256 300)'/>"; done
	echo "<svg xmlns='http://www.w3.org/2000/svg' width='512' height='512'><defs><clipPath id='c'>$shape</clipPath></defs><g fill='#$hue'>$shape</g><g clip-path='url(#c)' fill='#ffffff' fill-opacity='0.28'>$rays</g></svg>" > $t.svg
	# The animal fills the badge and sticks out at the top; the badge hides what hangs below its lower edge.
	magick shots/stickers/$id.png -trim +repage -resize 404x404 $t.a.png
	magick -background none $t.svg $t.b.png
	magick -size 512x512 xc:none $t.b.png -composite $t.a.png -gravity center -geometry +0+0 -composite $t.c.png
	# White die-cut edge, then a thin navy line so it holds on pale paper.
	magick $t.c.png \( +clone -alpha extract -threshold 40% -morphology Dilate Disk:13 -blur 0x1.2 -background white -alpha shape \) +swap -background none -composite $t.d.png
	magick $t.d.png \( +clone -alpha extract -morphology Dilate Disk:2.5 -blur 0x0.8 -background '#c3cfdd' -alpha shape \) +swap -background none -composite -resize 384x384 -depth 8 $out/$id.png
}
# The map souvenirs share the die and paper with the sticker book.
if [ "${1-}" = ports ]; then
	make port_bakery 0 f67d9e
	make port_express 3 577cdd
	make port_bay 2 15bba8
	make port_factory 1 f8ae3d
	make port_throne 2 a36cde
	make port_globe 0 5fb9ea
	exit
fi
n=0
for id in $(grep -o "id = &\"[a-z_]*\"" front/stickers/sticker_book.gd | sed 's/.*"\([a-z_]*\)"/\1/'); do
	case " $* " in "  "|*" $id "*) make $id $((n % 4)) & ;; esac
	n=$((n + 1)); [ $((n % 8)) = 0 ] && wait
done
wait
