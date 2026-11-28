#!/usr/bin/env python3
"""Bantu dapatkan refresh token YouTube sekali.

Cara pakai (lokal, sekali saja):
  1. Buat OAuth Client ID tipe "Desktop app" di Google Cloud Console,
     aktifkan YouTube Data API v3.
  2. GOOGLE_CLIENT_ID=... GOOGLE_CLIENT_SECRET=... python3 oauth_helper.py
  3. Buka URL, login, izinkan. Token tampil; simpan sebagai GitHub Secret.
"""
import http.server, os, socketserver, sys, urllib.parse, urllib.request, json, re

CLIENT_ID = os.environ.get("GOOGLE_CLIENT_ID", "")
CLIENT_SECRET = os.environ.get("GOOGLE_CLIENT_SECRET", "")
REDIRECT = "http://localhost:8080/"
SCOPE = "https://www.googleapis.com/auth/youtube.upload"
AUTH_URL = "https://accounts.google.com/o/oauth2/v2/auth"
TOKEN_URL = "https://oauth2.googleapis.com/token"
code_holder = {}


class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        q = urllib.parse.urlparse(self.path)
        if q.path == "/":
            params = urllib.parse.parse_qs(q.query)
            code = params.get("code", [None])[0]
            if code:
                code_holder["code"] = code
                self.send_response(200)
                self.end_headers()
                self.wfile.write(b"OK, tutup browser.")
            else:
                self.send_response(400); self.end_headers()
        else:
            self.send_response(404); self.end_headers()

    def log_message(self, *a):
        pass


def exchange(code):
    body = urllib.parse.urlencode({
        "code": code, "client_id": CLIENT_ID, "client_secret": CLIENT_SECRET,
        "redirect_uri": REDIRECT, "grant_type": "authorization_code",
    }).encode()
    req = urllib.request.Request(TOKEN_URL, data=body, method="POST")
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def main():
    if not CLIENT_ID or not CLIENT_SECRET:
        print("set GOOGLE_CLIENT_ID dan GOOGLE_CLIENT_SECRET dulu"); sys.exit(1)
    cfg = urllib.parse.urlencode({
        "client_id": CLIENT_ID, "redirect_uri": REDIRECT,
        "response_type": "code", "scope": SCOPE,
        "access_type": "offline", "prompt": "consent",
    })
    print("Buka URL ini:\n" + f"{AUTH_URL}?{cfg}\n")
    with socketserver.TCPServer(("", 8080), Handler) as httpd:
        httpd.handle_request()  # tunggu 1 request
    tok = exchange(code_holder["code"])
    if "refresh_token" not in tok:
        print("ERROR: tidak ada refresh_token. Pastikan access_type=offline & prompt=consent, lalu ulangi.")
        print("response:", json.dumps(tok, indent=2)); sys.exit(1)
    print("\nREFRESH_TOKEN (simpan sebagai GitHub secret YOUTUBE_REFRESH_TOKEN):")
    print(tok["refresh_token"])


if __name__ == "__main__":
    main()
