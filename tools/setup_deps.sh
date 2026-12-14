#!/bin/bash
# Fetches the pinned versions of the Pixie stack into ./deps (what nim.cfg expects).
# usage: tools/setup_deps.sh        (needs git; run from anywhere)
set -e
cd "$(dirname "$0")/.."
mkdir -p deps; cd deps
fetch() {  # name url sha
  if [ -d "$1/.git" ] && [ "$(git -C "$1" rev-parse HEAD)" = "$3" ]; then echo "ok   $1"; return; fi
  rm -rf "$1"; mkdir "$1"; git -C "$1" init -q; git -C "$1" remote add origin "$2"
  git -C "$1" fetch -q --depth 1 origin "$3"; git -C "$1" checkout -q FETCH_HEAD; echo "got  $1 @ ${3:0:8}"
}
fetch pixie   https://github.com/treeform/pixie.git   335ef4dc62ec6610c9d4de2384a20864c86b427c   # 6.1.0
fetch vmath   https://github.com/treeform/vmath.git   bc260143102153b76328783e1c76c96e52c52a4b   # 3.0.0
fetch chroma  https://github.com/treeform/chroma.git  08b0d65590221bb964544fd9badf29a146b9091a   # 1.0.0
fetch bumpy   https://github.com/treeform/bumpy.git   93583f6f8056a6259aaa96c89f4c143ba55bc6f0   # 1.1.3
fetch flatty  https://github.com/treeform/flatty.git  9c3f14cc287890b742196b4f0f74f0b9faab29cb   # 0.4.0
fetch zippy   https://github.com/treeform/zippy.git   c625c0cee926c30126493581b237aeb861d8849c   # 0.10.20
fetch nimsimd https://github.com/guzba/nimsimd.git    dd27017fbfd1c6c00d37776a8f5d322bf6c5a83b   # 1.3.2
fetch crunchy https://github.com/guzba/crunchy.git    2ca2ff3f61bb53e21252f241fac53c815e599cdd   # 0.1.11
