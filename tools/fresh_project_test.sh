#!/usr/bin/env sh
# Proves that modules and props work in another project without changes.
# Creates an empty project, installs the zipped example modules there, writes a new module with the wizard,
# renames all collectibles, and runs the tests of the modules inside that project.
# Usage: sh tools/fresh_project_test.sh [folder]   (default: build/fresh_project)
set -e
project="$(cd "$(dirname "$0")/.." && pwd)"
godot="${GODOT:-godot}"
fresh="${1:-$project/build/fresh_project}"
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }

if [ -d "$fresh" ] && [ ! -f "$fresh/.brickforge_fresh_test" ]; then
	echo "$fresh exists and was not made by this script. Choose another folder."; exit 1
fi
mkdir -p "$project/build"; [ -f "$project/build/.gdignore" ] || : > "$project/build/.gdignore"
rm -rf "$fresh"; mkdir -p "$fresh/addons" "$fresh/tests/playtests" "$fresh/tools/fresh" "$fresh/incoming"
: > "$fresh/.brickforge_fresh_test"; : > "$fresh/incoming/.gdignore"

echo "== pack"
# New classes are only known after an import.
"$godot" --headless --path "$project" --import >/dev/null 2>&1
"$godot" --headless --path "$project" res://tools/fresh/pack.tscn -- "$(native "$fresh/incoming")" | grep '^#'

# The addon and nothing else. GUT and the test helpers are only needed for the tests.
cp -r "$project/addons/brickforge" "$project/addons/gut" "$fresh/addons/"
cp "$project/tests/playtests/bf_bot.gd" "$project/tests/playtests/bf_test_level.gd" "$fresh/tests/playtests/"
cp "$project/tools/fresh/setup.gd" "$project/tools/fresh/setup.tscn" "$project/tools/fresh/test_fresh_project.gd" "$fresh/tools/fresh/"
{
	printf 'config_version=5\n\n[application]\n\nconfig/name="BrickForge Fresh Project Test"\nconfig/features=PackedStringArray("4.8", "Forward Plus")\n\n'
	sed -n '/^\[autoload\]/,/^\[debug\]/p' "$project/project.godot" | sed '$d'
	printf '[editor_plugins]\n\nenabled=PackedStringArray("res://addons/brickforge/plugin.cfg")\n'
} > "$fresh/project.godot"

echo "== set up"
"$godot" --headless --path "$fresh" --import >/dev/null 2>&1
"$godot" --headless --path "$fresh" res://tools/fresh/setup.tscn -- "$(native "$fresh/incoming")" | grep '^#'
"$godot" --headless --path "$fresh" --import >/dev/null 2>&1

echo "== test"
for id in example.leveling example.time_freeze example.clockwork_boss; do
	diff -r -x '*.uid' "$project/modules/$id" "$fresh/modules/$id" || { echo "$id was changed"; exit 1; }
	echo "# $id is unchanged"
done
# A test file with a mistake is only skipped by GUT. Here that is a failure.
log="$fresh/tests.log"
"$godot" --headless --fixed-fps 60 --path "$fresh" -s res://addons/gut/gut_cmdln.gd -gconfig= -gdir=res://modules,res://tools/fresh -ginclude_subdirs -gexit -gdisable_colors > "$log" 2>&1 || { cat "$log"; exit 1; }
cat "$log"
if grep -q "Ignoring script" "$log"; then echo "A test file could not be loaded."; exit 1; fi
