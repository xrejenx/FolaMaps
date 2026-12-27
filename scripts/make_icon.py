#!/usr/bin/env python3
"""Fola Maps 0.1.1 animated icon generator.

Design: a rounded map tile (terrain, water, trail, chunk grid) with the
mod's signature gold waypoint ring pulse — the same animation the mod
draws when a waypoint is created — plus a compass needle that settles
north. Two staggered rings loop seamlessly.

Outputs:
  icon.png  — 386×386 APNG, <= 256 KiB, square (package-checker limits)
  icon.svg  — SMIL-animated SVG of the same scene
"""
import math
from PIL import Image, ImageDraw

SIZE = 386          # final canvas (matches the previous icon and the SVG)
SS = 2              # supersampling factor for antialiasing
W = SIZE * SS
FRAMES = 24         # APNG frames
DURATION_MS = 70    # per frame -> 1.68 s loop
FPS_SVG = 1000 / DURATION_MS

GOLD = (242, 193, 78)
GOLD_DARK = (176, 128, 32)
SLATE = (43, 52, 64)
SLATE_DARK = (33, 40, 50)
LAND = (139, 191, 111)
LAND_DARK = (113, 165, 88)
WATER = (91, 141, 214)
WATER_DARK = (70, 116, 182)
SAND = (232, 217, 160)
WHITE = (245, 245, 245)
RED = (226, 106, 106)


def lerp(a, b, t):
    return a + (b - a) * t


def draw_scene(phase: float) -> Image.Image:
    """One frame; phase in [0,1) is the ring-pulse loop position."""
    im = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # --- rounded map tile -------------------------------------------------
    radius = 70 * SS
    d.rounded_rectangle([0, 0, W - 1, W - 1], radius=radius, fill=SLATE)

    inset = 30 * SS
    land_box = [inset, inset, W - 1 - inset, W - 1 - inset]
    d.rounded_rectangle(land_box, radius=48 * SS, fill=LAND)

    # --- water: lake in the lower-left + river band ------------------------
    lake_c = (int(W * 0.36), int(W * 0.70))
    lake_r = int(W * 0.155)
    d.ellipse([lake_c[0] - lake_r, lake_c[1] - lake_r * 0.8,
               lake_c[0] + lake_r, lake_c[1] + lake_r * 0.8], fill=WATER)
    d.ellipse([lake_c[0] - lake_r + 8 * SS, lake_c[1] - lake_r * 0.8 + 6 * SS,
               lake_c[0] + lake_r - 20 * SS, lake_c[1] + lake_r * 0.8 - 10 * SS],
              fill=WATER_DARK)
    # river from the lake toward the right edge
    river = [(lake_c[0] + lake_r - 10 * SS, lake_c[1] - 6 * SS),
             (int(W * 0.58), int(W * 0.62)),
             (int(W * 0.78), int(W * 0.66)),
             (W - 1 - inset, int(W * 0.60))]
    d.line(river, fill=WATER, width=14 * SS, joint="curve")

    # --- hills: darker green patches --------------------------------------
    for (cx, cy, rx, ry) in [(0.66, 0.36, 0.16, 0.10), (0.80, 0.76, 0.13, 0.09),
                             (0.30, 0.30, 0.11, 0.07)]:
        cx, cy = int(W * cx), int(W * cy)
        rx, ry = int(W * rx), int(W * ry)
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=LAND_DARK)

    # --- sand trail from lower-left to the waypoint -----------------------
    wp = (int(W * 0.575), int(W * 0.435))  # waypoint pin position
    trail = [(int(W * 0.34), W - 1 - inset + 6 * SS),
             (int(W * 0.38), int(W * 0.78)),
             (int(W * 0.47), int(W * 0.62)),
             (wp[0] - 8 * SS, wp[1] + 16 * SS)]
    d.line(trail, fill=SAND, width=9 * SS, joint="curve")
    # dashed look: overlay slate ticks
    for i in range(1, 8):
        t = i / 8
        x = lerp(trail[0][0], wp[0], t)
        y = lerp(trail[0][1], wp[1], t ** 1.15)
        d.line([(x - 4 * SS, y - 2 * SS), (x + 4 * SS, y + 2 * SS)],
               fill=SLATE, width=3 * SS)

    # --- chunk grid --------------------------------------------------------
    for i in range(1, 4):
        v = inset + (W - 1 - 2 * inset) * i / 4
        d.line([(v, inset + 10 * SS), (v, W - 1 - inset - 10 * SS)],
               fill=(255, 255, 255, 26), width=2 * SS)
        d.line([(inset + 10 * SS, v), (W - 1 - inset - 10 * SS, v)],
               fill=(255, 255, 255, 26), width=2 * SS)

    # --- compass rose, top-right -------------------------------------------
    comp_c = (W - 1 - inset - int(W * 0.085), inset + int(W * 0.085))
    comp_r = int(W * 0.062)
    d.ellipse([comp_c[0] - comp_r, comp_c[1] - comp_r,
               comp_c[0] + comp_r, comp_c[1] + comp_r], fill=(255, 255, 255, 60))
    # needle: settles north with a gentle wobble
    wobble = math.sin(phase * 2 * math.pi) * 0.10
    ang = -math.pi / 2 + wobble
    nx, ny = math.cos(ang), math.sin(ang)
    d.polygon([(comp_c[0] + nx * comp_r * 0.92, comp_c[1] + ny * comp_r * 0.92),
               (comp_c[0] - ny * comp_r * 0.22, comp_c[1] + nx * comp_r * 0.22),
               (comp_c[0] + ny * comp_r * 0.22, comp_c[1] - nx * comp_r * 0.22)],
              fill=RED)
    d.polygon([(comp_c[0] - nx * comp_r * 0.92, comp_c[1] - ny * comp_r * 0.92),
               (comp_c[0] - ny * comp_r * 0.22, comp_c[1] + nx * comp_r * 0.22),
               (comp_c[0] + ny * comp_r * 0.22, comp_c[1] - nx * comp_r * 0.22)],
              fill=WHITE)

    # --- waypoint pin (gold diamond with dark outline) ----------------------
    pin_r = 17 * SS
    diamond = [(wp[0], wp[1] - pin_r), (wp[0] + pin_r, wp[1]),
               (wp[0], wp[1] + pin_r), (wp[0] - pin_r, wp[1])]
    d.polygon(diamond, outline=GOLD_DARK, width=4 * SS)
    d.polygon([(p[0] * 0.78 + wp[0] * 0.22, p[1] * 0.78 + wp[1] * 0.22)
               for p in diamond], fill=GOLD)
    # centre dot pulses slightly with the ring
    pulse = 0.5 + 0.5 * math.sin(phase * 2 * math.pi)
    dot_r = int((5 + 1.6 * pulse) * SS)
    d.ellipse([wp[0] - dot_r, wp[1] - dot_r, wp[0] + dot_r, wp[1] + dot_r],
              fill=SLATE_DARK)

    # --- the ring pulse: two staggered expanding gold rings ------------------
    # clip to the map area so rings never cross the frame
    mask = Image.new("L", (W, W), 0)
    ImageDraw.Draw(mask).rounded_rectangle(land_box, radius=48 * SS, fill=255)
    rings = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rings)
    for k in range(2):
        ph = (phase + 0.5 * k) % 1.0
        # ease-out growth; opacity fades to zero as the ring grows
        eased = 1 - (1 - ph) ** 2
        rr = lerp(pin_r * 1.5, W * 0.30, eased)
        alpha = int(lerp(200, 0, min(1.0, ph * 1.25)))
        if alpha > 0:
            width = max(2, int(lerp(7 * SS, 2 * SS, eased)))
            rd.ellipse([wp[0] - rr, wp[1] - rr, wp[0] + rr, wp[1] + rr],
                       outline=GOLD + (alpha,), width=width)
    im.paste(Image.composite(rings, Image.new("RGBA", (W, W), (0, 0, 0, 0)), mask),
             (0, 0), Image.composite(rings, Image.new("RGBA", (W, W), (0, 0, 0, 0)), mask))

    # --- highlight edge on the tile ----------------------------------------
    d.rounded_rectangle([0, 0, W - 1, W - 1], radius=radius,
                        outline=(255, 255, 255, 36), width=3 * SS)
    return im.resize((SIZE, SIZE), Image.LANCZOS)


