#!/usr/bin/env python3
"""Animate the Fola Maps wordmark with the mod's gold waypoint ring pulse.

The base artwork is scripts/logo_base.svg (the new Fola Maps logo). The
animation adds a gold ring that expands from the counter of the "A" and
fades, plus a small pulsing waypoint dot - the same pulse the mod draws
when a waypoint is created. The wordmark itself is unchanged.

Outputs:
  icon.png  - 386x386 APNG, 20 frames at 70 ms (1.40 s loop), <= 256 KiB
            (Pillow merges identical frames, so 18 frames are stored)
  icon.svg  - the base SVG with the same ring pulse in SMIL
"""
import math
import os

import cairosvg
from PIL import Image, ImageDraw

SIZE = 386
SS = 2
W = SIZE * SS
FRAMES = 20
DURATION_MS = 70
GOLD = (242, 193, 78, 255)
GOLD_DARK = (150, 105, 24, 255)
DOT = (242, 193, 78, 255)
# The counter (the triangular hole) of the "A" in MAP, in 386 px coordinates.
CENTER = (222, 110)


def ease_out(t: float) -> float:
    return 1 - (1 - t) ** 3


def ring(phase: float):
    """Radius, width and alpha of the ring at phase in [0, 1)."""
    t = ease_out(phase)
    radius = 12 + 66 * t
    width = 5 - 3.5 * t
    alpha = int(235 * (1 - t) ** 1.5)
    return radius * SS, max(1, int(width * SS)), alpha


def frame(base: Image.Image, phase: float) -> Image.Image:
    im = base.copy()
    d = ImageDraw.Draw(im, "RGBA")
    cx, cy = CENTER[0] * SS, CENTER[1] * SS
    radius, width, alpha = ring(phase)
    if alpha > 0:
        box = [cx - radius, cy - radius, cx + radius, cy + radius]
        d.ellipse(box, outline=GOLD_DARK[:3] + (alpha,), width=width + 2 * SS)
        d.ellipse(box, outline=GOLD[:3] + (alpha,), width=width)
    # The waypoint dot breathes with the ring.
    dot_r = (4.0 + 1.4 * math.sin(phase * 2 * math.pi)) * SS
    d.ellipse([cx - dot_r, cy - dot_r, cx + dot_r, cy + dot_r], fill=DOT)
    return im.resize((SIZE, SIZE), Image.LANCZOS).convert("RGB")


def build_apng(base_path: str, out_path: str) -> None:
    rendered = out_path + ".base.png"
    cairosvg.svg2png(url=base_path, write_to=rendered, output_width=W, output_height=W)
    base = Image.open(rendered).convert("RGBA")
    os.remove(rendered)
    frames = [frame(base, i / FRAMES) for i in range(FRAMES)]
    frames[0].save(
        out_path,
        save_all=True,
        append_images=frames[1:],
        duration=DURATION_MS,
        loop=0,
        disposal=0,
        blend=0,
    )
    size = os.path.getsize(out_path)
    check = Image.open(out_path)
    assert size <= 256 * 1024, f"APNG too large: {size}"
    assert getattr(check, "is_animated", False), "icon.png is not animated"
    # Pillow merges consecutive identical frames and gives the merged frame
    # their summed duration, so the loop still lasts FRAMES * DURATION_MS.
    total = 0
    for index in range(check.n_frames):
        check.seek(index)
        total += check.info.get("duration", DURATION_MS)
    assert total == FRAMES * DURATION_MS, f"loop is {total} ms, not {FRAMES * DURATION_MS} ms"
    print(
        f"icon.png: {size} bytes, {check.n_frames} frames, "
        f"{total / 1000:.2f} s loop"
    )


def build_svg(base_path: str, out_path: str) -> None:
    svg = open(base_path, encoding="utf-8").read()
    cx, cy = CENTER
    duration = FRAMES * DURATION_MS
    pulse = f"""
  <!-- The mod's gold waypoint ring pulse, anchored in the counter of the A. -->
  <g>
    <circle cx="{cx}" cy="{cy}" r="12" fill="none" stroke="#966918" stroke-width="6" stroke-opacity="0.9">
      <animate attributeName="r" values="12;78" dur="{duration}ms" repeatCount="indefinite"
        calcMode="spline" keyTimes="0;1" keySplines="0.2 0.6 0.6 1"/>
      <animate attributeName="stroke-opacity" values="0.9;0" dur="{duration}ms" repeatCount="indefinite"/>
      <animate attributeName="stroke-width" values="6;1.5" dur="{duration}ms" repeatCount="indefinite"/>
    </circle>
    <circle cx="{cx}" cy="{cy}" r="12" fill="none" stroke="#f2c14e" stroke-width="5">
      <animate attributeName="r" values="12;78" dur="{duration}ms" repeatCount="indefinite"
        calcMode="spline" keyTimes="0;1" keySplines="0.2 0.6 0.6 1"/>
      <animate attributeName="stroke-opacity" values="0.92;0" dur="{duration}ms" repeatCount="indefinite"/>
      <animate attributeName="stroke-width" values="5;1.2" dur="{duration}ms" repeatCount="indefinite"/>
    </circle>
    <circle cx="{cx}" cy="{cy}" r="4" fill="#f2c14e">
      <animate attributeName="r" values="4;5.4;4" dur="{duration}ms" repeatCount="indefinite"/>
    </circle>
  </g>
</svg>"""
    svg = svg.replace("</svg>", pulse)
    open(out_path, "w", encoding="utf-8").write(svg)
    print(f"icon.svg: {os.path.getsize(out_path)} bytes")


if __name__ == "__main__":
    base = os.path.join(os.path.dirname(__file__), "logo_base.svg")
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    build_apng(base, os.path.join(root, "native", "icon.png"))
    build_svg(base, os.path.join(root, "native", "icon.svg"))
