# Auto Short — GitHub Actions

Pipeline otomasi: brainstorm ide "what if" → render video (stick-figure) → upload ke YouTube Shorts.

## Workflow
- `.github/workflows/short.yml` — trigger manual (`workflow_dispatch`) + cron harian (02:00 UTC = 09:00 WIB).
- `scripts/brainstorm.sh` — kalau input `topic` kosong, minta ide via model external.
- `scripts/render.sh` — jalankan skill, hasil `/tmp/output.mp4`.
- `scripts/youtube_upload.py` — upload resumable ke YouTube (Shorts).
- `scripts/oauth_helper.py` — bantu dapatkan refresh token (sekali).

## Setup (sekali)

### 1. GitHub Secrets
Buka repo → Settings → Secrets and variables → Actions → New repository secret:

| Secret | Nilai |
|---|---|
| `ANTHROPIC_API_KEY` | token kryptonlab |
| `GOOGLE_CLIENT_ID` | OAuth client ID Google |
| `GOOGLE_CLIENT_SECRET` | OAuth client secret Google |
| `YOUTUBE_REFRESH_TOKEN` | dari langkah 3 |

### 2. Google Cloud Console
- Aktifkan **YouTube Data API v3**.
- Buat **OAuth Client ID** tipe *Desktop app* (redirect `http://localhost:8080`).
- Catat client ID & secret.

### 3. Dapatkan refresh token (sekali, lokal)
```bash
export GOOGLE_CLIENT_ID="..."; export GOOGLE_CLIENT_SECRET="..."
python3 scripts/oauth_helper.py
```
Buka URL, login, izinkan. Salin token yang tampil → simpan sebagai secret `YOUTUBE_REFRESH_TOKEN`.

### 4. Push & jalankan
```bash
git init && git add . && git commit -m "auto short pipeline"
git branch -M main
git remote add origin https://github.com/qolbudr/short-automation.git
git push -u origin main
```
Repo → Actions → **Auto Short** → *Run workflow* (isi topic opsional).

## Catatan
- **Sensitif**: jangan commit `ANTHROPIC_API_KEY`, `GOOGLE_*`, `YOUTUBE_REFRESH_TOKEN`, atau `*.mp4` hasil render — `.gitignore` sudah mengecualikan.
- Kredensial yang sempat terekspos di chat sebaiknya di-rotate.
- Render di runner ubuntu bisa lebih lambat (software rendering). `timeout 3000` s di `render.sh` (50 menit).
- Skill lain bisa dipilih via input `skill` (contoh: `graph`, `kurzgesagt`).
