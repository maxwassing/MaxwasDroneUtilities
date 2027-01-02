#!/usr/bin/env python3
"""
Pure-Python (zero external dependencies) Arma 3 .paa (DXT1 0xFF01 & DXT5 0xFF05)
texture & tactical inventory icon synthesizer for Maxwa's Drone Utilities (MDU).

Generates 100% original, Bohemia-EULA-clean:
  - 3D hiddenSelectionsTextures (256x256 DXT1 .paa, ~43 KB each) for:
      * MDU_Launcher_CUAS (matte graphite CLU + yellow-banded C-UAS tube)
      * MDU_Jammer_Bag_Black / WDL / MTP / EAF (camo ripstop + yellow/amber EW band)
      * MDU_Sensor_Bag_Black / WDL / MTP / EAF (camo ripstop + cyan-blue DF Relay band)
  - 2D Inventory Icons (128x128 DXT5 .paa with 2x supersampled anti-aliasing, ~21 KB each) for:
      * All Rifle C-UAS Buckshot & 50/50 Mix mags (bold yellow tape + color tracer stripe!)
      * All 12GA C-UAS shells (Tungsten, Flak 55m, Flak 100m, Heavy Slug, FRAG-12 HEDP)
      * C-UAS Launcher & 3 Canisters (Micro yellow, EMP cyan, Swarm-Flak orange-red)
      * MDU EW Spectrum Gun & MDU Drone Command Terminal
"""

from __future__ import annotations

import math
import struct
from pathlib import Path

# =============================================================================
# 1. PURE-PYTHON ARMA 3 .PAA ENCODER (DXT1 0xFF01 & DXT5 0xFF05, UNCOMPRESSED)
# =============================================================================
def _rgb888_to_565(r: int, g: int, b: int) -> int:
    return ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3)


def _rgb565_to_888(c: int) -> tuple[int, int, int]:
    r = (c >> 11) & 31
    g = (c >> 5) & 63
    b = c & 31
    return ((r << 3) | (r >> 2), (g << 2) | (g >> 4), (b << 3) | (b >> 2))


