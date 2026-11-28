#!/usr/bin/env bash
set -eo pipefail

SKILL_DIR="/tmp/skills/skills/$SKILL"
ENGINE="$SKILL_DIR/engine"
KIT="/tmp/skills/kit"
PY="$KIT/.venv/bin/python"

[ -d "$ENGINE" ] || { echo "skill $SKILL tidak ditemukan"; exit 1; }

TOPIC="$(cat /tmp/topic.txt)"
# nama folder aman
SLUG=$(echo "$TOPIC" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/-\+/-/g' | sed 's/^-//;s/-$//')

WORKDIR="/tmp/reels/$SLUG"
mkdir -p "/tmp/reels"
cp -r "$ENGINE/template" "$WORKDIR"
ln -s "$KIT/node_modules" "$WORKDIR/node_modules" 2>/dev/null || true

# prompt untuk claude: jalankan skill sesuai SKILL.md
cat > /tmp/render_prompt.txt <<EOF
Gunakan skill /$SKILL (SKILL.md ada di $SKILL_DIR) untuk membuat video penjelas pendek 9:16.

Topic: "$TOPIC"

Requirements:
- Script in English (captions will be English because they come from the voiceover words). Follow the SKILL.md format (hook, common belief, "But" turn, examples, mechanism, payoff).
- Check facts, hedge theories.
- Ikuti langkah SKILL.md secara lengkap: copy template, ganti script.json, buat voiceover via $PY (kokoro, sudah terpasang), align, tulis shots, render stills, build dengan make.sh.
- SKILL_DIR=$SKILL_DIR, ENGINE=$ENGINE, KIT=$KIT.
- Project folder: $WORKDIR (sudah berisi template).
- Deliverable final: satu file .mp4. Copy final mp4 ke /tmp/output.mp4. Print path mp4 saat selesai.
EOF

# jalankan; timeout 50 menit (render bisa lama)
timeout 3000 claude -p --model "$MODEL" --dangerously-skip-permissions "$(cat /tmp/render_prompt.txt)" || true

# cari mp4 hasil
MP4=$(find "$WORKDIR" -maxdepth 1 -name '*.mp4' | head -n1)
if [ -z "$MP4" ]; then
  MP4=$(find /tmp/reels -name '*.mp4' | head -n1)
fi
[ -n "$MP4" ] || { echo "render: tidak ada mp4"; exit 1; }
cp "$MP4" /tmp/output.mp4
echo "$MP4" > /tmp/video_path
echo "RENDER_OK=$MP4"
