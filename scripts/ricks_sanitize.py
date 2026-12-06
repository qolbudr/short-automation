#!/usr/bin/env python3
"""Sanitasi story.js: ganti nama karakter yang tak dikenal ke 'civA'.
Path: python3 ricks_sanitize.py <story.js>
Nama karakter valid: dibaca dari engine/web/roman.js OUTFITS.
"""
import re, sys, os

VALID = {"legion", "old", "toga", "civA", "civB", "civC", "workA", "workB"}

def main():
    path = sys.argv[1]
    src = open(path, encoding="utf-8").read()
    # tangkap semua string arg kedua R(T, 'X') dan romanFront(p,'X')
    pat = re.compile(r"\bR\(T,\s*['\"]([a-zA-Z0-9_]+)['\"]|\bromanFront\(p,\s*['\"]([a-zA-Z0-9_]+)['\"]")
    changed = []
    def repl(m):
        name = m.group(1) or m.group(2)
        if name not in VALID:
            changed.append(name)
            # ganti dengan nama valid, pertahankan format
            return m.group(0).replace(name, "civA")
        return m.group(0)
    out = pat.sub(repl, src)
    if changed:
        open(path, "w", encoding="utf-8").write(out)
        print("SANITIZE: ganti karakter tak dikenal ->", sorted(set(changed)))
    else:
        print("SANITIZE: bersih")

if __name__ == "__main__":
    main()