def _encode_dxt_color_block(rgba: bytearray, w: int, bx: int, by: int) -> bytes:
    """Fast high-quality 4x4 DXT1/DXT5 RGB color block encoder (min/max luma endpoints)."""
    min_r = min_g = min_b = 255
    max_r = max_g = max_b = 0
    pix = []
    for y in range(4):
        row = ((by + y) * w + bx) * 4
        for x in range(4):
            i = row + x * 4
            r, g, b = rgba[i], rgba[i + 1], rgba[i + 2]
            pix.append((r, g, b))
            if r < min_r: min_r = r
            if g < min_g: min_g = g
            if b < min_b: min_b = b
            if r > max_r: max_r = r
            if g > max_g: max_g = g
            if b > max_b: max_b = b

    # Inset bounding box slightly for cleaner gradients
    dr = (max_r - min_r) >> 4
    dg = (max_g - min_g) >> 4
    db = (max_b - min_b) >> 4
    c0 = _rgb888_to_565(max(0, max_r - dr), max(0, max_g - dg), max(0, max_b - db))
    c1 = _rgb888_to_565(min(255, min_r + dr), min(255, min_g + dg), min(255, min_b + db))
    if c0 < c1:
        c0, c1 = c1, c0
    if c0 == c1:
        return struct.pack("<HHI", c0, c1, 0)

    r0, g0, b0 = _rgb565_to_888(c0)
    r1, g1, b1 = _rgb565_to_888(c1)
    pal = (
        (r0, g0, b0),
        (r1, g1, b1),
        ((2 * r0 + r1) // 3, (2 * g0 + g1) // 3, (2 * b0 + b1) // 3),
        ((r0 + 2 * r1) // 3, (g0 + 2 * g1) // 3, (b0 + 2 * b1) // 3),
    )

    bits = 0
    for idx, (r, g, b) in enumerate(pix):
        best_i = 0
        best_d = 1_000_000
        for pi, (pr, pg, pb) in enumerate(pal):
            d = (r - pr) * (r - pr) + (g - pg) * (g - pg) + (b - pb) * (b - pb)
            if d < best_d:
                best_d = d
                best_i = pi
        bits |= best_i << (idx * 2)
    return struct.pack("<HHI", c0, c1, bits)


def _encode_dxt5_alpha_block(rgba: bytearray, w: int, bx: int, by: int) -> bytes:
    """Fast 4x4 DXT5 interpolated alpha block encoder."""
    a_min = 255
    a_max = 0
    alphas = []
    for y in range(4):
        row = ((by + y) * w + bx) * 4
        for x in range(4):
            a = rgba[row + x * 4 + 3]
            alphas.append(a)
            if a < a_min: a_min = a
            if a > a_max: a_max = a
    if a_max == a_min:
        return struct.pack("<BB6s", a_max, a_min, b"\x00" * 6)
    a0, a1 = a_max, a_min
    pal = (
        a0,
        a1,
        (6 * a0 + 1 * a1) // 7,
        (5 * a0 + 2 * a1) // 7,
        (4 * a0 + 3 * a1) // 7,
        (3 * a0 + 4 * a1) // 7,
        (2 * a0 + 5 * a1) // 7,
        (1 * a0 + 6 * a1) // 7,
    )
    bits = 0
    for idx, a in enumerate(alphas):
        best_i = 0
        best_d = 999
        for pi, pa in enumerate(pal):
            d = abs(a - pa)
            if d < best_d:
                best_d = d
                best_i = pi
        bits |= best_i << (idx * 3)
    return bytes((a0, a1)) + bits.to_bytes(6, "little")


def _downsample_2x(rgba: bytearray, w: int, h: int) -> tuple[bytearray, int, int]:
    nw, nh = max(1, w >> 1), max(1, h >> 1)
    out = bytearray(nw * nh * 4)
    for y in range(nh):
        y0 = (y * 2) * w
        y1 = min(h - 1, y * 2 + 1) * w
        for x in range(nw):
            x0 = x * 2
            x1 = min(w - 1, x0 + 1)
            i00 = (y0 + x0) * 4
            i10 = (y0 + x1) * 4
            i01 = (y1 + x0) * 4
            i11 = (y1 + x1) * 4
            o = (y * nw + x) * 4
            # Alpha-weighted downsample for crisp UI icon mipmaps without dark fringes
            a00, a10, a01, a11 = rgba[i00 + 3], rgba[i10 + 3], rgba[i01 + 3], rgba[i11 + 3]
            a_sum = a00 + a10 + a01 + a11
            if a_sum > 0:
                out[o]     = (rgba[i00]     * a00 + rgba[i10]     * a10 + rgba[i01]     * a01 + rgba[i11]     * a11) // a_sum
                out[o + 1] = (rgba[i00 + 1] * a00 + rgba[i10 + 1] * a10 + rgba[i01 + 1] * a01 + rgba[i11 + 1] * a11) // a_sum
                out[o + 2] = (rgba[i00 + 2] * a00 + rgba[i10 + 2] * a10 + rgba[i01 + 2] * a01 + rgba[i11 + 2] * a11) // a_sum
                out[o + 3] = a_sum >> 2
            else:
                out[o] = out[o + 1] = out[o + 2] = out[o + 3] = 0
    return out, nw, nh


def _encode_mip(rgba: bytearray, w: int, h: int, dxt5: bool) -> bytes:
    out = bytearray()
    for by in range(0, h, 4):
        for bx in range(0, w, 4):
            if dxt5:
                out.extend(_encode_dxt5_alpha_block(rgba, w, bx, by))
            out.extend(_encode_dxt_color_block(rgba, w, bx, by))
    return bytes(out)


def write_paa(path: Path, rgba: bytearray, w: int, h: int, dxt5: bool = False) -> None:
    """Writes a 100% compliant Arma 3 .paa (0xFF01 DXT1 or 0xFF05 DXT5) with full mipmap chain."""
    path.parent.mkdir(parents=True, exist_ok=True)
    # Compute average & max BGRA
    n_px = w * h
    sr = sg = sb = sa = 0
    mr = mg = mb = ma = 0
    for i in range(0, n_px * 4, 4):
        r, g, b, a = rgba[i], rgba[i + 1], rgba[i + 2], rgba[i + 3]
        sr += r; sg += g; sb += b; sa += a
        if r > mr: mr = r
        if g > mg: mg = g
        if b > mb: mb = b
        if a > ma: ma = a
    avg_bgra = bytes((sb // n_px, sg // n_px, sr // n_px, sa // n_px))
    # CRITICAL Arma 3 .paa rule: CXAM is a per-channel GPU scale multiplier in RV Engine!
    # Every official Bohemia .paa sets CXAM = (255, 255, 255, 255) so DXT colors render 1:1 with zero tint shift.
    max_bgra = b"\xff\xff\xff\xff"

    # Build mipmap chain down to 4x4 (DXT minimum block size)
    mips: list[tuple[int, int, bytes]] = []
    cur_buf, cw, ch = rgba, w, h
    while cw >= 4 and ch >= 4 and len(mips) < 16:
        mips.append((cw, ch, _encode_mip(cur_buf, cw, ch, dxt5)))
        if cw == 4 or ch == 4:
            break
        cur_buf, cw, ch = _downsample_2x(cur_buf, cw, ch)

    magic = 0xFF05 if dxt5 else 0xFF01
    tags = bytearray()
    tags += b"GGATCGVA" + struct.pack("<I", 4) + avg_bgra
    tags += b"GGATCXAM" + struct.pack("<I", 4) + max_bgra
    if dxt5:
        tags += b"GGATGALF" + struct.pack("<I", 4) + struct.pack("<I", 1)
    sffo_pos = 2 + len(tags) + 12  # offset of 64-byte SFFO payload
    tags += b"GGATSFFO" + struct.pack("<I", 64) + (b"\x00" * 64)

    header = bytearray(struct.pack("<H", magic)) + tags + struct.pack("<H", 0)  # empty palette
    body = bytearray()
    offsets = [0] * 16
    base_off = len(header)
    for idx, (mw, mh, mdata) in enumerate(mips):
        offsets[idx] = base_off + len(body)
        dlen = len(mdata)
        body += struct.pack("<HH", mw, mh)
        body += bytes((dlen & 0xFF, (dlen >> 8) & 0xFF, (dlen >> 16) & 0xFF))
        body += mdata
    body += b"\x00\x00\x00\x00"

    header[sffo_pos:sffo_pos + 64] = struct.pack("<16I", *offsets)
    path.write_bytes(bytes(header + body))


# =============================================================================
# 2. LIGHTWEIGHT PURE-PYTHON 2D CANVAS (FAST PRIMITIVES FOR ICONS & CAMO)
# =============================================================================
class Canvas:
    def __init__(self, w: int, h: int, fill: tuple[int, int, int, int] = (0, 0, 0, 0)):
        self.w = w
        self.h = h
        self.buf = bytearray(fill) * (w * h)

    def blend_px(self, x: int, y: int, col: tuple[int, int, int, int]) -> None:
        if x < 0 or y < 0 or x >= self.w or y >= self.h:
            return
        sa = col[3]
        if sa == 0:
            return
        i = (y * self.w + x) * 4
        if sa == 255:
            self.buf[i], self.buf[i + 1], self.buf[i + 2], self.buf[i + 3] = col
            return
        da = self.buf[i + 3]
        inv = 255 - sa
        oa = sa + (da * inv) // 255
        if oa == 0:
            return
        self.buf[i]     = (col[0] * sa + self.buf[i]     * da * inv // 255) // oa
        self.buf[i + 1] = (col[1] * sa + self.buf[i + 1] * da * inv // 255) // oa
        self.buf[i + 2] = (col[2] * sa + self.buf[i + 2] * da * inv // 255) // oa
        self.buf[i + 3] = oa

    def rect(self, x0: int, y0: int, x1: int, y1: int, col: tuple[int, int, int, int]) -> None:
        x0 = max(0, x0); y0 = max(0, y0)
        x1 = min(self.w, x1); y1 = min(self.h, y1)
        for y in range(y0, y1):
            for x in range(x0, x1):
                self.blend_px(x, y, col)

    def poly(self, pts: list[tuple[float, float]], col: tuple[int, int, int, int]) -> None:
        if len(pts) < 3:
            return
        miny = max(0, int(min(p[1] for p in pts)))
        maxy = min(self.h - 1, int(max(p[1] for p in pts)))
        n = len(pts)
        for y in range(miny, maxy + 1):
            fy = y + 0.5
            xs = []
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= fy < y2) or (y2 <= fy < y1):
                    xs.append(x1 + (fy - y1) * (x2 - x1) / (y2 - y1))
            xs.sort()
            for j in range(0, len(xs) - 1, 2):
                a = max(0, int(math.ceil(xs[j] - 0.5)))
                b = min(self.w - 1, int(math.floor(xs[j + 1] - 0.5)))
                for x in range(a, b + 1):
                    self.blend_px(x, y, col)

    def circle(self, cx: float, cy: float, r: float, col: tuple[int, int, int, int]) -> None:
        r2 = r * r
        for y in range(max(0, int(cy - r - 1)), min(self.h, int(cy + r + 2))):
            dy = y + 0.5 - cy
            for x in range(max(0, int(cx - r - 1)), min(self.w, int(cx + r + 2))):
                dx = x + 0.5 - cx
                if dx * dx + dy * dy <= r2:
                    self.blend_px(x, y, col)

    def outline_mask(self, col: tuple[int, int, int, int], radius: int = 2) -> None:
        """Draws a crisp dark rim outline around existing opaque icon pixels."""
        src = bytes(self.buf)
        w, h = self.w, self.h
        for y in range(h):
            for x in range(w):
                if src[(y * w + x) * 4 + 3] > 20:
                    continue
                hit = False
                for dy in range(-radius, radius + 1):
                    ny = y + dy
                    if ny < 0 or ny >= h: continue
                    for dx in range(-radius, radius + 1):
                        nx = x + dx
                        if nx < 0 or nx >= w: continue
                        if src[(ny * w + nx) * 4 + 3] > 180:
                            hit = True
                            break
                    if hit:
                        break
                if hit:
                    self.blend_px(x, y, col)

    def save_paa(self, path: Path, dxt5: bool = False, supersample_2x: bool = False) -> None:
        buf, w, h = self.buf, self.w, self.h
        if supersample_2x:
            buf, w, h = _downsample_2x(buf, w, h)
        write_paa(path, buf, w, h, dxt5=dxt5)


def _hash2(x: int, y: int, seed: int) -> int:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return (n ^ (n >> 16)) & 0xFF


def _smooth_noise(x: float, y: float, seed: int) -> float:
    """Smooth bilinear value noise in [0.0, 1.0] for organic military camo (no blocky squares)."""
    ix = int(math.floor(x))
    iy = int(math.floor(y))
    fx = x - ix
    fy = y - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)
    v00 = _hash2(ix,     iy,     seed) / 255.0
    v10 = _hash2(ix + 1, iy,     seed) / 255.0
    v01 = _hash2(ix,     iy + 1, seed) / 255.0
    v11 = _hash2(ix + 1, iy + 1, seed) / 255.0
    return (v00 * (1.0 - ux) + v10 * ux) * (1.0 - uy) + (v01 * (1.0 - ux) + v11 * ux) * uy


# =============================================================================
# 3. 3D TEXTURES (256x256 DXT1 — LAUNCHER + JAMMER/SENSOR BACKPACKS)
# =============================================================================
def gen_cuas_launcher_textures(out_dir: Path) -> None:
    # (A) MDU_Launcher_CUAS Tube (camo_tube on Titan_short.p3d -> tubem_co.paa UV layout):
    # UV layout verified directly from tubem_co.paa:
    #   x = 0..148  (0..58%)  : main cylindrical/octagonal launch tube (y runs along tube length!)
    #   x = 148..256 (58..100%): rubberized dark bumper caps & end rings
    # Result: matte dark graphite C-UAS tube with TWO crisp yellow identification bands wrapping all 4 sides!
    w = h = 256
    c = Canvas(w, h, (26, 28, 30, 255))

    for y in range(h):
        for x in range(w):
            g = (_hash2(x, y, 29) % 10) - 5
            if x >= 148:
                # Matte dark rubberized endcap bumpers
                c.blend_px(x, y, (max(14, 24 + g), max(15, 25 + g), max(17, 27 + g), 255))
            else:
                # Main matte tactical dark charcoal-graphite tube body with subtle longitudinal weave
                rib = 4 if (x % 8 in (0, 1)) else 0
                base_r = 46 + rib + g
                base_g = 50 + rib + g
                base_b = 52 + rib + g
                # Two crisp horizontal high-vis YELLOW C-UAS bands wrapping completely around the tube!
                if (36 <= y <= 56) or (196 <= y <= 216):
                    if y in (36, 37, 55, 56, 196, 197, 215, 216):
                        c.blend_px(x, y, (20, 20, 22, 255))  # crisp stencil black border
                    elif (196 <= y <= 216) and (((x + y) % 18) < 6):
                        c.blend_px(x, y, (28, 28, 30, 255))  # rear hazard caution chevron ring!
                    else:
                        c.blend_px(x, y, (min(255, 218 + g), min(255, 174 + g), max(0, 24 + g), 255))
                # Thin tactical crimson optical-warning pin-stripe ahead of forward yellow band
                elif 30 <= y <= 33:
                    c.blend_px(x, y, (186, 40, 34, 255))
                else:
                    c.blend_px(x, y, (max(0, min(255, base_r)), max(0, min(255, base_g)), max(0, min(255, base_b)), 255))

    c.save_paa(out_dir / "mdu_cuas_tube_co.paa", dxt5=False)

    # (B) MDU_Launcher_CUAS CLU Optical Unit (camo_launcher):
    # Clean matte charcoal-slate composite CLU housing (inherits Bohemia's NOHQ normal map & SMDI highlights!)
    l = Canvas(w, h, (40, 43, 46, 255))
    for y in range(h):
        for x in range(w):
            g = (_hash2(x, y, 47) % 8) - 4
            r, gr, b = 42 + g, 45 + g, 48 + g
            # Subtle tactical yellow stencil line on CLU housing (keep away from handgrip!)
            if 110 <= y <= 116 and 28 <= x <= 96:
                r, gr, b = 212 + g, 170 + g, 28 + g
            l.blend_px(x, y, (max(0, min(255, r)), max(0, min(255, gr)), max(0, min(255, b)), 255))
    l.save_paa(out_dir / "mdu_cuas_launcher_co.paa", dxt5=False)


def gen_backpack_texture(path: Path, palette: list[tuple[int, int, int]], stripe_col: tuple[int, int, int], seed: int) -> None:
    """Generates a 256x256 organic ripstop-cordura camo backpack texture with dual matte EW/DF side bands."""
    w = h = 256
    c = Canvas(w, h, (*palette[0], 255))

    # Smooth 2-octave organic camo blobs + subtle ripstop cordura micro-grid (zero blocky pixels!)
    n_pal = len(palette)
    for y in range(h):
        rip_y = 3 if (y % 5 == 0) else 0
        for x in range(w):
            rip_x = 3 if (x % 5 == 0) else 0
            n1 = _smooth_noise(x / 34.0, y / 28.0, seed)
            n2 = _smooth_noise((x + 17) / 14.0, (y + 9) / 14.0, seed + 23)
            nv = 0.68 * n1 + 0.32 * n2
            idx = min(n_pal - 1, max(0, int(nv * n_pal)))
            pr, pg, pb = palette[idx]
            grain = (_hash2(x, y, seed + 3) % 8) - 4 + rip_x + rip_y
            c.blend_px(x, y, (max(0, min(255, pr + grain)), max(0, min(255, pg + grain)), max(0, min(255, pb + grain)), 255))

    # Clean matte tactical identification bands ONLY on the main rear/side radio pouch (verified live in Arma 3!
    # Shoulder straps stay clean military camo fabric — no neon straps!)
    sr, sg, sb = stripe_col
    for (x0, y0, x1, y1) in [(144, 72, 182, 85), (144, 95, 182, 103)]:
        c.rect(x0 - 2, y0 - 2, x1 + 2, y1 + 2, (18, 20, 22, 230))
        for y in range(y0, y1):
            for x in range(x0, x1):
                g = (_hash2(x, y, seed + 99) % 10) - 5
                c.blend_px(x, y, (max(0, min(255, sr + g)), max(0, min(255, sg + g)), max(0, min(255, sb + g)), 255))

    c.save_paa(path, dxt5=False)


# =============================================================================
# 4. 2D TACTICAL INVENTORY ICONS (256->128 SUPERSAMPLED DXT5 .PAA)
# =============================================================================
def gen_rifle_mag_icon(
    path: Path,
    style: str,
    tape_col: tuple[int, int, int],
    stripe_col: tuple[int, int, int],
    is_mix: bool = False,
) -> None:
    """Draws a crisp tactical rifle magazine icon wrapped with bold colored anti-drone tape."""
    c = Canvas(256, 256)
    body = (56, 60, 64, 255)
    body_hi = (82, 88, 94, 255)
    body_dk = (36, 39, 43, 255)
    if style == "AK545":
        body = (72, 54, 52, 255)     # authentic dark plum/bakelite AK-74 hue
        body_hi = (98, 74, 70, 255)
    elif style == "MX65":
        body = (52, 55, 58, 255)     # matte black polymer MX
        body_hi = (78, 82, 86, 255)

    # Silhouette points by magazine family (centered in 256x256 icon)
    if style in ("AK762", "AK545"):
        # Iconic curved AK banana mag
        pts = [(94, 34), (154, 34), (160, 108), (186, 198), (132, 224), (104, 134), (92, 90)]
        tape_pts = [(100, 114), (164, 106), (173, 146), (112, 156)]
        str_pts  = [(106, 132), (168, 124), (171, 136), (109, 144)]
        hi_pts   = [(102, 42), (116, 42), (118, 118), (144, 210), (134, 214), (108, 124)]
    elif style == "STANAG":
        # Classic slightly curved NATO 5.56 STANAG mag
        pts = [(92, 34), (158, 34), (164, 144), (174, 216), (108, 224), (96, 148)]
        tape_pts = [(95, 112), (163, 110), (167, 154), (99, 156)]
        str_pts  = [(97, 130), (165, 128), (166, 140), (98, 142)]
        hi_pts   = [(102, 42), (116, 42), (120, 212), (110, 214)]
    else:  # MX65
        pts = [(88, 36), (162, 36), (168, 146), (174, 218), (104, 222), (92, 148)]
        tape_pts = [(92, 114), (166, 114), (169, 156), (95, 156)]
        str_pts  = [(94, 131), (167, 131), (168, 143), (95, 143)]
        hi_pts   = [(98, 44), (114, 44), (118, 212), (106, 212)]

    c.poly(pts, body)
    c.poly(hi_pts, body_hi)
    # Brass cartridge visible at top feed lips
    c.rect(100, 24, 148, 36, (186, 154, 72, 255))
    c.rect(104, 22, 136, 29, (218, 186, 98, 255))
    # Rib texture lines across upper body
    for ry in (56, 76, 96):
        c.rect(98, ry, 156, ry + 4, body_dk)

    # Bold tactical anti-drone tape wrap!
    if is_mix:
        # 50/50 Mix: split tape (left half steel/dark + right half bold yellow + red tracer stripe!)
        c.poly(tape_pts, (46, 50, 54, 255))
        # Diagonal yellow half-band
        mid_tape = [
            ((tape_pts[0][0] + tape_pts[1][0]) * 0.45, tape_pts[0][1]),
            tape_pts[1],
            tape_pts[2],
            ((tape_pts[3][0] + tape_pts[2][0]) * 0.45, tape_pts[3][1]),
        ]
        c.poly(mid_tape, (*tape_col, 255))
    else:
        c.poly(tape_pts, (*tape_col, 255))

    # Crisp tracer color stripe inside tape
    c.poly(str_pts, (*stripe_col, 255))

    # Bold tracer dot badge in top-right corner for instant recognition at tiny inventory scale!
    c.circle(204, 52, 24, (22, 24, 26, 235))
    c.circle(204, 52, 18, (*tape_col, 255))
    c.circle(204, 52, 9, (*stripe_col, 255))

    c.outline_mask((14, 16, 18, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_12ga_icon(path: Path, hull_col: tuple[int, int, int], band_col: tuple[int, int, int], bands: int = 1, is_drum: bool = False) -> None:
    """Draws crisp 12-gauge C-UAS shells (or drum + shell) with unmistakable color bands."""
    c = Canvas(256, 256)
    brass = (196, 162, 68, 255)
    brass_hi = (228, 198, 102, 255)

    def draw_shell(cx: int, top_y: int, sw: int, sh: int) -> None:
        x0, x1 = cx - sw // 2, cx + sw // 2
        y_brass = top_y + int(sh * 0.76)
        c.rect(x0, top_y, x1, y_brass, (*hull_col, 255))
        c.rect(x0 + 4, top_y + 4, x0 + sw // 3, y_brass - 2, (min(255, hull_col[0] + 38), min(255, hull_col[1] + 38), min(255, hull_col[2] + 38), 255))
        c.rect(x0 - 2, y_brass, x1 + 2, top_y + sh, brass)
        c.rect(x0 + 2, y_brass + 2, x0 + sw // 3, top_y + sh - 2, brass_hi)
        # Rim base
        c.rect(x0 - 5, top_y + sh - 8, x1 + 5, top_y + sh, (152, 122, 46, 255))
        # High-vis identification band(s)
        for bi in range(bands):
            by0 = top_y + 18 + bi * 22
            c.rect(x0, by0, x1, by0 + 13, (*band_col, 255))

    if is_drum:
        # AA-40 20-round drum silhouette + front identifying shell
        c.circle(118, 140, 78, (46, 50, 54, 255))
        c.circle(118, 140, 62, (62, 66, 72, 255))
        c.circle(118, 140, 26, (34, 38, 42, 255))
        c.rect(92, 42, 144, 78, (46, 50, 54, 255))
        # Colored C-UAS band across drum face
        c.rect(54, 126, 182, 152, (*band_col, 255))
        draw_shell(196, 84, 38, 134)
    else:
        # Trio of 12GA shells (classic MZF512 pack silhouette!)
        draw_shell(74,  58, 44, 150)
        draw_shell(128, 44, 46, 156)
        draw_shell(182, 58, 44, 150)

    c.outline_mask((14, 16, 18, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_cuas_canister_icon(path: Path, band_col: tuple[int, int, int], ring_count: int = 1) -> None:
    """Draws a sleek C-UAS micro-interceptor canister icon with distinct color rings."""
    c = Canvas(256, 256)
    # Diagonal rocket canister body
    body_pts = [(48, 178), (178, 48), (212, 82), (82, 212)]
    hi_pts   = [(58, 172), (172, 58), (184, 70), (70, 184)]
    c.poly(body_pts, (58, 64, 68, 255))
    c.poly(hi_pts, (86, 94, 100, 255))
    # Rubberized endcaps
    c.poly([(36, 190), (58, 168), (92, 202), (70, 224)], (28, 30, 32, 255))
    c.poly([(168, 58), (190, 36), (224, 70), (202, 92)], (28, 30, 32, 255))
    # Colored identification rings across canister
    for k in range(ring_count):
        t = 0.28 + k * 0.18
        ax = int(48 + (178 - 48) * t)
        ay = int(178 + (48 - 178) * t)
        pts = [(ax, ay), (ax + 16, ay - 16), (ax + 50, ay + 18), (ax + 34, ay + 34)]
        c.poly(pts, (*band_col, 255))
    c.outline_mask((14, 16, 18, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_cuas_launcher_icon(path: Path) -> None:
    """Draws the compact MDU C-UAS Launcher icon (graphite tube + yellow C-UAS bands + CLU)."""
    c = Canvas(256, 256)
    # Main horizontal tube
    c.rect(24, 100, 232, 150, (54, 60, 62, 255))
    c.rect(28, 104, 228, 118, (80, 88, 92, 255))
    # Front/rear rubber bumpers
    c.rect(16, 92, 42, 158, (28, 30, 34, 255))
    c.rect(214, 92, 240, 158, (28, 30, 34, 255))
    # Two bold yellow C-UAS identification rings + red optic stripe
    c.rect(62, 100, 80, 150, (238, 196, 28, 255))
    c.rect(176, 100, 194, 150, (238, 196, 28, 255))
    c.rect(54, 100, 59, 150, (206, 44, 36, 255))
    # Optical CLU sight unit underneath
    c.rect(86, 148, 162, 192, (42, 46, 50, 255))
    c.circle(108, 170, 12, (36, 184, 212, 255))
    c.rect(128, 158, 152, 166, (238, 196, 28, 255))
    c.outline_mask((14, 16, 18, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_ew_gun_icon(path: Path) -> None:
    """Draws a crisp MDU EW Spectrum Gun icon with glowing cyan LCD & yellow MDU badge."""
    c = Canvas(256, 256)
    # Receiver & barrel
    c.rect(46, 78, 186, 128, (46, 50, 56, 255))
    c.rect(50, 82, 182, 96, (76, 82, 90, 255))
    # Pistol grip
    c.poly([(136, 126), (178, 126), (194, 216), (150, 216)], (38, 42, 46, 255))
    # Glowing 3D LCD display screen on rear
    c.rect(144, 86, 180, 120, (22, 34, 40, 255))
    c.rect(148, 106, 174, 114, (44, 238, 172, 255))
    c.rect(150, 92, 158, 102, (200, 232, 240, 255))
    c.rect(162, 88, 170, 102, (200, 232, 240, 255))
    # Yellow MDU tactical stripe on body
    c.rect(74, 98, 124, 112, (238, 196, 28, 255))
    # RF waves at muzzle
    for r in (16, 30):
        c.circle(34, 102, r, (56, 214, 244, 70))
    c.outline_mask((14, 16, 18, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_terminal_icon(path: Path) -> None:
    """Draws the MDU Drone Command Terminal rugged tablet icon with cyan radar & yellow MDU stripe."""
    c = Canvas(256, 256)
    # Rugged dark tablet body
    c.rect(34, 52, 222, 204, (40, 44, 48, 255))
    c.rect(42, 60, 214, 196, (54, 60, 66, 255))
    # Yellow ruggedized top bezel bar (instant visual distinction from vanilla UAV Terminal!)
    c.rect(42, 52, 214, 64, (238, 196, 28, 255))
    # Screen with radar ring & 3 swarm blips
    c.rect(54, 72, 202, 180, (14, 30, 32, 255))
    c.circle(128, 126, 44, (26, 92, 86, 255))
    c.circle(128, 126, 38, (14, 30, 32, 255))
    c.circle(128, 126, 22, (26, 92, 86, 255))
    c.circle(128, 126, 17, (14, 30, 32, 255))
    # 3 bright cyan swarm drone blips
    c.circle(106, 108, 7, (64, 236, 255, 255))
    c.circle(148, 114, 7, (64, 236, 255, 255))
    c.circle(132, 146, 7, (84, 248, 142, 255))
    # Mini antenna stub top-right
    c.rect(194, 24, 204, 54, (36, 38, 42, 255))
    c.outline_mask((14, 16, 18, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_dazzler_icon(path: Path) -> None:
    """Draws the MDU Optical Laser Dazzler barrel module icon (charcoal tube + emerald/IR lens)."""
    c = Canvas(256, 256)
    # Cylindrical laser projector housing
    c.rect(52, 92, 206, 162, (46, 52, 56, 255))
    c.rect(56, 98, 202, 114, (78, 86, 92, 255))
    # Rear connector collar (matches EW Gun muzzle mount)
    c.rect(198, 102, 224, 152, (32, 36, 40, 255))
    # Bright yellow MDU stripe + laser hazard bar
    c.rect(136, 92, 156, 162, (238, 196, 28, 255))
    # Front emerald optical lens bezel & glowing beam cone
    c.rect(38, 88, 60, 166, (26, 30, 34, 255))
    c.rect(32, 100, 44, 154, (44, 240, 116, 255))
    c.poly([(32, 116), (6, 94), (6, 160), (32, 138)], (56, 255, 132, 130))
    c.outline_mask((14, 16, 18, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_mod_logo(path: Path) -> None:
    """Draws the official 256x256 MDU radar/EW badge for mod.cpp (logo_mdu_ca.paa)."""
    c = Canvas(512, 512)
    # Dark tactical hexagon/rounded radar housing
    c.circle(256, 256, 232, (20, 26, 24, 255))
    c.circle(256, 256, 218, (238, 196, 28, 255))   # Bold yellow C-UAS outer ring
    c.circle(256, 256, 202, (16, 32, 28, 255))
    # Radar range rings
    for r in (162, 112, 62):
        c.circle(256, 256, r, (38, 142, 108, 255))
        c.circle(256, 256, r - 5, (16, 32, 28, 255))
    # Crosshair axes
    c.rect(62, 253, 450, 259, (36, 128, 96, 220))
    c.rect(253, 62, 259, 450, (36, 128, 96, 220))
    # Glowing emerald radar sweep wedge (NE quadrant)
    c.poly([(256, 256), (256, 68), (392, 122), (434, 218)], (44, 228, 152, 85))
    # Stylized quadcopter drone silhouette in center-top + laser/EW lock diamond
    c.rect(218, 196, 294, 212, (226, 236, 232, 255))
    c.rect(248, 166, 264, 242, (226, 236, 232, 255))
    for rx, ry in [(208, 174), (304, 174), (208, 234), (304, 234)]:
        c.circle(rx, ry, 24, (238, 196, 28, 255))
        c.circle(rx, ry, 14, (16, 32, 28, 255))
    # Crisp cyan RF arcs + crimson lock reticle dot
    c.circle(256, 204, 10, (242, 56, 46, 255))
    # Bottom tactical cyan bar
    c.rect(144, 344, 368, 364, (48, 214, 242, 255))
    c.rect(176, 376, 336, 390, (238, 196, 28, 255))
    c.outline_mask((10, 12, 14, 235), radius=4)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_net_tube_icon(path: Path) -> None:
    """Draws a crisp MDU Disposable Anti-Drone Net Launcher Tube (Ptashka/Setkomet style) icon."""
    c = Canvas(256, 256)
    # Cylindrical hand-held launcher tube angled diagonally from bottom-left to top-right
    body = [(52, 182), (176, 58), (206, 88), (82, 212)]
    hi   = [(60, 176), (172, 64), (182, 74), (70, 186)]
    c.poly(body, (64, 72, 58, 255))
    c.poly(hi, (94, 104, 86, 255))
    # Bottom black knurled twist-igniter cap & top rubber net muzzle cap
    c.poly([(36, 198), (62, 172), (92, 202), (66, 228)], (28, 30, 32, 255))
    c.poly([(168, 66), (192, 42), (222, 72), (198, 96)], (34, 36, 40, 255))
    # Bold yellow C-UAS identification rings on tube
    for t in (0.30, 0.56):
        ax = int(52 + (176 - 52) * t)
        ay = int(182 + (58 - 182) * t)
        c.poly([(ax, ay), (ax + 15, ay - 15), (ax + 45, ay + 15), (ax + 30, ay + 30)], (238, 196, 28, 255))

    # Crisp Kevlar net emblem badge in top-left corner (diamond mesh + 4 golden corner weights!)
    cx, cy, r = 74, 74, 42
    c.circle(cx, cy, r + 6, (20, 24, 28, 232))
    for off in (-24, -8, 8, 24):
        span = int(math.sqrt(max(0, (r - 6) ** 2 - off ** 2)))
        c.rect(cx - span, cy + off - 2, cx + span, cy + off + 2, (226, 232, 224, 240))
        c.rect(cx + off - 2, cy - span, cx + off + 2, cy + span, (226, 232, 224, 240))
    for dx, dy in ((-28, -28), (28, -28), (-28, 28), (28, 28)):
        c.circle(cx + dx, cy + dy, 7, (248, 192, 34, 255))

    c.outline_mask((14, 16, 18, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_40mm_icon(path: Path, accent_rgb: tuple[int, int, int], style: str) -> None:
    """256x256 tactical 40mm UGL icon for Drone40 (RECON/HE/JAM) and Raytheon Pike SAL mini-missile."""
    c = Canvas(512, 512, (0, 0, 0, 0))
    ac = (*accent_rgb, 255)
    dark = (34, 38, 42, 255)
    brass = (162, 138, 72, 255)
    brass_hi = (206, 178, 98, 255)
    body_c = (62, 68, 60, 255)
    body_hi = (88, 96, 84, 255)

    if style == "PIKE":
        # Sleek elongated 40mm mini-missile angled diagonally with gold seeker nose & folding tail fins
        c.poly([(82, 412), (108, 438), (382, 164), (356, 138)], body_c)
        c.poly([(94, 400), (104, 410), (368, 146), (358, 136)], body_hi)
        # Brass launch base & 4 folding stabilizer tail fins
        c.poly([(64, 430), (88, 454), (118, 424), (94, 400)], brass)
        c.poly([(98, 396), (138, 336), (154, 352), (116, 414)], dark)
        c.poly([(116, 414), (176, 374), (192, 390), (130, 430)], dark)
        # Emerald SAL guidance band + optical seeker cone tip
        c.poly([(292, 202), (318, 228), (346, 200), (320, 174)], ac)
        c.poly([(356, 138), (382, 164), (428, 92)], (218, 184, 62, 255))
        c.circle(410, 110, 12, (240, 255, 245, 255))
        # Laser-target corner emblem top-left
        cx, cy = 112, 112
        c.circle(cx, cy, 56, (18, 24, 22, 230))
        c.circle(cx, cy, 34, ac)
        c.circle(cx, cy, 24, (18, 24, 22, 230))
        c.rect(cx - 46, cy - 3, cx + 46, cy + 3, ac)
        c.rect(cx - 3, cy - 46, cx + 3, cy + 46, ac)
    else:
        # 40x46mm high-tech folding Drone40 cylinder angled diagonally
        # Brass base rim & cartridge cup
        c.poly([(86, 384), (128, 426), (186, 368), (144, 326)], brass)
        c.poly([(98, 372), (116, 390), (172, 334), (154, 316)], brass_hi)
        c.poly([(78, 392), (120, 434), (132, 422), (90, 380)], (118, 98, 48, 255))
        # Dark composite folding-arm payload body
        c.poly([(144, 326), (186, 368), (374, 180), (332, 138)], dark)
        c.poly([(154, 316), (170, 332), (358, 144), (342, 128)], body_hi)
        # Colored role identification band + nose dome
        c.poly([(274, 196), (316, 238), (352, 202), (310, 160)], ac)
        c.circle(362, 150, 32, ac)
        c.circle(366, 146, 16, (238, 246, 252, 230))
        # Crisp top-left role badge (mini quadcopter / blast / RF wave)
        cx, cy = 118, 118
        c.circle(cx, cy, 62, (18, 22, 26, 232))
        if style == "RECON":
            # Folding X-quadcopter icon
            for dx, dy in ((-28, -28), (28, -28), (-28, 28), (28, 28)):
                px, py = (-4 if dy > 0 else 4), (4 if dx > 0 else -4)
                c.poly([(cx - px, cy - py), (cx + px, cy + py), (cx + dx + px, cy + dy + py), (cx + dx - px, cy + dy - py)], (220, 235, 245, 255))
                c.circle(cx + dx, cy + dy, 13, ac)
                c.circle(cx + dx, cy + dy, 6, (18, 22, 26, 255))
            c.circle(cx, cy, 12, (240, 250, 255, 255))
        elif style == "HE":
            # Loitering strike chevron + warhead burst
            for dx, dy in ((-30, -30), (30, -30), (-30, 30), (30, 30)):
                px, py = (-5 if dy > 0 else 5), (5 if dx > 0 else -5)
                c.poly([(cx - px, cy - py), (cx + px, cy + py), (cx + dx + px, cy + dy + py), (cx + dx - px, cy + dy - py)], ac)
            c.circle(cx, cy, 24, ac)
            c.circle(cx, cy, 11, (255, 238, 185, 255))
        else:
            # Airborne EW jammer RF arcs
            c.circle(cx, cy, 40, ac)
            c.circle(cx, cy, 33, (18, 22, 26, 255))
            c.circle(cx, cy, 24, ac)
            c.circle(cx, cy, 17, (18, 22, 26, 255))
            c.circle(cx, cy, 9, (255, 248, 210, 255))

    c.outline_mask((12, 14, 16, 230), radius=3)
    c.save_paa(path, dxt5=True, supersample_2x=True)


def gen_cuas_optics_reticle(path: Path) -> None:
    """Crisp 512x512 RGBA DXT5 optical C-UAS CLU reticle (6.5-deg seeker ring + stadia + corner brackets)."""
    c = Canvas(512, 512, (0, 0, 0, 0))
    cx, cy = 256.0, 256.0

    # Helper: draw dark shadow + crisp bright white line (tinted dynamically via ctrlSetTextColor in SQF!)
    SHAD = (0, 0, 0, 175)
    WHT  = (248, 252, 255, 235)
    SOFT = (232, 245, 252, 175)

    def draw_ring(r_mid: float, half_t: float, gap_deg: float, col: tuple[int, int, int, int], step_deg: float = 0.25) -> None:
        a = 0.0
        while a < 360.0:
            # Leave clean small openings at cardinal axes (0, 90, 180, 270)
            mod90 = a % 90.0
            if mod90 >= gap_deg and mod90 <= (90.0 - gap_deg):
                rad = math.radians(a)
                ca, sa = math.cos(rad), math.sin(rad)
                for dr in (-half_t, 0.0, half_t):
                    px = int(round(cx + (r_mid + dr) * ca))
                    py = int(round(cy + (r_mid + dr) * sa))
                    c.blend_px(px, py, col)
            a += step_deg

    # 1) Main 6.5-deg optical seeker acquisition circle (r = 126 px on 512x512 square)
    draw_ring(126.0, 2.2, 6.0, SHAD, 0.20)
    draw_ring(126.0, 1.0, 6.5, WHT,  0.20)

    # Subtle outer 12-deg secondary lead/cue ticks at 45-deg diagonals
    for ang_deg in (45, 135, 225, 315):
        rad = math.radians(ang_deg)
        ca, sa = math.cos(rad), math.sin(rad)
        for t in range(132, 148):
            px, py = int(round(cx + t * ca)), int(round(cy + t * sa))
            c.rect(px - 1, py - 1, px + 2, py + 2, SHAD)
        for t in range(133, 147):
            px, py = int(round(cx + t * ca)), int(round(cy + t * sa))
            c.blend_px(px, py, SOFT)

    # 2) Crisp outer cardinal stadia hairlines (leaving inner seeker circle 100% open for tiny FPV silhouettes!)
    # Horizontal left & right stadia
    for x0, x1 in ((36, 114), (398, 476)):
        c.rect(x0 - 1, 254, x1 + 1, 259, SHAD)
        c.rect(x0,     255, x1,     257, WHT)
    # Vertical top & bottom stadia
    for y0, y1 in ((46, 114), (398, 466)):
        c.rect(254, y0 - 1, 259, y1 + 1, SHAD)
        c.rect(255, y0,     257, y1,     WHT)

    # Stadiametric range/lead mil-ticks along horizontal arms (every 22px)
    for tx in (64, 88, 424, 448):
        c.rect(tx - 1, 249, tx + 2, 264, SHAD)
        c.rect(tx,     250, tx + 1, 262, SOFT)
    # Fine vertical drop ticks below seeker ring (dumbfire lead cue)
    for ty in (422, 444):
        c.rect(249, ty - 1, 264, ty + 2, SHAD)
        c.rect(250, ty,     262, ty + 1, SOFT)

    # 3) Inner precision aiming pips around center (clear 12px hole at exact center so small drones aren't hidden!)
    for x0, x1 in ((238, 249), (263, 274)):
        c.rect(x0 - 1, 254, x1 + 1, 259, SHAD)
        c.rect(x0,     255, x1,     257, WHT)
    for y0, y1 in ((238, 249), (263, 274)):
        c.rect(254, y0 - 1, 259, y1 + 1, SHAD)
        c.rect(255, y0,     257, y1,     WHT)
    # Tiny crisp 2px center dot
    c.rect(254, 254, 258, 258, SHAD)
    c.rect(255, 255, 257, 257, WHT)

    # 4) Tactical CLU corner framing brackets (outer sensor gate)
    b_in, b_out, b_len = 22, 25, 42
    corners = [
        ((b_in, b_in, b_in + b_len, b_out), (b_in, b_in, b_out, b_in + b_len)),
        ((512 - b_in - b_len, b_in, 512 - b_in, b_out), (512 - b_out, b_in, 512 - b_in, b_in + b_len)),
        ((b_in, 512 - b_out, b_in + b_len, 512 - b_in), (b_in, 512 - b_in - b_len, b_out, 512 - b_in)),
        ((512 - b_in - b_len, 512 - b_out, 512 - b_in, 512 - b_in), (512 - b_out, 512 - b_in - b_len, 512 - b_in, 512 - b_in)),
    ]
    for r1, r2 in corners:
        c.rect(r1[0] - 1, r1[1] - 1, r1[2] + 1, r1[3] + 1, SHAD)
        c.rect(r2[0] - 1, r2[1] - 1, r2[2] + 1, r2[3] + 1, SHAD)
        c.rect(r1[0], r1[1], r1[2], r1[3], SOFT)
        c.rect(r2[0], r2[1], r2[2], r2[3], SOFT)

    c.save_paa(path, dxt5=True, supersample_2x=False)


def gen_ar_rf_pulse_ring(path: Path) -> None:
    """Silky-smooth 256x256 RGBA DXT5 soft feathered radial RF pulse ring (tinted dynamically by drawIcon3D)."""
    size = 256
    c = Canvas(size, size, (0, 0, 0, 0))
    half = (size - 1) * 0.5
    for y in range(size):
        dy = (y - half) / half
        for x in range(size):
            dx = (x - half) / half
            r = math.hypot(dx, dy)
            if r >= 0.99:
                continue
            # Smooth Gaussian blurred optical ring centered at r = 0.78 + whisper-soft translucent interior lobe
            ring = math.exp(-(((r - 0.78) / 0.088) ** 2))
            inner = 0.10 * ((r / 0.78) ** 2) if r < 0.78 else 0.0
            a = min(1.0, max(ring, inner))
            if a > 0.004:
                c.blend_px(x, y, (255, 255, 255, int(round(a * 255.0))))
    c.save_paa(path, dxt5=True, supersample_2x=False)


def gen_dazzler_glow_puff(path: Path) -> None:
    """Silky-smooth 128x128 RGBA DXT5 radial Gaussian optical light-scatter puff for diverging optical lens cone."""
    size = 128
    c = Canvas(size, size, (0, 0, 0, 0))
    half = (size - 1) * 0.5
    for y in range(size):
        dy = (y - half) / half
        for x in range(size):
            dx = (x - half) / half
            r = math.hypot(dx, dy)
            if r >= 0.99:
                continue
            # Smooth Gaussian falloff reaching clean 0 well inside texture edge (zero square border!)
            edge_fade = max(0.0, 1.0 - max(0.0, (r - 0.75) / 0.24))
            a = math.exp(-4.2 * (r * r)) * edge_fade
            if a > 0.004:
                c.blend_px(x, y, (255, 255, 255, int(round(a * 255.0))))
    c.save_paa(path, dxt5=True, supersample_2x=False)


def generate_all(src_dir: Path) -> int:
    jam_data = src_dir / "mdu_jammer" / "data"
    det_data = src_dir / "mdu_detector" / "data"
    jam_data.mkdir(parents=True, exist_ok=True)
    det_data.mkdir(parents=True, exist_ok=True)

    count = 0

    # 1) 3D Launcher textures (2 files)
    gen_cuas_launcher_textures(jam_data)
    count += 2

    # 2) 3D Backpack textures — Jammer = Tactical Matte Yellow/Amber EW band, Sensor = Matte Cyan DF Relay band (8 files)
    camo_palettes = {
        "blk": [(32, 33, 35), (38, 40, 42), (26, 27, 29)],
        "wdl": [(58, 64, 44), (72, 74, 52), (48, 46, 36), (36, 42, 32)],
        "mtp": [(118, 112, 94), (96, 94, 76), (132, 126, 106), (72, 70, 56)],
        "eaf": [(62, 72, 54), (48, 56, 46), (82, 88, 66), (38, 44, 38)],
    }
    for idx, (tag, pal) in enumerate(camo_palettes.items()):
        gen_backpack_texture(jam_data / f"mdu_bag_jammer_{tag}_co.paa", pal, (208, 166, 34), 100 + idx * 13)
        gen_backpack_texture(det_data / f"mdu_bag_sensor_{tag}_co.paa", pal, (46, 168, 198), 200 + idx * 13)
        count += 2

    # 3) 2D Anti-Drone Rifle Mag icons (11 files — bold yellow tape + tracer color stripe!)
    YEL = (238, 196, 28)
    RED = (226, 46, 38)
    GRN = (54, 224, 88)
    WHT = (242, 246, 250)
    GLD = (255, 224, 68)
    mag_specs = [
        ("mdu_mag_ak762_shot_ca.paa",  "AK762",  YEL, RED, False),
        ("mdu_mag_ak762_yel_ca.paa",   "AK762",  YEL, GLD, False),
        ("mdu_mag_ak762_grn_ca.paa",   "AK762",  YEL, GRN, False),
        ("mdu_mag_ak762_wht_ca.paa",   "AK762",  YEL, WHT, False),
        ("mdu_mag_ak762_mix_ca.paa",   "AK762",  YEL, RED, True),
        ("mdu_mag_ak545_shot_ca.paa",  "AK545",  YEL, RED, False),
        ("mdu_mag_ak545_mix_ca.paa",   "AK545",  YEL, RED, True),
        ("mdu_mag_stanag_shot_ca.paa", "STANAG", YEL, RED, False),
        ("mdu_mag_stanag_mix_ca.paa",  "STANAG", YEL, RED, True),
        ("mdu_mag_mx65_shot_ca.paa",   "MX65",   YEL, RED, False),
        ("mdu_mag_mx65_mix_ca.paa",    "MX65",   YEL, RED, True),
    ]
    for fname, style, tcol, scol, mix in mag_specs:
        gen_rifle_mag_icon(jam_data / fname, style, tcol, scol, mix)
        count += 1

    # 4) 2D 12GA Shell & Drum icons (10 files — red buckshot/flak, green slug, amber FRAG-12 HEDP!)
    S_RED = (182, 38, 34)
    S_GRN = (54, 118, 62)
    S_OLI = (64, 72, 54)
    AMB   = (246, 134, 24)
    shell_specs = [
        ("mdu_12ga_tungsten_ca.paa",      S_RED, YEL, 1, False),
        ("mdu_12ga_flak_ca.paa",          S_RED, YEL, 2, False),
        ("mdu_12ga_flaklr_ca.paa",        S_RED, GLD, 3, False),
        ("mdu_12ga_slug_ca.paa",          S_GRN, YEL, 1, False),
        ("mdu_12ga_frag12_ca.paa",        S_OLI, AMB, 2, False),
        ("mdu_12ga_drum_tungsten_ca.paa", S_RED, YEL, 1, True),
        ("mdu_12ga_drum_flak_ca.paa",     S_RED, YEL, 2, True),
        ("mdu_12ga_drum_flaklr_ca.paa",   S_RED, GLD, 3, True),
        ("mdu_12ga_drum_slug_ca.paa",     S_GRN, YEL, 1, True),
        ("mdu_12ga_drum_frag12_ca.paa",   S_OLI, AMB, 2, True),
    ]
    for fname, hcol, bcol, nb, drum in shell_specs:
        gen_12ga_icon(jam_data / fname, hcol, bcol, nb, drum)
        count += 1

    # 5) 2D Launcher, Canisters, EW Gun & Command Terminal icons (6 files)
    gen_cuas_launcher_icon(jam_data / "mdu_cuas_launcher_ca.paa")
    gen_cuas_canister_icon(jam_data / "mdu_cuas_micro_ca.paa", YEL, 1)
    gen_cuas_canister_icon(jam_data / "mdu_cuas_emp_ca.paa", (48, 212, 246), 2)
    gen_cuas_canister_icon(jam_data / "mdu_cuas_swarm_ca.paa", (242, 88, 34), 3)
    gen_ew_gun_icon(jam_data / "mdu_ew_gun_ca.paa")
    gen_terminal_icon(jam_data / "mdu_terminal_ca.paa")
    gen_dazzler_icon(jam_data / "mdu_ant_dazzler_ca.paa")
    gen_net_tube_icon(jam_data / "mdu_net_tube_ca.paa")
    gen_40mm_icon(jam_data / "mdu_40mm_drone_recon_ca.paa", (54, 214, 246), "RECON")
    gen_40mm_icon(jam_data / "mdu_40mm_drone_he_ca.paa",    (244, 92, 42),  "HE")
    gen_40mm_icon(jam_data / "mdu_40mm_drone_jam_ca.paa",   (242, 198, 36), "JAM")
    gen_40mm_icon(jam_data / "mdu_40mm_pike_sal_ca.paa",    (62, 232, 126), "PIKE")
    gen_cuas_optics_reticle(jam_data / "mdu_cuas_optics_ca.paa")
    gen_ar_rf_pulse_ring(det_data / "mdu_ar_rf_pulse_ca.paa")
    gen_dazzler_glow_puff(jam_data / "mdu_dazzler_glow_ca.paa")
    gen_mod_logo(src_dir.parent / "logo_mdu_ca.paa")
    count += 15

    return count


if __name__ == "__main__":
    root = Path(__file__).resolve().parent.parent
    n = generate_all(root / "src")
    print(f"Generated {n} Arma 3 .paa textures & tactical icons (pure Python stdlib).")
