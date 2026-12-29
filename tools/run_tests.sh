#!/usr/bin/env sh
# Runs all tests without opening a window. Set GODOT if Godot is not in PATH.
# The suites run side by side, so this takes about half a minute. Logs: build/test_logs/
project="$(cd "$(dirname "$0")/.." && pwd)"
godot="${GODOT:-godot}"
logs="$project/build/test_logs"
mkdir -p "$logs"; [ -f "$project/build/.gdignore" ] || : > "$project/build/.gdignore"
"$godot" --headless --path "$project" --import > "$logs/import.log" 2>&1 || { cat "$logs/import.log"; exit 1; }

# Every eighth play-test file, beginning with file $1.
part() { (cd "$project/tests/playtests" && ls test_*.gd) | awk -v k="$1" 'NR % 8 == k { printf "%sres://tests/playtests/%s", s, $0; s = "," }'; }
run() {
	name="$1"; shift
	"$godot" --headless --fixed-fps 60 --path "$project" -s res://addons/gut/gut_cmdln.gd -gconfig= "$@" -ginclude_subdirs -gexit -gdisable_colors > "$logs/$name.log" 2>&1
	echo $? > "$logs/$name.exit"
}
rm -f "$logs"/*.exit
run unit -gdir=res://tests/unit &
run integration -gdir=res://tests/integration &
run modules -gdir=res://modules &
for number in 0 1 2 3 4 5 6 7; do run "play$number" "-gtest=$(part $number)" & done
wait
result=0
for name in unit integration modules play0 play1 play2 play3 play4 play5 play6 play7; do
	# A crashed run leaves no summary, so "Passing Tests" must be there too.
	if [ "$(cat "$logs/$name.exit" 2>/dev/null)" = 0 ] && grep -q "^Passing Tests" "$logs/$name.log"; then
		echo "ok      $name  $(grep '^Passing Tests' "$logs/$name.log" | tr -s ' ')"
	else
		result=1; echo "FAILED  $name  (see $logs/$name.log)"; grep -A3 "\[Failed\]\|SCRIPT ERROR" "$logs/$name.log" | head -30
	fi
done
exit $result
