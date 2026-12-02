#!/usr/bin/env bash
# Membangun project ricksclips-style BARU dari topik via claude -p.
# Keluaran: print path project (hasil build; kalau gagal/fallback tetap print template).
set -eo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO="$ROOT/ricksclips-style"
DEFAULT="$REPO/projects/test01"

TOPIC="$(cat /tmp/topic.txt 2>/dev/null || true)"
: "${TOPIC:}"
MODEL="${MODEL:-deepseek-v4.1-flash}"

# tidak ada topik / tidak ada claude -> template
if [ -z "$TOPIC" ] || ! command -v claude >/dev/null 2>&1; then
  echo "warn: ricks_make_project: tanpa topik/claude, pakai template" >&2
  echo "$DEFAULT"
  exit 0
fi

SLUG=$(printf '%s' "$TOPIC" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/-\+/-/g' | sed 's/^-//;s/-$//')
[ -n "$SLUG" ] || SLUG=whatif
NEW="$REPO/projects/$SLUG"

cat > /tmp/make_project_prompt.txt <<EOF
Kamu sedang bekerja di repo kit "ricksclips-style" (buat video YouTube Short 9:16 gaya Ricks Clips: karakter 2D bean-head, ink outline, dunia 3D). Topik video: "$TOPIC".

Tugas (kerjakan langsung, jangan hanya menyarankan):
1. Jalankan: python3 tools/new_project.py $SLUG
2. Buka projects/$SLUG/web/story.js (contoh ada di kit/example/soldier/story.js — hanya POLA struktur, JANGAN salin isi ceritanya).
3. Tulis ulang projects/$SLUG/web/story.js: buat cerita 30-40 dtk TENTANG topik di atas. Gunakan helper yang sama dengan pola (R, FX, actorsAt, worldAt, camAt, dofAt, lightFor, SHOTS). Minimal 5 shot. TOTAL 360-600.
4. Edit WORLD section di projects/$SLUG/web/main.js (antara "---------- world ----------" dan "---------- cards ----------") AGAR MENGGAMBARKAN TOPIK. JANGAN memakai jembatan Romawi, gerbang, kuil, atau desa dari template. Bangun scene baru sederhana dari primitif (THREE.BoxGeometry/CylinderGeometry/SphereGeometry + helper add/tbox + material M.*/toon). Pertahankan helpers, sky, lights, post-processing, cards, dan renderFrame di bawah section itu (jangan hapus di luar world). Sesuaikan juga worldState() agar tidak merujuk objek template yang dihapus (bannerG, gateStone, columns, braces, helmet).
5. Khusus WORLD: kalau topik sulit direpresentasikan 3D, gunakan scene minimal yang tetap relevan (misal: ruang, langit, benda/ikon sesuai topik). Pastikan tidak referensi variabel yang tak ada.
6. Baca docs/01_STYLE_BIBLE.md dan docs/04_PIPELINE.md untuk gaya (karakter, cahaya, ink). Jangan pakai default character selain rick.js.

Validasi sendiri sebelum selesai:
- cd projects/$SLUG && node --check web/story.js && node --check web/main.js
- Render test: node tools/render.mjs /tmp/ricks_preview "0,40,80" (dari projects/$SLUG, WEB=web). Pastikan tidak ada ERR page dan frame ter-generate (file jpg ada).

Selesai, print HANYA baris terakhir: PROJECT_OK=projects/$SLUG
EOF

# jalankan claude di dalam repo
( cd "$REPO" && timeout 1800 claude -p --model "$MODEL" --dangerously-skip-permissions "$(cat /tmp/make_project_prompt.txt)" > /tmp/make_project_log.txt 2>&1 ) || true

# validasi hasil build
if [ -f "$NEW/web/main.js" ] && [ -f "$NEW/web/story.js" ]; then
  # cek ESM + TOTAL
  [ -f "$NEW/package.json" ] || printf '%s\n' '{"name":"ricks-"+","private":true,"type":"module"}' > "$NEW/package.json"
  if ( cd "$NEW" && node -e "import('./web/story.js').then(m=>{if(m.TOTAL>0)console.log('OK');else process.exit(1)}).catch(()=>process.exit(1))" ) >/dev/null 2>&1; then
    # cek main.js ESM parse
    if ( cd "$NEW" && node --check web/main.js ) >/dev/null 2>&1; then
      echo "$NEW"
      exit 0
    fi
  fi
fi

echo "warn: ricks_make_project: build gagal, pakai template" >&2
echo "$DEFAULT"