def build_apng(path: str):
    # Every frame is a fully opaque full-frame image (the rounded corners are
    # constant transparent), so plain frame replacement is correct and PIL
    # stores only the per-frame diff region.
    frames = [draw_scene(i / FRAMES).convert("RGB") for i in range(FRAMES)]
    frames[0].save(path, save_all=True, append_images=frames[1:],
                   duration=DURATION_MS, loop=0, optimize=True)
    import os
    size = os.path.getsize(path)
    if size > 256 * 1024:  # fall back to a shared 96-colour palette
        master = Image.new("RGB", (SIZE, SIZE * FRAMES))
        for i, f in enumerate(frames):
            master.paste(f, (0, SIZE * i))
        palette = master.quantize(colors=96, method=Image.Quantize.FASTOCTREE,
                                  dither=Image.Dither.NONE)
        quantized = [f.quantize(palette=palette, dither=Image.Dither.NONE)
                     for f in frames]
        quantized[0].save(path, save_all=True, append_images=quantized[1:],
                          duration=DURATION_MS, loop=0, optimize=True)
        size = os.path.getsize(path)
    assert size <= 256 * 1024, f"APNG too large: {size}"
    # verify it parses as an animated PNG with multiple frames
    check = Image.open(path)
    assert getattr(check, "is_animated", False) and check.n_frames == FRAMES
    print(f"icon.png: {size} bytes, {check.n_frames} frames @ {DURATION_MS} ms")


