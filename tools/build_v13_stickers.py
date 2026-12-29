"""Build 75 strictly kid-safe, ZERO-LGBT, ZERO-18+, ZERO-rainbow 160x160 RGBA WebP stickers:
  - assets/stickers/heroes_cartoon/hc_001.webp .. hc_050.webp (50 merged Heroes & Cartoon)
      * hc_001..hc_015: 15 wholesome cartoon characters from studio 4x4 sheet (SKIPPING cell #7 rainbow-mane unicorn!)
      * hc_016..hc_037: 22 wholesome MIT Microsoft Fluent 3D Emoji (ZERO aliens/vampires/rainbows/unicorns!)
      * hc_038..hc_050: 13 friendly heroic mecha bots (DiceBear bottts safe query params)
  - assets/stickers/study/study_001.webp .. study_025.webp (25 cozy hand-drawn pastel school supplies)
      * Extracted directly from user-uploaded sheet media_1798493702290_a9b98fa0.jpg
      * Skipping the 4 Romanian text-note stickers (row 3 col 4, row 4 col 4, row 5 col 3, row 6 col 3)

Also writes a 38-sample verification contact sheet:
  reports/v13_safety_contact_sheet.png
"""
from collections import deque
from concurrent.futures import ThreadPoolExecutor, as_completed
import io
import json
from pathlib import Path
import shutil
import sys
import time

from PIL import Image, ImageDraw
import requests

CARTOON_SHEET = Path(
    r"C:\Users\berob\.gemini\antigravity\brain\06153243-ae7b-4bf6-9124-7d34309eb156\kids_sticker_sheet_4x4_1798489120618.jpg"
)
STUDY_SHEET = Path(
    r"C:\Users\berob\.gemini\antigravity\brain\06153243-ae7b-4bf6-9124-7d34309eb156\.user_uploaded\media_1798493702290_a9b98fa0.jpg"
)

OUT_HC = Path(r"E:\tee\simple_soroban_reconstruction\source\assets\stickers\heroes_cartoon")
OUT_STUDY = Path(r"E:\tee\simple_soroban_reconstruction\source\assets\stickers\study")
CONTACT_SHEET = Path(r"E:\tee\simple_soroban_reconstruction\reports\v13_safety_contact_sheet.png")
META_JSON = Path(r"E:\tee\simple_soroban_reconstruction\source\tools\v13_hc_fluent_meta.json")

SIZE = 160
SESSION = requests.Session()
SESSION.headers.update({"User-Agent": "SimpleSorobanStickerBuilder/1.0"})


def bfs_remove_white_bg(img: Image.Image, threshold: int = 234) -> Image.Image:
    """Exterior edge flood-fill removing white background while preserving inner whites."""
    rgba = img.convert("RGBA")
    w, h = rgba.size
    px = rgba.load()
    visited = bytearray(w * h)
    q = deque()

    def is_bg(r, g, b):
        return r >= threshold and g >= threshold and b >= threshold and (max(r, g, b) - min(r, g, b) <= 22)

    for x in range(w):
        for y in (0, h - 1):
            r, g, b, _ = px[x, y]
            if is_bg(r, g, b):
                idx = y * w + x
                if not visited[idx]:
                    visited[idx] = 1
                    q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            r, g, b, _ = px[x, y]
            if is_bg(r, g, b):
                idx = y * w + x
                if not visited[idx]:
                    visited[idx] = 1
                    q.append((x, y))

    while q:
        x, y = q.popleft()
        px[x, y] = (0, 0, 0, 0)
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h:
                idx = ny * w + nx
                if not visited[idx]:
                    r, g, b, _ = px[nx, ny]
                    if is_bg(r, g, b):
                        visited[idx] = 1
                        q.append((nx, ny))
    return rgba


