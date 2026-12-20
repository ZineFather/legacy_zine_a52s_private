#!/usr/bin/env python3
#
# Merge Samsung wallpaper-res resources from multiple sources into one
# decoded APK tree (apktool decoded base) and optimize the media files.
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
import argparse
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile


def log(msg):
    print(f"[merge-wallpapers] {msg}", flush=True)


def add_file(root, src_path=None, src_bytes=None, res_type="raw", res_name="", ext=""):
    if not re.fullmatch(r"[a-z][a-z0-9_]*", res_name):
        raise ValueError(f"invalid resource name: {res_name}")
    sub = "raw" if res_type == "raw" else "drawable-nodpi"
    dst_dir = os.path.join(root, "res", sub)
    os.makedirs(dst_dir, exist_ok=True)
    dst = os.path.join(dst_dir, f"{res_name}.{ext}")
    if src_path is not None:
        shutil.copyfile(src_path, dst)
    else:
        with open(dst, "wb") as f:
            f.write(src_bytes)
    return dst


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True, help="apktool decoded base apk (v15 One UI 7)")
    ap.add_argument("--v14", required=True, help="apktool decoded v14 (One UI 6) apk")
    ap.add_argument("--jewel-res", required=True, help="Jewel repo app/src/main/res directory")
    ap.add_argument("--s24u-module", required=True, help="S24 Ultra wallpaper module zip")
    ap.add_argument("--reph", required=True, help="directory with Reph APKs")
    ap.add_argument("--out", required=True, help="output decoded apk directory")
    ap.add_argument("--ffmpeg", default="ffmpeg")
    ap.add_argument("--ffprobe", default="ffprobe")
    ap.add_argument("--ffmpeg-jobs", type=int, default=1)
    ap.add_argument("--no-optimize", action="store_true")
    args = ap.parse_args()

    if os.path.exists(args.out):
        shutil.rmtree(args.out)
    shutil.copytree(args.base, args.out)

    draw_dir = os.path.join(args.out, "res", "drawable-nodpi")
    raw_dir = os.path.join(args.out, "res", "raw")
    os.makedirs(draw_dir, exist_ok=True)
    os.makedirs(raw_dir, exist_ok=True)

    json_path = os.path.join(raw_dir, "resources_info.json")
    data = json.load(open(json_path))
    phone = data["phone"]
    next_idx = max(e["index"] for e in phone) + 1

    pub_path = os.path.join(args.out, "res", "values", "public.xml")
    pub = open(pub_path).read()
    used = {}
    for t, _n, i in re.findall(
        r'<public type="([^"]+)" name="([^"]+)" id="0x([0-9a-f]+)"', pub
    ):
        used.setdefault(t, []).append(int(i, 16))
    nextids = {t: max(v) + 1 for t, v in used.items()}
    public_add = []

    def reg_public(t, name):
        if t not in nextids:
            nextids[t] = 0x7F010000 if t == "drawable" else 0x7F020000
        nid = nextids[t]
        nextids[t] = nid + 1
        public_add.append(f'    <public type="{t}" name="{name}" id="0x{nid:08x}" />')

    def append_entry(e, filename):
        nonlocal next_idx
        e = dict(e)
        e["index"] = next_idx
        next_idx += 1
        e["isDefault"] = False
        e["filename"] = filename
        e.pop("type_params", None)
        phone.append(e)

    counts = {"static": 0, "video": 0}

    def add_static_from_dir(src_dir, filename, name_prefix):
        base, ext = os.path.splitext(filename)
        src = None
        for cand_ext in (".webp", ".png", ".jpg"):
            cand = os.path.join(src_dir, base + cand_ext)
            if os.path.exists(cand):
                src = cand
                ext = cand_ext
                break
        if src is None:
            raise FileNotFoundError(f"missing static wallpaper: {filename} in {src_dir}")
        res_name = f"{name_prefix}_{base.lower()}"
        res_name = re.sub(r"[^a-z0-9_]", "_", res_name)
        add_file(args.out, src_path=src, res_type="drawable", res_name=res_name, ext=ext[1:])
        reg_public("drawable", res_name)
        counts["static"] += 1
        return res_name + ext

    # ---------- v14 (One UI 6 / S23 set: 4 live + 8 static) ----------
    vd = json.load(open(os.path.join(args.v14, "res", "raw", "resources_info.json")))
    for e in vd["phone"]:
        fn = e["filename"]
        if e.get("type") == 8:
            name = "zw_oneui6_video_" + os.path.splitext(fn)[0].lower()
            add_file(
                args.out,
                src_path=os.path.join(args.v14, "res", "raw", fn),
                res_type="raw",
                res_name=name,
                ext="mp4",
            )
            reg_public("raw", name)
            counts["video"] += 1
            append_entry(e, name + ".mp4")
        else:
            new_fn = add_static_from_dir(
                os.path.join(args.v14, "res", "drawable-nodpi"), fn, "zw_oneui6_wall"
            )
            append_entry(e, new_fn)

    # ---------- S24 Ultra statics (from S24U wallpaper-res inside module zip) ----------
    with zipfile.ZipFile(args.s24u_module) as mz:
        s24u_apk = None
        for n in mz.namelist():
            if n.endswith("wallpaper-res/wallpaper-res.apk"):
                s24u_apk = n
                break
        if s24u_apk is None:
            raise RuntimeError("wallpaper-res.apk not found inside S24U module zip")
        with mz.open(s24u_apk) as f:
            tmp = tempfile.NamedTemporaryFile(delete=False)
            shutil.copyfileobj(f, tmp, 1 << 20)
            tmp.close()
            s24u_path = tmp.name
    try:
        with zipfile.ZipFile(s24u_path) as sz:
            sd = json.loads(sz.read("res/raw/resources_info.json"))
            for e in sd["phone"]:
                if e.get("type") != 0:
                    continue
                b = os.path.splitext(e["filename"])[0]
                member = f"res/drawable-nodpi-v4/{b}.webp"
                if member not in sz.namelist():
                    member = f"res/drawable-nodpi-v4/{b}.png"
                name = "zw_s24u_wall_" + b.lower()
                add_file(args.out, src_bytes=sz.read(member), res_type="drawable", res_name=name, ext="webp")
                reg_public("drawable", name)
                counts["static"] += 1
                append_entry(e, name + ".webp")
    finally:
        os.unlink(s24u_path)

    # ---------- Jewel collection (A/M/S series static + live) ----------
    jd = json.load(open(os.path.join(args.jewel_res, "raw", "resources_info.json")))
    for e in jd["phone"]:
        fn = e["filename"]
        if e.get("type") == 8:
            name = "zw_jewel_video_" + os.path.splitext(fn)[0].lower()
            add_file(
                args.out,
                src_path=os.path.join(args.jewel_res, "raw", fn),
                res_type="raw",
                res_name=name,
                ext="mp4",
            )
            reg_public("raw", name)
            counts["video"] += 1
            append_entry(e, name + ".mp4")
        else:
            new_fn = add_static_from_dir(
                os.path.join(args.jewel_res, "drawable-nodpi-v4"), fn, "zw_jewel_wall"
            )
            append_entry(e, new_fn)

    # ---------- Reph ports (live wallpapers extracted from standalone APKs) ----------
    def add_zip_video(apk_name, member, name):
        with zipfile.ZipFile(os.path.join(args.reph, apk_name)) as rz:
            blob = rz.read(member)
        add_file(args.out, src_bytes=blob, res_type="raw", res_name=name, ext="mp4")
        reg_public("raw", name)
        counts["video"] += 1
        append_entry(
            {
                "which": 2,
                "screen": 0,
                "type": 8,
                "frame_no": 0,
                "cmf_info": [""],
            },
            name + ".mp4",
        )

    for n in (1, 2, 3, 4, 5):
        add_zip_video("s22.apk", f"assets/lwp{n}.mp4", f"zw_s22_live_{n}")
    add_zip_video("s24u_aod.apk", "assets/home.mp4", "zw_s24u_live_home")
    add_zip_video("s24u_aod.apk", "assets/lock.mp4", "zw_s24u_live_lock")
    add_zip_video("s25e.apk", "assets/lwp.mp4", "zw_s25e_live_1")
    add_zip_video("s25e.apk", "res/raw/home.mp4", "zw_s25e_live_2")

    with open(json_path, "w") as f:
        json.dump(data, f, separators=(",", ":"))

    if public_add:
        pub2 = pub.replace("</resources>", "\n".join(public_add) + "\n</resources>")
        with open(pub_path, "w") as f:
            f.write(pub2)

    log(
        f"merged entries: {len(phone)} total "
        f"(+{counts['static']} static, +{counts['video']} live)"
    )

    if args.no_optimize:
        return

    # ---------- Optimize static wallpapers (resize to 2400px, convert to webp) ----------
    def probe(path):
        out = subprocess.run(
            [
                args.ffprobe,
                "-v",
                "error",
                "-select_streams",
                "v:0",
                "-show_entries",
                "stream=codec_name,width,height",
                "-of",
                "json",
                path,
            ],
            capture_output=True,
            text=True,
        )
        try:
            st = json.loads(out.stdout)["streams"][0]
            return st.get("codec_name"), int(st.get("width") or 0), int(st.get("height") or 0)
        except Exception:
            return None, 0, 0

    json_ext_fix = {}
    static_files = sorted(
        glob.glob(os.path.join(draw_dir, "*.webp")) + glob.glob(os.path.join(draw_dir, "*.png"))
    )
    resized_static = 0
    for f in static_files:
        base_name = os.path.basename(f)
        stem, ext = os.path.splitext(base_name)
        if not (stem.startswith("Wallpaper_") or stem.startswith("zw_")):
            continue
        if stem.startswith("zw_") and "dex" in stem:
            continue
        if os.path.getsize(f) < 600_000:
            continue
        tmp_out = f + ".opt.webp"
        cmd = [
            args.ffmpeg,
            "-hide_banner",
            "-loglevel",
            "error",
            "-y",
            "-i",
            f,
            "-vf",
            "scale=w='min(2400,iw)':h='min(2400,ih)':force_original_aspect_ratio=decrease:force_divisible_by=2",
            "-c:v",
            "libwebp",
            "-quality",
            "100",
            tmp_out,
        ]
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode != 0 or not os.path.exists(tmp_out) or os.path.getsize(tmp_out) == 0:
            log(f"webp resize failed, keeping original: {base_name} ({r.stderr.strip()[:120]})")
            if os.path.exists(tmp_out):
                os.unlink(tmp_out)
            continue
        if os.path.getsize(tmp_out) >= os.path.getsize(f) and ext == ".webp":
            os.unlink(tmp_out)
            continue
        target = os.path.join(draw_dir, stem + ".webp")
        os.replace(tmp_out, target)
        if ext != ".webp":
            os.unlink(f)
            json_ext_fix[base_name] = stem + ".webp"
        resized_static += 1
    if json_ext_fix:
        changed = False
        for e in data["phone"]:
            if e.get("filename") in json_ext_fix:
                e["filename"] = json_ext_fix[e["filename"]]
                changed = True
        if changed:
            with open(json_path, "w") as f:
                json.dump(data, f, separators=(",", ":"))
    log(f"optimized static wallpapers: {resized_static}")

    # ---------- Optimize live wallpapers (HEVC 1080p, skip already efficient HEVC) ----------
    videos = sorted(glob.glob(os.path.join(raw_dir, "*.mp4")))
    encoded = 0
    kept = 0
    saved_bytes = 0
    for f in videos:
        size = os.path.getsize(f)
        codec, w, h = probe(f)
        if codec == "hevc" and size <= 22 * 1024 * 1024:
            kept += 1
            continue
        vf = "setsar=1:1" if w <= 1080 else "scale=1080:-2,setsar=1:1"
        tmp_out = f + ".opt.mp4"
        cmd = [
            args.ffmpeg,
            "-hide_banner",
            "-loglevel",
            "error",
            "-y",
            "-i",
            f,
            "-map",
            "0:v:0",
            "-map",
            "0:a?",
            "-c:v",
            "libx265",
            "-tag:v",
            "hvc1",
            "-preset",
            "fast",
            "-crf",
            "23",
            "-c:a",
            "copy",
            "-movflags",
            "use_metadata_tags",
            "-map_metadata",
            "0",
            "-vf",
            vf,
            "-video_track_timescale",
            "60000",
            tmp_out,
        ]
        r = subprocess.run(cmd, capture_output=True, text=True)
        if r.returncode != 0 or not os.path.exists(tmp_out) or os.path.getsize(tmp_out) == 0:
            log(f"video encode failed, keeping original: {os.path.basename(f)} ({r.stderr.strip()[:120]})")
            if os.path.exists(tmp_out):
                os.unlink(tmp_out)
            kept += 1
            continue
        new_size = os.path.getsize(tmp_out)
        if new_size >= size:
            os.unlink(tmp_out)
            kept += 1
            continue
        saved_bytes += size - new_size
        os.replace(tmp_out, f)
        encoded += 1
        log(f"re-encoded {os.path.basename(f)}: {size//1024} KiB -> {new_size//1024} KiB")
    log(
        f"optimized live wallpapers: {encoded} re-encoded, {kept} kept, "
        f"saved {saved_bytes // (1024*1024)} MiB"
    )


if __name__ == "__main__":
    sys.exit(main())
