"""
產生 SpaceDraft 1024x1024 RGB（無透明通道）App Icon PNG。
App Store Connect 嚴格要求 AppIcon 不得包含 Alpha 通道；此腳本使用純 Python 標準庫或 Pillow 產生。
"""
import math
import struct
import zlib
from pathlib import Path

WIDTH = 1024
HEIGHT = 1024


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def point_to_segment_dist(px: float, py: float, x1: float, y1: float, x2: float, y2: float) -> float:
    dx, dy = x2 - x1, y2 - y1
    len_sq = dx * dx + dy * dy
    if len_sq == 0:
        return math.hypot(px - x1, py - y1)
    t = max(0.0, min(1.0, ((px - x1) * dx + (py - y1) * dy) / len_sq))
    return math.hypot(px - (x1 + t * dx), py - (y1 + t * dy))


def build_icon_rgb() -> bytes:
    # 藍圖風格漸層背景 + 建築等角 3D 房間線框 + 2D 尺寸標尺
    cx, cy = 512.0, 520.0
    r = 285.0
    dx = r * math.cos(math.radians(30))
    dy = r * math.sin(math.radians(30))

    # 等角立方體房間頂點（打開正前方讓內部空間清晰可見）
    top_n = (cx, cy - r)
    top_e = (cx + dx, cy - dy)
    top_w = (cx - dx, cy - dy)
    bot_n = (cx, cy)
    bot_e = (cx + dx, cy + dy)
    bot_w = (cx - dx, cy + dy)
    bot_s = (cx, cy + r)

    # 主要結構線段
    outer_segments = [
        (top_n, top_e),
        (top_n, top_w),
        (top_e, bot_e),
        (top_w, bot_w),
        (bot_w, bot_s),
        (bot_e, bot_s),
    ]
    inner_segments = [
        (top_n, bot_n),
        (bot_n, bot_e),
        (bot_n, bot_w),
    ]
    # 室內家具小方塊等角示意（左下角沙發/床區塊）
    accent_segments = [
        ((cx - 115, cy + 40), (cx - 15, cy - 18)),
        ((cx - 15, cy - 18), (cx + 75, cy + 34)),
        ((cx + 75, cy + 34), (cx - 25, cy + 92)),
        ((cx - 25, cy + 92), (cx - 115, cy + 40)),
        ((cx - 115, cy + 40), (cx - 115, cy + 95)),
        ((cx - 25, cy + 92), (cx - 25, cy + 147)),
        ((cx + 75, cy + 34), (cx + 75, cy + 89)),
        ((cx - 115, cy + 95), (cx - 25, cy + 147)),
        ((cx - 25, cy + 147), (cx + 75, cy + 89)),
    ]

    # 四角量測對準括號（LiDAR 掃描框感）
    bracket_segments = [
        ((155, 225), (155, 155)), ((155, 155), (225, 155)),
        ((869, 225), (869, 155)), ((869, 155), (799, 155)),
        ((155, 799), (155, 869)), ((155, 869), (225, 869)),
        ((869, 799), (869, 869)), ((869, 869), (799, 869)),
    ]

    rows = bytearray()
    for y in range(HEIGHT):
        rows.append(0)  # PNG filter type 0 (None)
        ty = y / (HEIGHT - 1)
        is_grid_y = (y % 64 == 0)
        for x in range(WIDTH):
            tx = x / (WIDTH - 1)
            t = 0.55 * ty + 0.45 * tx

            # 深藍科技建築漸層背景
            cr = lerp(18, 36, t)
            cg = lerp(52, 118, t)
            cb = lerp(118, 224, t)

            # 淡藍圖格線
            if is_grid_y or (x % 64 == 0):
                cr = lerp(cr, 255, 0.08)
                cg = lerp(cg, 255, 0.08)
                cb = lerp(cb, 255, 0.08)

            # 中心柔和光暈
            dist_c = math.hypot(x - cx, y - cy)
            if dist_c < 440:
                glow = (1.0 - dist_c / 440.0) ** 2 * 0.14
                cr = lerp(cr, 150, glow)
                cg = lerp(cg, 215, glow)
                cb = lerp(cb, 255, glow)

            # 內部淺線
            for (x1, y1), (x2, y2) in inner_segments:
                d = point_to_segment_dist(x, y, x1, y1, x2, y2)
                if d < 11.0:
                    alpha = max(0.0, min(1.0, (11.0 - d) / 3.0)) * 0.42
                    cr = lerp(cr, 230, alpha)
                    cg = lerp(cg, 244, alpha)
                    cb = lerp(cb, 255, alpha)

            # 室內亮青色家具線框
            for (x1, y1), (x2, y2) in accent_segments:
                d = point_to_segment_dist(x, y, x1, y1, x2, y2)
                if d < 10.0:
                    alpha = max(0.0, min(1.0, (10.0 - d) / 2.5)) * 0.92
                    cr = lerp(cr, 120, alpha)
                    cg = lerp(cg, 240, alpha)
                    cb = lerp(cb, 220, alpha)

            # 主體白色建築外框
            for (x1, y1), (x2, y2) in outer_segments:
                d = point_to_segment_dist(x, y, x1, y1, x2, y2)
                if d < 17.0:
                    alpha = max(0.0, min(1.0, (17.0 - d) / 3.0))
                    cr = lerp(cr, 255, alpha)
                    cg = lerp(cg, 255, alpha)
                    cb = lerp(cb, 255, alpha)

            # 四角 LiDAR 對準括號
            for (x1, y1), (x2, y2) in bracket_segments:
                d = point_to_segment_dist(x, y, x1, y1, x2, y2)
                if d < 11.0:
                    alpha = max(0.0, min(1.0, (11.0 - d) / 2.5)) * 0.78
                    cr = lerp(cr, 200, alpha)
                    cg = lerp(cg, 235, alpha)
                    cb = lerp(cb, 255, alpha)

            rows.append(int(max(0, min(255, cr))))
            rows.append(int(max(0, min(255, cg))))
            rows.append(int(max(0, min(255, cb))))

    return bytes(rows)


def write_png_rgb(path: Path, width: int, height: int, raw_scanlines: bytes) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)  # bit_depth=8, color_type=2 (RGB, no alpha)
    idat = zlib.compress(raw_scanlines, level=6)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    out = root / "SpaceDraft" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
    print("Generating 1024x1024 RGB AppIcon.png (no alpha channel)...")
    raw = build_icon_rgb()
    write_png_rgb(out, WIDTH, HEIGHT, raw)
    print(f"Done: {out} ({out.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
