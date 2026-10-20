#!/usr/bin/env python3
"""xcresult から持ち出した添付を、1画面1枚の生スクショにそろえる。

  pick_screens.py <attachments dir> <out dir> <WxH>

- 画面が2つある端末（iPhone Duo）は `<名前>__screen0/1` の2枚が来る。
  消えている側は真っ黒なので、**大きいほう（同じなら明るいほう）**を採る
- Duo の内側は縦向き（2007x2853）で返るので、時計回りに90度回して横長にする
- 最後に大きさが WxH か確かめる。違えば止める（畳まれている・別の端末で撮った）
"""
import json
import os
import sys

from PIL import Image, ImageStat


def main():
    src, out, want = sys.argv[1], sys.argv[2], tuple(int(v) for v in sys.argv[3].split("x"))
    manifest = json.load(open(os.path.join(src, "manifest.json")))
    groups = {}
    for test in manifest:
        for att in test.get("attachments", []):
            name = att.get("suggestedHumanReadableName") or att["exportedFileName"]
            base = name.split("__screen")[0]
            groups.setdefault(base, []).append(os.path.join(src, att["exportedFileName"]))
    if not groups:
        sys.exit(f"{src} に添付がありません")
    bad = []
    for base, paths in sorted(groups.items()):
        def score(p):
            im = Image.open(p)
            return (im.width * im.height, ImageStat.Stat(im.convert("L")).mean[0])
        best = max(paths, key=score)
        im = Image.open(best).convert("RGB")
        if ImageStat.Stat(im.convert("L")).mean[0] < 8:
            bad.append(f"{base}: 真っ黒")
            continue
        if want[0] > want[1] and im.width < im.height:
            im = im.transpose(Image.Transpose.ROTATE_270)   # 時計回りに90度
        # UI テストの Duo は 1px 欠けて返る（2852x2006）。2px までは寄せる
        if im.size != want and abs(im.width - want[0]) <= 2 and abs(im.height - want[1]) <= 2:
            im = im.resize(want, Image.LANCZOS)
        if im.size != want:
            bad.append(f"{base}: {im.size[0]}x{im.size[1]}（{want[0]}x{want[1]} のはず）")
            continue
        im.save(os.path.join(out, f"{base}.png"))
        print(f"  {base}.png {im.size[0]}x{im.size[1]}")
    if bad:
        sys.exit("\n".join(bad))


if __name__ == "__main__":
    main()
