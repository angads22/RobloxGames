#!/bin/sh
# runs everything that has to pass before you push, a few at a time. Lines with WRONG, FAIL, ERROR or BROKEN are bad news
cd "$(dirname "$0")" || exit 1
OUT=$(mktemp -d)
trap 'rm -rf "$OUT"' EXIT
one() { # name, then the tests that have to run after each other
	name=$1; shift
	for t in "$@"; do
		echo "== $t"
		python3 $t > "$OUT/$name.txt" 2>&1 || echo "FAIL: it stopped with an error"
		grep -E "WRONG [1-9]|^ *WRONG |^FAIL|^ERROR|^ *ERROR|^BROKEN|Traceback|LuaError" "$OUT/$name.txt" || tail -1 "$OUT/$name.txt"
	done > "$OUT/$name.log"
}
one a "saves.py" "market.py server" "poses.py" "tutorial.py skipmid" "badsave.py fail" "badsave.py lag" "water.py job" "players.py" &
one b "tutorial.py all" "things.py shop" "things.py toys" "water.py ways" "sea.py" &
one c "visit.py" "visit.py back" "again.py" "jungle.py visit" "jungle.py sail" "jungle.py menu" "jungle.py low" "jungle.py mix" &
one d "tutorial.py die" "water.py sky" "water.py boats" "map.py" "umbrellas.py" "moves.py" "book.py" "market.py" &
wait
cat "$OUT"/*.log
