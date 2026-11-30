#!/usr/bin/env bash
# Prepara la versión para compartir: exporta el juego (Windows, release) a
# build/bro-guild-<versión>/ con el LEEME para quien lo prueba, y hace un .zip al lado.
# La versión sale de application/config/version (project.godot). Con el editor cerrado:
#   GODOT=/ruta/a/Godot_console.exe tools/release.sh
set -euo pipefail

cd "$(dirname "$0")/.."
: "${GODOT:?Pon en GODOT la ruta al ejecutable de Godot (el de consola)}"

version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
[ -n "$version" ] || { echo "Falta application/config/version en project.godot" >&2; exit 1; }
name="bro-guild-$version"
out="build/$name"

rm -rf "$out" "build/$name.zip"
mkdir -p "$out"
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Windows Desktop" "$out/Bro Guild.exe"
cp tools/release/LEEME.txt "$out/LEEME.txt"

# Que arranque: unos fotogramas sin pantalla y fuera.
if ! "$out/Bro Guild.exe" --headless --quit-after 120 -- --no-save > /dev/null 2>&1; then
	echo "El juego exportado no arranca" >&2
	exit 1
fi

powershell.exe -NoProfile -Command \
	"Compress-Archive -Path '$out' -DestinationPath 'build/$name.zip' -Force"
echo "Listo: build/$name.zip"
