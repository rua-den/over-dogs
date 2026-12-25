#!/bin/sh
# Run using ImageMagick 7 with libwebp: sh export.sh
# Runtime has no build step; the four ready-to-serve WebPs are committed.
set -eu
cd "$(dirname "$0")"
for stage in ngo-tre bo-muong ben-nuoc dau-lang; do
  magick "sources/$stage.jpg" -alpha off -colorspace sRGB -filter Catrom -resize 640x640 -strip -quality 90 -define webp:method=6 "$stage.webp"
done
