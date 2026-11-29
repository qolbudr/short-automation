#!/usr/bin/env bash
set -eo pipefail

if [ -n "$TOPIC" ]; then
  echo "$TOPIC" > /tmp/topic.txt
  exit 0
fi

USED_FILE="$GITHUB_WORKSPACE/used_topics.txt"
EXCL=""
if [ -f "$USED_FILE" ]; then
  EXCL=$(grep -vE '^#|^\s*$' "$USED_FILE" | sed 's/^/- /' | head -50)
fi

for attempt in 1 2 3; do
  PROMPT="Kamu penulis konten. Buat 30 ide video \"what if\" pendek (30-40 detik) untuk YouTube Shorts, dalam Bahasa Indonesia. Format: satu ide per baris, diawali angka dan titik, tanpa penjelasan lain. Contoh: \"1. Apa yang terjadi jika gunung api meletus di bawah laut?\". JANGAN mengulangi ide-ide yang sudah pernah dipakai ini:$EXCL"
  claude -p --model "$MODEL" --dangerously-skip-permissions "$PROMPT" > /tmp/ideas.txt 2>/dev/null || true

  # ambil semua ide valid, lalu buang yang sudah pernah dipakai
  grep -E '^[[:space:]]*[0-9]+\.' /tmp/ideas.txt \
    | sed 's/^[[:space:]]*[0-9]*[[:space:]]*\.*[[:space:]]*//' \
    | grep -vE '^\s*$' > /tmp/candidates.txt
  if [ -s "$USED_FILE" ]; then
    grep -ivi -F -f "$USED_FILE" /tmp/candidates.txt > /tmp/candidates2.txt || true
    mv /tmp/candidates2.txt /tmp/candidates.txt
  fi

  if [ -s /tmp/candidates.txt ]; then
    shuf -n1 /tmp/candidates.txt > /tmp/topic.txt
    break
  fi
done

if [ ! -s /tmp/topic.txt ]; then
  echo "brainstorm: tidak ada ide baru yang unik"; exit 1
fi
echo "TOPIC=$(cat /tmp/topic.txt)"
