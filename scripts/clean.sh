#!/bin/sh
# clean.sh — remove all build outputs.
set -e
cd "$(dirname "$0")/.."
rm -rf build out
echo "Cleaned build/ and out/."
