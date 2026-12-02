#!/usr/bin/env bash

set -euo pipefail

input="$HOME/Downloads/$1"
output="$HOME/Downloads/output.mp3"

tmpdir=$(mktemp -d -p ~/Downloads)
trap 'rm -rf "$tmpdir"' EXIT

artwork="$tmpdir/artwork.png"
cropped="$tmpdir/cropped.jpg"

# Extract embedded artwork
ffmpeg -v error -y -i "$input" \
  -map 0:v:0 -frames:v 1 "$artwork"

# Detect black borders
# NOTE: cropdetect's "skip" defaults to 2 in FFmpeg >= 9; with a single-frame
# artwork that would skip our only frame, so force skip=0. The "|| true" keeps
# a no-match grep from killing the script under `set -euo pipefail`, letting
# the "no crop detected" fallback below run.
crop=$(
  { ffmpeg -hide_banner -i "$artwork" \
      -vf "cropdetect=limit=0.02:round=2:reset=0:skip=0" \
      -frames:v 10 -f null - 2>&1 |
      grep -oE 'crop=[0-9]+:[0-9]+:[0-9]+:[0-9]+' |
      tail -1 | cut -d= -f2 || true; }
)

if [[ -z "$crop" ]]; then
  echo "No crop detected; using original dimensions."
  read -r width height < <(
    ffprobe -v error -select_streams v:0 \
      -show_entries stream=width,height \
      -of csv=p=0:s=' ' "$artwork"
  )
  crop="$width:$height:0:0"
fi

IFS=: read -r w h x y <<<"$crop"

# Centre-crop detected content to a square
size=$((w < h ? w : h))
x=$((x + (w - size) / 2))
y=$((y + (h - size) / 2))

echo "Detected crop: $crop"
echo "Final crop: $size:$size:$x:$y"

# Create cropped artwork
ffmpeg -v error -y -i "$artwork" \
  -vf "crop=$size:$size:$x:$y" \
  -frames:v 1 -q:v 2 "$cropped"

# Replace artwork, copying audio without re-encoding
ffmpeg -v error -y \
  -i "$input" -i "$cropped" \
  -map 0:a:0 -map 1:v:0 \
  -map_metadata 0 \
  -c:a copy -c:v mjpeg \
  -disposition:v attached_pic \
  -id3v2_version 3 \
  -metadata:s:v title="Album cover" \
  -metadata:s:v comment="Cover (front)" \
  "$output"

echo "Saved: $output"
