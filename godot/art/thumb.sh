#!/bin/sh
# Turns a film still into a level's card picture: sh art/thumb.sh <id> <still> [WxH+X+Y crop of a 16:9 part]
crop="${3:-1920x1080+0+0}"
magick "$2" -crop "$crop" +repage -resize 204x117^ -gravity center -extent 204x117 -modulate 104,112 \
	\( -size 204x117 xc:none -fill white -draw "roundrectangle 0,0 203,116 26,26" \) -alpha off -compose CopyOpacity -composite -depth 8 "front/ui/levels/$1.png"
