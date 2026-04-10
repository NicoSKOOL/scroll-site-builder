#!/usr/bin/env bash
# extract-frames.sh — extract an MP4 into a zero-padded WebP frame sequence.
# Usage: extract-frames.sh <input.mp4> <output-dir> [fps] [max-width]
# Prints the final frame count as the last line of stdout.
#
# IMPORTANT: the -f image2 -c:v libwebp combo is REQUIRED. Using -q:v 85 alone
# makes ffmpeg produce a single animated .webp instead of a sequence.

set -euo pipefail

if [ "$#" -lt 2 ]; then
  echo "Usage: $0 <input.mp4> <output-dir> [fps] [max-width]" >&2
  exit 2
fi

INPUT=$1
OUTDIR=$2
FPS=${3:-}
MAXW=${4:-1920}

if [ ! -f "$INPUT" ]; then
  echo "ERROR: input file not found: $INPUT" >&2
  exit 1
fi

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "ERROR: ffmpeg not installed" >&2
  exit 1
fi

mkdir -p "$OUTDIR"
rm -f "$OUTDIR"/frame_*.webp

# Probe the source so we can keep its native frame rate by default
if command -v ffprobe >/dev/null 2>&1; then
  src_info=$(ffprobe -v error -select_streams v:0 \
    -show_entries stream=width,height,r_frame_rate,nb_frames \
    -of default=nw=1 "$INPUT" || true)
  echo "Source: $src_info" >&2
fi

# Build filter
if [ -n "$FPS" ]; then
  VF="fps=${FPS},scale=${MAXW}:-2"
else
  VF="scale=${MAXW}:-2"
fi

ffmpeg -hide_banner -loglevel error \
  -i "$INPUT" \
  -vf "$VF" \
  -vsync 0 \
  -f image2 \
  -c:v libwebp \
  -lossless 0 \
  -q:v 85 \
  -compression_level 6 \
  "$OUTDIR/frame_%04d.webp"

COUNT=$(find "$OUTDIR" -maxdepth 1 -type f -name 'frame_*.webp' | wc -l | tr -d ' ')

if [ "$COUNT" -lt 2 ]; then
  echo "ERROR: only $COUNT frames extracted — libwebp likely produced a single animated file." >&2
  echo "       Double-check that -f image2 -c:v libwebp are both present." >&2
  exit 1
fi

echo "Extracted $COUNT frames into $OUTDIR" >&2
# Machine-readable output on the last line
echo "$COUNT"