def build_svg(path: str):
    cycle = FRAMES * DURATION_MS
    # geometry in 386-unit space (the same coordinates as the PNG design)
    svg = f'''<?xml version="1.0" encoding="UTF-8"?>
<!-- Fola Maps icon: the mod's gold waypoint ring pulse. Animated with SMIL. -->
<svg version="1.1" xmlns="http://www.w3.org/2000/svg" width="386" height="386" viewBox="0 0 386 386">
  <!-- map tile -->
  <rect x="0" y="0" width="386" height="386" rx="35" fill="#2b3440"/>
  <rect x="30" y="30" width="326" height="326" rx="24" fill="#8fbf6f"/>
  <!-- chunk grid -->
  <g stroke="#ffffff" stroke-opacity="0.1" stroke-width="1">
    <line x1="111.5" y1="40" x2="111.5" y2="346"/><line x1="193" y1="40" x2="193" y2="346"/><line x1="274.5" y1="40" x2="274.5" y2="346"/>
    <line x1="40" y1="111.5" x2="346" y2="111.5"/><line x1="40" y1="193" x2="346" y2="193"/><line x1="40" y1="274.5" x2="346" y2="274.5"/>
  </g>
  <!-- hills -->
  <ellipse cx="255" cy="139" rx="62" ry="39" fill="#71a558"/>
  <ellipse cx="309" cy="293" rx="50" ry="35" fill="#71a558"/>
  <ellipse cx="116" cy="116" rx="42" ry="27" fill="#71a558"/>
  <!-- lake and river -->
  <ellipse cx="139" cy="270" rx="60" ry="48" fill="#5b8dd6"/>
  <ellipse cx="147" cy="266" rx="38" ry="31" fill="#4674b6"/>
  <path d="M190,264 C220,252 260,250 290,236 Q320,224 356,232" fill="none" stroke="#5b8dd6" stroke-width="7" stroke-linecap="round"/>
  <!-- trail to the waypoint -->
  <path d="M131,356 C140,320 165,286 205,250" fill="none" stroke="#e8d9a0" stroke-width="4.5" stroke-linecap="round"/>
  <!-- compass rose, top-right: the needle settles north -->
  <g>
    <circle cx="305" cy="63" r="24" fill="#ffffff" fill-opacity="0.24"/>
    <g transform="rotate(-9 305 63)">
      <polygon points="305,42 310,63 300,63" fill="#e26a6a"/>
      <polygon points="305,84 310,63 300,63" fill="#f5f5f5"/>
      <animateTransform attributeName="transform" type="rotate" values="-9 305 63; 9 305 63; -9 305 63"
        dur="{cycle * 2}ms" repeatCount="indefinite" calcMode="spline"
        keyTimes="0; 0.5; 1" keySplines="0.45 0 0.55 1; 0.45 0 0.55 1"/>
    </g>
  </g>
  <!-- waypoint pin -->
  <g>
    <polygon points="222,151 240,169 222,187 204,169" fill="none" stroke="#b08020" stroke-width="4"/>
    <polygon points="222,157 234,169 222,181 210,169" fill="#f2c14e"/>
    <circle cx="222" cy="169" r="6" fill="#212832">
      <animate attributeName="r" values="6; 7.5; 6" dur="{cycle}ms" repeatCount="indefinite"/>
    </circle>
  </g>
  <!-- the ring pulse: two staggered gold rings, eased and fading -->
  <g>
    <circle cx="222" cy="169" r="26" fill="none" stroke="#f2c14e" stroke-width="7">
      <animate attributeName="r" values="26; 116" dur="{cycle}ms" repeatCount="indefinite"
        calcMode="spline" keyTimes="0; 1" keySplines="0.2 0.6 0.6 1"/>
      <animate attributeName="stroke-opacity" values="0.8; 0" dur="{cycle}ms" repeatCount="indefinite"/>
      <animate attributeName="stroke-width" values="7; 2" dur="{cycle}ms" repeatCount="indefinite"/>
    </circle>
    <circle cx="222" cy="169" r="26" fill="none" stroke="#f2c14e" stroke-width="7">
      <animate attributeName="r" values="26; 116" dur="{cycle}ms" begin="{cycle / 2}ms" repeatCount="indefinite"
        calcMode="spline" keyTimes="0; 1" keySplines="0.2 0.6 0.6 1"/>
      <animate attributeName="stroke-opacity" values="0.8; 0" dur="{cycle}ms" begin="{cycle / 2}ms" repeatCount="indefinite"/>
      <animate attributeName="stroke-width" values="7; 2" dur="{cycle}ms" begin="{cycle / 2}ms" repeatCount="indefinite"/>
    </circle>
  </g>
  <!-- tile edge highlight -->
  <rect x="1.5" y="1.5" width="383" height="383" rx="34" fill="none" stroke="#ffffff" stroke-opacity="0.14" stroke-width="3"/>
</svg>
'''
    with open(path, "w") as f:
        f.write(svg)
    import os
    print(f"icon.svg: {os.path.getsize(path)} bytes")


if __name__ == "__main__":
    import sys
    base = sys.argv[1] if len(sys.argv) > 1 else "."
    build_apng(f"{base}/icon.png")
    build_svg(f"{base}/icon.svg")
