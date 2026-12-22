#!/bin/sh
# runs everything that has to pass before you push. About 5 minutes. Lines with WRONG, FAIL, ERROR or BROKEN are bad news
cd "$(dirname "$0")" || exit 1
for t in "saves.py" "tutorial.py all" "tutorial.py skipmid" "tutorial.py die" "things.py shop" "things.py toys" "things.py dive" "visit.py" "visit.py back" "badsave.py fail" "badsave.py lag"; do
	echo "== $t"
	python3 $t > /tmp/puddles_test.txt 2>&1 || echo "FAIL: it stopped with an error"
	grep -E "WRONG [1-9]|^ *WRONG |^FAIL|^ERROR|^ *ERROR|^BROKEN|Traceback|LuaError" /tmp/puddles_test.txt || tail -1 /tmp/puddles_test.txt
done
