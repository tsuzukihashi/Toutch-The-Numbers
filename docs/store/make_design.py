#!/usr/bin/env python3
"""iPhone 用の design.json から iPad と iPhone Duo の設計を作る（同じ構成・同じ枚数）。

画布の縦横比が変わると文字と端末の取り合いが変わるので、余白と見出しの上限だけ差し替える。
数字は omoide-map（Docs/scripts/shots_v2/make_design.py）で実測して決めたものを土台にした。

  python3 docs/store/make_design.py
"""
import copy
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

VARIANTS = {
    "ipad": {
        "size": [2064, 2752],
        # 13インチの枠は frameit に無いので 12.9 インチの枠に入れる。
        # render.py は screen の大きさで生スクショを選ぶので、撮った大きさ（2064x2752）を書く
        "device": {"frame": "~/.fastlane/frameit/latest/"
                            "Apple iPad Pro (12.9-inch) (4th generation) Silver.png",
                   "frame_size": [2245, 2930], "screen": [96, 102, 2064, 2752]},
        "top_margin": 0.045, "device_top": 0.225, "device_bottom_margin": 0.035,
        "device_max_width": 0.82, "head_size": 0.066, "sub_size": 0.026,
        # iPadOS のステータスバーには本体の言語で日付とアプリ名が出る。消す
        "clean_status_bar": {"bar": 78, "keep": 1, "scan_w": 1000},
        "normalize_time": False,
    },
    "duo": {
        "size": [2853, 2007],
        "device": {"screen": [0, 0, 2853, 2007]},
        "top_margin": 0.035, "device_top": 0.215, "device_bottom_margin": 0.030,
        "text_gap": 0.015, "device_max_width": 0.84, "head_size": 0.046, "sub_size": 0.017,
        # 横長は見出しを1行につなぐ。2行にするとそのぶん端末が痩せる
        "join_head": True, "card": True,
        # 見開きの時計は右上。左上の掃除はアプリの見出しを消すのでかけない
        "normalize_time": False,
    },
}


def main():
    base = json.load(open(os.path.join(HERE, "design.json"), encoding="utf-8"))
    for name, spec in VARIANTS.items():
        d = copy.deepcopy(base)
        d["size"] = spec["size"]
        d["device"] = spec["device"]
        for key in ("top_margin", "device_top", "device_bottom_margin", "text_gap",
                    "clean_status_bar"):
            if key in spec:
                d[key] = spec[key]
        if spec.get("join_head"):
            d["join_head"] = True
        if spec.get("normalize_time") is False:
            d.pop("normalize_time", None)
        d.pop("creative", None)
        for s in d["screens"]:
            s["device_max_width"] = spec["device_max_width"]
            s["head_size"] = spec["head_size"]
            s["sub_size"] = spec["sub_size"]
            if spec.get("card"):
                s["shot_style"] = "card"
        out = os.path.join(HERE, f"design_{name}.json")
        json.dump(d, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
        print("書いた:", out)


if __name__ == "__main__":
    main()
