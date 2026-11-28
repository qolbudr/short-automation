#!/usr/bin/env bash
set -eo pipefail

if [ -n "$TOPIC" ]; then
  echo "$TOPIC" > /tmp/topic.txt
  exit 0
fi

PROMPT='Kamu adalah penulis konten. Buat 12 ide konten video "what if" pendek (30-40 detik) yang menarik untuk YouTube Shorts, dalam Bahasa Indonesia. Format: satu ide per baris, diawali angka dan titik, tanpa penjelasan lain. Contoh: "1. Apa yang terjadi jika gunung api meletus di bawah laut?".'
claude -p --model "$MODEL" --dangerously-skip-permissions "$PROMPT" > /tmp/ideas.txt
# pilih ide pertama yang tidak kosong
grep -E '^[[:space:]]*[0-9]+\.' /tmp/ideas.txt | head -n1 | sed 's/^[[:space:]]*[0-9]*[[:space:]]*\.*[[:space:]]*//' > /tmp/topic.txt
if [ ! -s /tmp/topic.txt ]; then
  echo "brainstorm: tidak ada ide valid"; exit 1
fi
echo "TOPIC=$(cat /tmp/topic.txt)"