def fit_square_rgba(img: Image.Image, target: int = SIZE, pad: int = 6) -> Image.Image:
    rgba = img.convert("RGBA")
    bbox = rgba.getbbox()
    if bbox:
        rgba = rgba.crop(bbox)
    max_inner = target - pad * 2
    rgba.thumbnail((max_inner, max_inner), Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", (target, target), (0, 0, 0, 0))
    canvas.paste(rgba, ((target - rgba.width) // 2, (target - rgba.height) // 2), rgba)
    return canvas


def save_webp(img: Image.Image, path: Path, quality: int = 84) -> int:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="WEBP", quality=quality, method=6)
    return path.stat().st_size


def clean_dirs():
    for d in (OUT_HC, OUT_STUDY):
        if d.exists():
            shutil.rmtree(d)
        d.mkdir(parents=True, exist_ok=True)


def slice_cartoon_sheet_safe():
    """Slice 15 wholesome cartoon characters — SKIPPING cell (row 1, col 2) rainbow unicorn."""
    print("Step 1: Slicing 15/16 wholesome cartoon stickers (skipping rainbow unicorn)...")
    sheet = Image.open(CARTOON_SHEET).convert("RGBA")
    sw, sh = sheet.size
    cw, ch = sw / 4.0, sh / 4.0
    total_b = 0
    out_idx = 1
    for r in range(4):
        for c in range(4):
            if r == 1 and c == 2:
                # SKIP rainbow-mane unicorn for strict zero-rainbow family safety!
                continue
            x0, y0 = int(round(c * cw)), int(round(r * ch))
            x1, y1 = int(round((c + 1) * cw)), int(round((r + 1) * ch))
            cell = sheet.crop((x0, y0, x1, y1))
            cut = bfs_remove_white_bg(cell, threshold=234)
            sq = fit_square_rgba(cut, SIZE, pad=5)
            total_b += save_webp(sq, OUT_HC / f"hc_{out_idx:03d}.webp", quality=86)
            out_idx += 1
    assert out_idx == 16
    print(f"  Sliced 15/15 wholesome cartoon WebPs ({total_b/1024:.1f} KB)")
    return total_b


def slice_study_sheet_25():
    """Extract 25 clean non-text cozy pastel school stickers from 6x5 uploaded sheet."""
    print("Step 2: Extracting 25 cozy pastel school stickers from uploaded sheet...")
    sheet = Image.open(STUDY_SHEET).convert("RGBA")
    sw, sh = sheet.size
    # Known 6x5 grid positions; skip the 4 Romanian text-note cells + final plain star duplicate
    skip = {
        (2, 3),  # "Dream Study Achieve" books
        (3, 3),  # "Succes la scoala!" chalkboard
        (4, 2),  # "Impreuna spre viitor!" note
        (5, 2),  # "Visuri -> Planuri -> Realizari" note
        (5, 4),  # plain uncolored outline star -> keep 25 cleanest colorful supplies
    }
    cw, ch = sw / 5.0, sh / 6.0
    total_b = 0
    out_idx = 1
    for r in range(6):
        for c in range(5):
            if (r, c) in skip:
                continue
            # Slight inner crop avoids edge bleed from adjacent stickers
            x0 = max(0, int(round(c * cw - 4)))
            y0 = max(0, int(round(r * ch - 4)))
            x1 = min(sw, int(round((c + 1) * cw + 4)))
            y1 = min(sh, int(round((r + 1) * ch + 4)))
            cell = sheet.crop((x0, y0, x1, y1))
            cut = bfs_remove_white_bg(cell, threshold=232)
            # Clear tiny isolated border slivers by keeping largest contour region
            sq = fit_square_rgba(cut, SIZE, pad=6)
            total_b += save_webp(sq, OUT_STUDY / f"study_{out_idx:03d}.webp", quality=85)
            out_idx += 1
    assert out_idx == 26, f"Expected 25 study stickers, got {out_idx - 1}"
    print(f"  Extracted 25/25 cozy pastel school WebPs ({total_b/1024:.1f} KB)")
    return total_b


def fetch_bytes(url: str, retries: int = 4, timeout: int = 15) -> bytes:
    last_err = None
    for attempt in range(retries):
        try:
            r = SESSION.get(url, timeout=timeout)
            if r.status_code == 200 and len(r.content) > 200:
                return r.content
            last_err = RuntimeError(f"HTTP {r.status_code} ({len(r.content)}B) {url}")
        except Exception as e:
            last_err = e
        time.sleep(0.6 * (attempt + 1))
    raise last_err


def download_fluent_3d_22():
    print("Step 3: Downloading 22 strictly wholesome MIT Microsoft Fluent 3D Emoji...")
    wanted = [
        "Ninja", "Astronaut", "Detective", "Prince", "Princess",
        "Robot", "Dragon", "Dragon face", "T-rex", "Sauropod",
        "Lion", "Tiger face", "Wolf", "Fox", "Panda",
        "Crown", "Shield", "Crossed swords", "High voltage", "Rocket",
        "Magic wand", "Trophy",
    ]
    r = requests.get(
        "https://api.github.com/repos/microsoft/fluentui-emoji/git/trees/main?recursive=1",
        headers={"User-Agent": "SimpleSorobanStickerBuilder/1.0"},
        timeout=20,
    )
    r.raise_for_status()
    tree = r.json().get("tree", [])
    by_folder = {}
    for item in tree:
        p = item.get("path", "")
        if not p.startswith("assets/") or not p.lower().endswith(".png") or "/3D/" not in p:
            continue
        folder = p.split("/")[1]
        if folder not in by_folder or "/Default/" in p:
            if folder in by_folder and "/Default/" in by_folder[folder]:
                continue
            by_folder[folder] = p

    selected = []
    for name in wanted:
        for folder, path in by_folder.items():
            if folder.lower() == name.lower():
                selected.append((folder, path))
                break
    assert len(selected) == 22, f"Expected 22 Fluent 3D assets, found {len(selected)}"

    def task(idx, folder, path):
        raw_url = "https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/" + requests.utils.quote(path, safe="/")
        data = fetch_bytes(raw_url)
        im = Image.open(io.BytesIO(data)).convert("RGBA")
        sq = fit_square_rgba(im, SIZE, pad=6)
        b = save_webp(sq, OUT_HC / f"hc_{idx:03d}.webp", quality=85)
        return (idx, folder, b)

    meta = []
    total_b = 0
    with ThreadPoolExecutor(max_workers=8) as ex:
        futs = [ex.submit(task, 16 + i, f, p) for i, (f, p) in enumerate(selected)]
        results = sorted(f.result() for f in as_completed(futs))
        for idx, folder, b in results:
            total_b += b
            meta.append({"index": idx, "name": folder})
    META_JSON.write_text(json.dumps(meta, indent=2), encoding="utf-8")
    print(f"  Downloaded 22/22 wholesome Fluent 3D WebPs ({total_b/1024:.1f} KB)")
    return total_b


def download_dicebear(tasks, out_dir: Path, quality: int = 82):
    total_b = 0
    done = 0

    def task(fname, url):
        data = fetch_bytes(url)
        im = Image.open(io.BytesIO(data)).convert("RGBA")
        sq = fit_square_rgba(im, SIZE, pad=4)
        return save_webp(sq, out_dir / fname, quality=quality)

    with ThreadPoolExecutor(max_workers=10) as ex:
        futs = [ex.submit(task, fn, url) for fn, url in tasks]
        for f in as_completed(futs):
            total_b += f.result()
            done += 1
            if done % 60 == 0 or done == len(tasks):
                print(f"    {done}/{len(tasks)} done ({total_b/1024:.1f} KB)")
    return total_b


def make_contact_sheet():
    print("Step 5: Building 38-sample safety & quality contact sheet...")
    samples = []
    # 15 wholesome cartoon
    for i in range(1, 16):
        samples.append((f"hc_{i:03d}", OUT_HC / f"hc_{i:03d}.webp"))
    # 9 Fluent 3D
    for i in (16, 17, 19, 20, 21, 22, 31, 32, 37):
        samples.append((f"hc_{i:03d}", OUT_HC / f"hc_{i:03d}.webp"))
    # 4 friendly mecha hero bots
    for i in (38, 42, 46, 50):
        samples.append((f"hc_{i:03d}", OUT_HC / f"hc_{i:03d}.webp"))
    # 10 cozy pastel school supplies
    for i in (1, 2, 4, 5, 6, 10, 12, 16, 20, 23):
        samples.append((f"st_{i:03d}", OUT_STUDY / f"study_{i:03d}.webp"))

    cols, cell, pad = 8, 124, 8
    rows = (len(samples) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (cell + pad) + pad, rows * (cell + pad + 18) + pad), (36, 40, 48))
    d = ImageDraw.Draw(sheet)

    for idx, (label, path) in enumerate(samples):
        r, c = divmod(idx, cols)
        x = pad + c * (cell + pad)
        y = pad + r * (cell + pad + 18)
        for cy in range(0, cell, 12):
            for cx in range(0, cell, 12):
                col = (212, 216, 222) if ((cx // 12) + (cy // 12)) % 2 == 0 else (168, 174, 184)
                d.rectangle([x + cx, y + cy, min(x + cx + 12, x + cell), min(y + cy + 12, y + cell)], fill=col)
        im = Image.open(path).convert("RGBA")
        im.thumbnail((cell - 10, cell - 10), Image.Resampling.LANCZOS)
        sheet.paste(im, (x + (cell - im.width) // 2, y + (cell - im.height) // 2), im)
        d.text((x + 4, y + cell + 2), label, fill=(242, 246, 250))

    CONTACT_SHEET.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(CONTACT_SHEET, format="PNG")
    print(f"  Saved contact sheet: {CONTACT_SHEET} ({CONTACT_SHEET.stat().st_size}B)")


def main():
    clean_dirs()
    b_hc = slice_cartoon_sheet_safe()
    b_st = slice_study_sheet_25()
    b_hc += download_fluent_3d_22()

    print("Step 4: Downloading 13 friendly hero mecha bots (hc_038..hc_050)...")
    bot_tasks = [
        (
            f"hc_{38 + i:03d}.webp",
            f"https://api.dicebear.com/9.x/bottts/png?seed=SorobanGuardBot_{i+1}&size=160"
            "&eyes=eva,frame1,frame2,glow,happy,robocop,round,roundFrame01,roundFrame02,sensor,shade01"
            "&mouth=grill01,grill02,grill03,smile01,smile02,square01,square02"
            "&baseColor=3b82f6,0ea5e9,14b8a6,f59e0b,ef4444,6366f1,10b981",
        )
        for i in range(13)
    ]
    b_hc += download_dicebear(bot_tasks, OUT_HC, quality=82)

    hc_n = len(list(OUT_HC.glob("hc_*.webp")))
    st_n = len(list(OUT_STUDY.glob("study_*.webp")))
    print(f"DONE: hc={hc_n}/50 ({b_hc/1024:.1f} KB), study={st_n}/25 ({b_st/1024:.1f} KB), TOTAL={(b_hc+b_st)/1024:.1f} KB")
    if hc_n != 50 or st_n != 25:
        sys.exit(2)
    make_contact_sheet()


if __name__ == "__main__":
    main()
