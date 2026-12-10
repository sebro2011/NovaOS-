#!/bin/sh
# make-release.sh — Kota 2: Build release artifacts for OTA
# Usage: ./scripts/make-release.sh [version]
# Creates out/release/vX.Y.Z/ with rootfs tarball + SHA256SUMS + manifest.json
set -e
cd "$(dirname "$0")/.."

VER="${1:-$(cat VERSION 2>/dev/null | tr -d ' \n')}"
[ -n "$VER" ] || { echo "VERSION file missing"; exit 1; }
OUT="out/release/v$VER"
mkdir -p "$OUT"

echo "==> Kota 2: Building release v$VER -> $OUT"

# 1. Rootfs tarball (use build/rootfs if built, else rootfs skeleton)
ROOTFS_SRC="build/rootfs"
if [ ! -d "$ROOTFS_SRC" ] || [ ! -f "$ROOTFS_SRC/etc/os-release" ]; then
    echo "  NOTE: build/rootfs missing — using rootfs/ skeleton + desktop overlay if any"
    ROOTFS_SRC="rootfs"
fi
TARBALL="novaos-rootfs-$VER.tar.gz"
echo "  Creating $TARBALL from $ROOTFS_SRC ..."
tar czf "$OUT/$TARBALL" -C "$ROOTFS_SRC" .

# 2. Also copy ISO/img if they exist
for f in out/novaos.iso out/novaos.img out/bzImage; do
    if [ -f "$f" ]; then
        base=$(basename "$f")
        # rename with version
        ext="${base##*.}"
        name="${base%.*}"
        cp "$f" "$OUT/${name}-$VER.${ext}"
        echo "  Copied $base -> ${name}-$VER.${ext}"
    fi
done

# 3. SHA256SUMS
echo "  Generating SHA256SUMS ..."
if command -v sha256sum >/dev/null 2>&1; then
    (cd "$OUT" && sha256sum * > SHA256SUMS)
    cat "$OUT/SHA256SUMS"
else
    echo "  WARN: sha256sum not found"
fi

# 4. manifest.json for OTA
DATE=$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date)
REPO="${GITHUB_REPOSITORY:-sebro2011/NovaOS-}"
TAG="v$VER"
URL_BASE="https://github.com/$REPO/releases/download/$TAG"

cat > "$OUT/manifest.json" <<EOF
{
  "version": "$VER",
  "tag": "$TAG",
  "date": "$DATE",
  "repo": "$REPO",
  "files": {
    "rootfs": "$URL_BASE/$TARBALL",
    "iso": "$URL_BASE/novaos-$VER.iso",
    "img": "$URL_BASE/novaos-$VER.img"
  },
  "sha256": "$(grep "$TARBALL" "$OUT/SHA256SUMS" 2>/dev/null | cut -d' ' -f1 || echo "")"
}
EOF
echo "  manifest.json:"
cat "$OUT/manifest.json"

echo ""
echo "Release ready: $OUT"
echo "  Publish: gh release create $TAG $OUT/* --title \"NovaOS $VER\" --notes \"...\""
echo "  OTA: nova-update --check  /  nova-update --latest  (in NovaOS)"
