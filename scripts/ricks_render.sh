#!/usr/bin/env bash
set -eo pipefail

# Render video Ricks-clips-style (9:16) + metadata YouTube.
# Arg1: path project (default ricksclips-style/projects/test01)
# Keluaran: /tmp/output.mp4, /tmp/video_path, /tmp/title.txt, /tmp/description.txt
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJ="${1:-$ROOT/ricksclips-style/projects/test01}"
PROJ="$(cd "$PROJ" && pwd)"
WEB="$PROJ/web"
REPO="$(cd "$ROOT/ricksclips-style" && pwd)"

[ -f "$WEB/main.js" ] || { echo "project web/main.js tak ada: $WEB"; exit 1; }

# 1) bundle toon.js (toonbase + roman + rick + rick_ext + cast)
python3 - "$REPO" "$PROJ" <<'PY'
import sys, glob
repo, proj = sys.argv[1], sys.argv[2]
parts = [
    open(f"{repo}/engine/web/toonbase.js").read(),
    open(f"{repo}/engine/web/roman.js").read(),
    open(f"{repo}/characters/rick.js").read(),
    open(f"{repo}/characters/rick_ext.js").read(),
]
for cast in glob.glob(f"{proj}/*_cast.js"):
    c = open(cast).read()
    parts.append(c[: c.index("export const CAST")] if "export const CAST" in c else c)
open(f"{proj}/web/toon.js", "w").write("\n".join(parts))
print("toon.js ok")
PY

# 1.5) generate narasi + story dari topik via claude (fallback: template)
TOPIC="$(cat /tmp/topic.txt 2>/dev/null || true)"
: "${TOPIC:=Apa yang terjadi jika tidak ada internet}"
MODEL="${MODEL:-deepseek-v4.1-flash}"
GEN_OK="no"
if command -v claude >/dev/null 2>&1; then
  # narasi (English, 30-40 dtk) -> /tmp/narasi.txt
  claude -p --model "$MODEL" --dangerously-skip-permissions \
    "Tulis narasi voiceover English 30-40 detik untuk video YouTube Short tentang: \"$TOPIC\". Format naratif, hook di awal, cek fakta, ragu terhadap teori. Langsung tulis narasinya saja, tanpa label, tanpa markdown, tanpa judul." \
    > /tmp/narasi.txt 2>/dev/null || rm -f /tmp/narasi.txt
  # story.js -> /tmp/story_gen.js
  cat > /tmp/gen_story_prompt.txt <<EOF
Kamu menulis file story.js untuk engine render 3D "ricksclips-style" (three.js, karakter kartun 2D). Topik video: "$TOPIC".

File ini HARUS ESM (export const...) dan mengikuti KONTRAK ekspor engine:
- export const FPS = 30, TOTAL = <angka genap, 360-600>, DECK = 6
- export const SHOTS = [ {id:'hook',a,b,light}, ... ] (id harus ada di CAMS)
- export const shotAt, smooth, camAt, dofAt, lightFor, worldAt, actorsAt, fxAt
- actorsAt uses T.romanFront(p, who, opts) dengan who dari OUTFITS: legion, old, toga, civA, civB, civC, workA, workB
- Pakai dunia jembatan Romawi (sudah ada di main.js): SOL=[-21.5,6,0], DECK=6. Cerita = metafora jembatan.
- Minimal 5 shot, komposisi berubah tiap <=2.2s. Setiap klausa dapat aksi + kamera.
- Gunakan POLA dari file ini sebagai acuan struktur (boleh salin helper): 
$(sed -n '1,200p' "$PROJ/web/story_reference.js")

