#!/usr/bin/env bash
# Render the Wait Sign app and push it to your Tidbyt (or a Tronbyt server).
# Note: on 2026-12-05 the official Tidbyt push API was failing with an
# expired-certificate error on Tidbyt's side. If you moved the Tidbyt to a
# self-hosted Tronbyt server, set TRONBYT_URL (for example
# http://192.168.1.50:8000) and use the token and device ID from that server.
# Run it by hand once to test, then every 10 minutes from cron (see README).
#
# Your Tidbyt API token and device ID come from the Tidbyt phone app:
#   Settings > General > Get API key
# Keep them out of this file. Put them in your shell profile or in
# ~/.tidbyt-waitsign (two lines, see README), which this script reads.

set -euo pipefail
cd "$(dirname "$0")"

if [ -f "$HOME/.tidbyt-waitsign" ]; then
  # shellcheck disable=SC1091
  source "$HOME/.tidbyt-waitsign"
fi
: "${TIDBYT_API_TOKEN:?Set TIDBYT_API_TOKEN (see README)}"
: "${TIDBYT_DEVICE_ID:?Set TIDBYT_DEVICE_ID (see README)}"

# ----- Your rides and trip (edit these) -----
RIDE1="b2260923-9315-40fd-9c6b-44dd811dbe64"; LABEL1="SPACE MTN"
RIDE2="9d4d5229-7142-44b6-b4fb-528920969a2c"; LABEL2="7 DWARFS"
RIDE3="86a41273-5f15-4b54-93b6-829f140e5161"; LABEL3="PETER PAN"
RIDE4="2551a77d-023f-4ab1-9a19-8afec0190f39"; LABEL4="HAUNTED"
RIDE5="de3309ca-97d5-4211-bffe-739fed47e92f"; LABEL5="BIG THUNDR"
RIDE6="5a43d1a7-ad53-4d25-abfe-25625f0da304"; LABEL6="TRON"
TRIP_NAME="Disney World"
TRIP_DATE="2027-06-01"
TZ_NAME="America/New_York"
# --------------------------------------------

PIXLET="${PIXLET:-pixlet}"

"$PIXLET" render waitsign.star \
  ride1="$RIDE1" label1="$LABEL1" \
  ride2="$RIDE2" label2="$LABEL2" \
  ride3="$RIDE3" label3="$LABEL3" \
  ride4="$RIDE4" label4="$LABEL4" \
  ride5="$RIDE5" label5="$LABEL5" \
  ride6="$RIDE6" label6="$LABEL6" \
  trip_name="$TRIP_NAME" trip_date="$TRIP_DATE" '$tz'="$TZ_NAME" \
  -o waitsign.webp

PUSH_ARGS=(--api-token "$TIDBYT_API_TOKEN" --installation-id waitsign --background)
if [ -n "${TRONBYT_URL:-}" ]; then
  PUSH_ARGS+=(--url "$TRONBYT_URL")
fi
"$PIXLET" push "${PUSH_ARGS[@]}" "$TIDBYT_DEVICE_ID" waitsign.webp

echo "Pushed at $(date)"
