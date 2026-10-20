#!/usr/bin/env python3
"""ストア用スクショ（iPhone / iPad / Duo）とヘッダー・検索結果の絵を組む。

  python3 docs/store/render_all.py

生スクショ: fastlane/store_refresh/raw/<端末>/<ロケール>/（scripts/store/capture_shots.sh）
出力:       fastlane/store_refresh/{iphone,ipad,duo,creative}/<ロケール>/
"""
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
S = os.path.expanduser("~/.claude/skills/store-screenshot-studio/scripts")
ROOT = os.path.join(REPO, "fastlane", "store_refresh")
DESIGNS = {"iphone": "design.json", "ipad": "design_ipad.json", "duo": "design_duo.json"}


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(r.stdout + r.stderr)
    print(r.stdout.strip())


def main():
    run([sys.executable, os.path.join(HERE, "make_design.py")])
    copy = os.path.join(HERE, "copy.json")
    for locale in json.load(open(copy, encoding="utf-8")):
        for device, design in DESIGNS.items():
            out = os.path.join(ROOT, device, locale)
            for old in os.listdir(out) if os.path.isdir(out) else []:
                os.remove(os.path.join(out, old))
            run([sys.executable, os.path.join(S, "render.py"), os.path.join(HERE, design), copy,
                 "--locale", locale, "--shots-dir", os.path.join(ROOT, "raw", device, locale),
                 "--out", out])
        run([sys.executable, os.path.join(S, "creative.py"), os.path.join(HERE, "design.json"),
             copy, "--locale", locale, "--shots-dir", os.path.join(ROOT, "raw", "iphone", locale),
             "--out", os.path.join(ROOT, "creative", locale)])


if __name__ == "__main__":
    main()
