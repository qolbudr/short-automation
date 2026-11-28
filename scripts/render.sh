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
- ADAPTIVE CHARACTERS/PROPS: the template is just a starting point. Do NOT reuse the default pirate template or its characters/props/ship/sea unless the topic is literally about pirates. For each shot, design characters, props and backgrounds that match the subject of that shot's caption/sentence. Add new props/characters (in web/env.js or a new web/env2.js listed in web/index.html, and web/chars.js) as needed so the visuals reflect the content. Keep the skill's art style (thick outlines, big white heads, bright palette).
- NO TEXT OVERFLOW: keep every in-scene text label and caption short (1 to 2 words, per the skill's style). Never render a word or label that is wider than the frame; use short words or split. Draw at a font size small enough that the longest word fits inside Instagram's safe area (x 100 to 980). Before the full render, render stills of the busiest moments (including every caption) and check none are clipped or exceed the width.
- Ikuti langkah SKILL.md secara lengkap: copy template, ganti script.json, buat voiceover via $PY (kokoro, sudah terpasang), align, tulis shots, render stills, build dengan make.sh.
- SKILL_DIR=$SKILL_DIR, ENGINE=$ENGINE, KIT=$KIT.
- Project folder: $WORKDIR (sudah berisi template).
- Deliverable final: satu file .mp4 (WITH audio, bukan silent). Copy final mp4 ke /tmp/output.mp4. Print path mp4 saat selesai.
EOF

# jalankan; timeout 50 menit (render bisa lama)
timeout 3000 claude -p --model "$MODEL" --dangerously-skip-permissions "$(cat /tmp/render_prompt.txt)" || true

# cari mp4 FINAL (dengan audio), bukan silent.mp4
# urutan: nama == slug (output make.sh), lalu non-silent terbesar
MP4="$WORKDIR/$SLUG.mp4"
if [ ! -f "$MP4" ]; then
  MP4=$(find "$WORKDIR" -maxdepth 1 -name '*.mp4' ! -name 'silent*' -printf '%s %p\n' 2>/dev/null | sort -rn | head -n1 | cut -d' ' -f2-)
fi
if [ -z "$MP4" ] || [ ! -f "$MP4" ]; then
  MP4=$(find /tmp/reels -name '*.mp4' ! -name 'silent*' | head -n1)
fi
[ -n "$MP4" ] && [ -f "$MP4" ] || { echo "render: tidak ada mp4"; exit 1; }
cp "$MP4" /tmp/output.mp4
echo "$MP4" > /tmp/video_path
echo "RENDER_OK=$MP4"

# title & deskripsi YouTube — selalu Bahasa Inggris (dari topic, apapun bahasanya)
cat > /tmp/meta_prompt.txt <<EOF
Topic: "$TOPIC"
Write YouTube Short metadata in ENGLISH ONLY, even if the topic is in another language.
Reply with exactly two lines, nothing else:
LINE1=<a short catchy title, under 60 characters>
LINE2=<a 1-2 sentence description, end with hashtags #shorts #whatif #youtubeshorts>
EOF
timeout 120 claude -p --model "$MODEL" --dangerously-skip-permissions "$(cat /tmp/meta_prompt.txt)" > /tmp/meta_raw.txt 2>/dev/null || true
sed -n 's/^LINE1=//p' /tmp/meta_raw.txt | head -n1 > /tmp/title.txt
sed -n 's/^LINE2=//p' /tmp/meta_raw.txt | head -n1 > /tmp/description.txt
[ -s /tmp/title.txt ] || echo "$TOPIC" > /tmp/title.txt
[ -s /tmp/description.txt ] || { echo "$TOPIC"; echo ""; echo "#shorts #whatif #youtubeshorts"; } > /tmp/description.txt
