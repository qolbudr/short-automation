#!/usr/bin/env python3
"""Upload video ke YouTube Shorts via YouTube Data API v3 (resumable)."""
import argparse, json, os, sys, time, urllib.request, urllib.error

TOKEN_URL = "https://oauth2.googleapis.com/token"
UPLOAD_URL = "https://www.googleapis.com/upload/youtube/v3/videos"
API_URL = "https://www.googleapis.com/youtube/v3/videos"


def get_access_token(client_id, client_secret, refresh_token):
    body = urllib.parse.urlencode({
        "client_id": client_id,
        "client_secret": client_secret,
        "refresh_token": refresh_token,
        "grant_type": "refresh_token",
    }).encode()
    req = urllib.request.Request(TOKEN_URL, data=body, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r)["access_token"]
    except urllib.error.HTTPError as e:
        detail = e.read().decode(errors="ignore")
        if "invalid_grant" in detail:
            raise SystemExit(
                "YOUTUBE_REFRESH_TOKEN mati/revoked.\n"
                "Penyebab umum: OAuth consent screen masih 'Testing' -> Google paksa\n"
                "refresh token expired tiap 7 hari.\n"
                "Fix permanen: Google Cloud Console > APIs & Services > OAuth consent\n"
                "screen > Publish app (status jadi 'In production'). Lalu generate token\n"
                "baru sekali: python3 scripts/oauth_helper.py\n"
                f"detail: {detail}"
            )
        raise SystemExit(f"token exchange gagal: {e.code} {detail}")


def resumable_upload(token, path, title, description, category_id="28", privacy="public"):
    # 1. init
    meta = {
        "snippet": {"title": title, "description": description, "categoryId": category_id},
        "status": {"privacyStatus": privacy, "selfDeclaredMadeForKids": False},
    }
    headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json; charset=UTF-8"}
    init = urllib.request.Request(UPLOAD_URL + f"?uploadType=resumable&part=snippet,status",
                                  data=json.dumps(meta).encode(), headers=headers, method="POST")
    with urllib.request.urlopen(init, timeout=60) as r:
        up = r.headers["Location"]

    # 2. upload binary
    size = os.path.getsize(path)
    with open(path, "rb") as f:
        data = f.read()
    h2 = {"Authorization": f"Bearer {token}",
           "Content-Type": "application/octet-stream",
           "Content-Length": str(size)}
    req = urllib.request.Request(up, data=data, headers=h2, method="PUT")
    try:
        with urllib.request.urlopen(req, timeout=1800) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        # retry partial
        body = e.read().decode(errors="ignore")
        raise RuntimeError(f"upload gagal: {e.code} {body}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--video", required=True)
    ap.add_argument("--title", default=None)
    ap.add_argument("--description", default="")
    ap.add_argument("--privacy", default="public")
    a = ap.parse_args()

    cid = os.environ["GOOGLE_CLIENT_ID"]
    csec = os.environ["GOOGLE_CLIENT_SECRET"]
    rt = os.environ["YOUTUBE_REFRESH_TOKEN"]

    if not a.title:
        a.title = os.path.splitext(os.path.basename(a.video))[0].replace("-", " ").title()

    tok = get_access_token(cid, csec, rt)
    res = resumable_upload(tok, a.video, a.title, a.description, privacy=a.privacy)
    print("UPLOADED_VIDEO_ID=" + res["id"])


if __name__ == "__main__":
    main()
