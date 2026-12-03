#!/usr/bin/env bash
# Build the Trakt plugin from an upstream checkout plus our patches, and
# package it the way Jellyfin loads a plugin: a zip with Trakt.dll and meta.json.
#
#   .joict/build.sh <upstream-checkout> [output-dir]
#
# The checkout must already have .joict/patches applied (the workflow does
# that). Version is <upstream major>.0.0.<patch level>: v33 with patch level 1
# becomes 33.0.0.1 and installs as /config/plugins/Trakt_33.0.0.1.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$1" && pwd)
out=$(mkdir -p "${2:-dist}" && cd "${2:-dist}" && pwd)

base=$(tr -d '[:space:]' < "$here/base")
level=$(tr -d '[:space:]' < "$here/patch-level")
jellyfin=$(tr -d '[:space:]' < "$here/jellyfin-version")
version="${base#v}.0.0.${level}"

cd "$src"
field() { sed -n "s/^$1: *\"\{0,1\}\([^\"]*\)\"\{0,1\} *$/\1/p" build.yaml | head -1; }

# Upstream floats Jellyfin.Controller/Data on 12.*-*, which resolves to the
# newest release at build time. Pin them to the server we run, so a rebuild
# cannot silently target a Jellyfin we have not upgraded to.
sed -i.bak -E "s/(Include=\"Jellyfin\.(Controller|Data)\" Version=)\"[^\"]+\"/\1\"${jellyfin}\"/" Trakt/Trakt.csproj
trap 'mv Trakt/Trakt.csproj.bak Trakt/Trakt.csproj' EXIT

rm -rf "$out/publish" "$out/package"
dotnet publish Trakt/Trakt.csproj -c Release -o "$out/publish" \
  -p:Version="$version" -p:AssemblyVersion="$version" -p:FileVersion="$version" >&2

mkdir -p "$out/package"
cp "$out/publish/Trakt.dll" "$out/package/"
cat > "$out/package/meta.json" <<EOF
{
    "category": "$(field category)",
    "changelog": "Upstream ${base} with the patches in github.com/jorisdejosselin/jellyfin-plugin-trakt, branch joict.",
    "description": "$(field overview)",
    "guid": "$(field guid)",
    "imageUrl": "$(field imageUrl)",
    "name": "$(field name)",
    "overview": "$(field overview)",
    "owner": "jorisdejosselin",
    "targetAbi": "$(field targetAbi)",
    "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
    "version": "${version}",
    "autoUpdate": false
}
EOF

zip_name="trakt_${version}.zip"
rm -f "$out/$zip_name"
(cd "$out/package" && zip -q -X "../${zip_name}" Trakt.dll meta.json)
echo "version=${version}"
echo "zip=${out}/${zip_name}"