JANGAN mengubah kontrak ekspor atau memakai library baru. Tulis HANYA kode story.js. Berikan seluruh file dalam satu blok, tanpa penjelasan.
EOF
  claude -p --model "$MODEL" --dangerously-skip-permissions \
    "$(cat /tmp/gen_story_prompt.txt)" \
    > /tmp/story_gen.js 2>/dev/null || rm -f /tmp/story_gen.js
  # validasi: ESM + TOTAL > 0
  if [ -s /tmp/story_gen.js ]; then
    cp /tmp/story_gen.js "$PROJ/web/story_gen_check.mjs"
    cp /tmp/story_gen.js "$PROJ/web/story.js"
    # butuh type module utk import; pakai temp package
    ( cd "$PROJ" && node -e "import('./web/story.js').then(m=>{if(m.TOTAL>0)console.log('STORY_OK',m.TOTAL);else{console.error('bad');process.exit(1)}}).catch(e=>{console.error('ERR');process.exit(1)})" ) \
      && GEN_OK="yes" || { echo "warn: story generate invalid, pakai template"; cp "$PROJ/web/story_reference.js" "$PROJ/web/story.js"; }
    rm -f "$PROJ/web/story_gen_check.mjs"
  fi
else
  echo "warn: claude tak ada, pakai template story + narasi bawaan"
fi
if [ ! -s /tmp/narasi.txt ]; then
  cat > /tmp/narasi.txt <<EOF
What if the internet suddenly disappeared? You would not be reading this. Gone are the cat videos and the memes. But also gone are the work emails, the maps, the calls to family far away. Humanity leans on this invisible web for everything. Without it, we would go back to letters, to asking strangers for directions, to waiting, to talking face to face. The world would slow down. Maybe we would not like it. But maybe, just maybe, we would finally talk to each other for real.
EOF
fi
echo "GEN_OK=$GEN_OK topic=$TOPIC"

# 2) baca TOTAL frame dari story.js (butuh type:module)
[ -f "$PROJ/package.json" ] || printf '%s\n' '{"name":"ricks-proj","private":true,"type":"module"}' > "$PROJ/package.json"
TOTAL=$(cd "$PROJ" && node -e "import('./web/story.js').then(m=>console.log(m.TOTAL))")
[ -n "$TOTAL" ] && [ "$TOTAL" -gt 0 ] || { echo "TOTAL invalid"; exit 1; }
echo "TOTAL=$TOTAL frames"

# 3) render semua frame
STILLS="$(dirname "$PROJ")/stills/ricks"
rm -rf "$STILLS"
mkdir -p "$STILLS"
( cd "$PROJ" && WEB="$WEB" node "$REPO/tools/render.mjs" "$STILLS" "0-$((TOTAL-1))" )

# 4) mp4 dari jpg (1080x1920, 30fps, silent)
ffmpeg -y -framerate 30 -i "$STILLS/f%04d.jpg" -c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 18 -movflags +faststart /tmp/output_silent.mp4
echo "silent mp4 ok"

# 4b) voice Kokoro: narasi (dari /tmp/narasi.txt) lalu mux ke mp4
[ -s /tmp/narasi.txt ] || echo "What if the internet disappeared? People would talk to each other for real." > /tmp/narasi.txt
python3 scripts/tts_kokoro.py /tmp/narasi.txt /tmp/voice.wav --voice af_sarah --speed 1.0
ffmpeg -y -i /tmp/output_silent.mp4 -i /tmp/voice.wav -c:v copy -c:a aac -b:a 128k -shortest -movflags +faststart /tmp/output.mp4
cp /tmp/output.mp4 /tmp/video_path
echo "/tmp/output.mp4" > /tmp/video_path
echo "RENDER_OK=/tmp/output.mp4 ($TOTAL frames + kokoro voice)"

# 5) metadata — pakai topik dari /tmp/topic.txt kalau ada
TOPIC="$(cat /tmp/topic.txt 2>/dev/null || true)"
: "${TOPIC:=Apa yang terjadi jika tidak ada internet}"
printf '%s\n' "$TOPIC" > /tmp/title.txt
printf '%s\n\n' "$TOPIC" > /tmp/description.txt
printf '%s\n' "#shorts #whatif #ricksclips" >> /tmp/description.txt
