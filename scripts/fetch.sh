#!/bin/sh
# Downloads every act-367 section page from bdlaws into $1 (default: .cache/bdlaws), then rebuilds the data.
set -eu
out="${1:-.cache/bdlaws}"
mkdir -p "$out/sec"
curl -sL -A "Mozilla/5.0" https://bdlaws.minlaw.gov.bd/act-367.html -o "$out/act-367.html"
python3 -I -c '
import re, sys
page = open(sys.argv[1], encoding="utf-16").read()
ids = list(dict.fromkeys(re.findall(r"act-367/section-(\d+)\.html", page)))
open(sys.argv[2], "w").write("\n".join(ids) + "\n")
' "$out/act-367.html" "$out/ids.txt"
while read -r id; do
  [ -s "$out/sec/$id.html" ] || curl -sL -A "Mozilla/5.0" "https://bdlaws.minlaw.gov.bd/act-367/section-$id.html" -o "$out/sec/$id.html"
  sleep 0.3
done < "$out/ids.txt"
python3 -I scripts/extract.py "$out/ids.txt" "$out/sec" data/constitution.json
python3 -I scripts/gen_lean.py data/constitution.json Songbidhan/Data.lean
