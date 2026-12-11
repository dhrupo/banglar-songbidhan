#!/bin/sh
# Downloads every act-957 (Bangla) section page from bdlaws into $1 (default: .cache/bdlaws-bn), then writes the Bangla data.
set -eu
out="${1:-.cache/bdlaws-bn}"
mkdir -p "$out/sec"
curl -sL -A "Mozilla/5.0" https://bdlaws.minlaw.gov.bd/act-957.html -o "$out/act-957.html"
python3 -I -c '
import re, sys
raw = open(sys.argv[1], "rb").read()
page = raw.decode("utf-16") if raw[:2] in (b"\xfe\xff", b"\xff\xfe") else raw.decode("utf-8", "replace")
ids = list(dict.fromkeys(re.findall(r"act-957/section-(\d+)\.html", page)))
open(sys.argv[2], "w").write("\n".join(ids) + "\n")
' "$out/act-957.html" "$out/ids.txt"
while read -r id; do
  [ -s "$out/sec/$id.html" ] || curl -sL -A "Mozilla/5.0" "https://bdlaws.minlaw.gov.bd/act-957/section-$id.html" -o "$out/sec/$id.html"
  sleep 0.3
done < "$out/ids.txt"
python3 -I scripts/extract.py "$out/ids.txt" "$out/sec" data/constitution-bn.json
