import os
import subprocess
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.boundsPen import BoundsPen

OUT = "out"
os.makedirs(OUT, exist_ok=True)

SAND = "#FBF8F2"
INK = "#1D2A33"
TEAL = "#0F8B8D"
TEAL_DARK_BG = "#0B5E60"
CORAL = "#E4572E"
WHITE = "#FFFFFF"


def symbol_group(fg, bg_fill, small=False, dot=CORAL, ring_alpha=1.0):
    ring_w = 4.6 if small else 3.4
    tick_w = 4.6 if small else 3.4
    ticks = ""
    if not small:
        for x1, y1, x2, y2 in [(50, 9, 50, 17), (50, 83, 50, 91), (9, 50, 17, 50), (83, 50, 91, 50)]:
            ticks += f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{fg}" stroke-width="{tick_w}" stroke-linecap="round"/>'
    bow = "M50 22 C58.8 30.5 61.6 43 60 69 Q50 73 40 69 C38.4 43 41.2 30.5 50 22 Z"
    deck = "M50 30 C55 36.5 56.4 45 55.6 63 Q50 65 44.4 63 C43.6 45 45 36.5 50 30 Z"
    deck_svg = "" if small else f'<path d="{deck}" fill="{bg_fill}" opacity="0.14"/>'
    return (
        f'<circle cx="50" cy="50" r="{30 if not small else 31}" fill="none" stroke="{fg}" stroke-width="{ring_w}" opacity="{ring_alpha}"/>'
        f"{ticks}"
        f'<path d="{bow}" fill="{fg}"/>'
        f"{deck_svg}"
        f'<circle cx="50" cy="45" r="{6.4 if small else 5.6}" fill="{dot}"/>'
        f'<circle cx="50" cy="45" r="{6.4 if small else 5.6}" fill="none" stroke="{fg}" stroke-width="{1.2 if small else 1.4}"/>'
    )


def app_icon_svg(small=False):
    inner = symbol_group(WHITE, "#0B7A7C", small=small)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#16A3A5"/>
<stop offset="1" stop-color="#0B7476"/>
</linearGradient>
<linearGradient id="gloss" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#FFFFFF" stop-opacity="0.22"/>
<stop offset="0.5" stop-color="#FFFFFF" stop-opacity="0"/>
</linearGradient>
<filter id="shadow" x="-20%" y="-20%" width="140%" height="140%">
<feDropShadow dx="0" dy="12" stdDeviation="14" flood-color="#00262A" flood-opacity="0.32"/>
</filter>
</defs>
<rect x="100" y="100" width="824" height="824" rx="185" fill="url(#bg)" filter="url(#shadow)"/>
<rect x="100" y="100" width="824" height="824" rx="185" fill="url(#gloss)"/>
<rect x="101.5" y="101.5" width="821" height="821" rx="184" fill="none" stroke="#FFFFFF" stroke-opacity="0.18" stroke-width="3"/>
<g transform="translate(172 172) scale(6.8)">{inner}</g>
</svg>'''


def badge_svg(dark):
    bg = SAND if dark else TEAL
    fg = TEAL_DARK_BG if dark else WHITE
    inner = symbol_group(fg, bg)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="100" height="100" viewBox="0 0 100 100">
<rect width="100" height="100" rx="23" fill="{bg}"/>{inner}</svg>'''


font = TTFont("brand_font.ttf" if os.path.exists("brand_font.ttf") else "BlackOpsOne-Regular.ttf")
glyphset = font.getGlyphSet()
cmap = font.getBestCmap()
hmtx = font["hmtx"]
CAP = font["OS/2"].sCapHeight


def text_paths(text, tracking):
    x = 0
    parts = []
    for ch in text:
        gname = cmap[ord(ch)]
        pen = SVGPathPen(glyphset)
        glyphset[gname].draw(pen)
        d = pen.getCommands()
        parts.append((x, d))
        x += hmtx[gname][0] + tracking
    return parts, x - tracking


def wordmark_svg(dark, with_symbol=True):
    tracking = 70
    shoal, w1 = text_paths("SHOAL", tracking)
    strike, w2 = text_paths("STRIKE", tracking)
    gap = tracking
    total = w1 + gap + w2
    c1 = SAND if dark else INK
    c2 = "#7FD6CF" if dark else TEAL
    scale = 64 / CAP
    sym = 88
    pad_between = 22
    text_x0 = (sym + pad_between) if with_symbol else 0
    width = text_x0 + total * scale + 4
    height = sym
    baseline = sym / 2 + 64 / 2
    g = []
    for x, d in shoal:
        g.append(f'<path transform="translate({text_x0 + x*scale:.2f} {baseline:.2f}) scale({scale:.5f} {-scale:.5f})" d="{d}" fill="{c1}"/>')
    for x, d in strike:
        xx = text_x0 + (w1 + gap + x) * scale
        g.append(f'<path transform="translate({xx:.2f} {baseline:.2f}) scale({scale:.5f} {-scale:.5f})" d="{d}" fill="{c2}"/>')
    symbol = ""
    if with_symbol:
        bg = SAND if dark else TEAL
        fg = TEAL_DARK_BG if dark else WHITE
        symbol = f'<g transform="scale({sym/100})"><rect width="100" height="100" rx="23" fill="{bg}"/>{symbol_group(fg, bg)}</g>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{width:.0f}" height="{height}" viewBox="0 0 {width:.2f} {height}">{symbol}{"".join(g)}</svg>'


def write(name, svg):
    with open(os.path.join(OUT, name), "w") as f:
        f.write(svg)


write("AppIcon.svg", app_icon_svg())
write("AppIcon-small.svg", app_icon_svg(small=True))
write("Symbol-light.svg", badge_svg(False))
write("Symbol-dark.svg", badge_svg(True))
write("Lockup-light.svg", wordmark_svg(False))
write("Lockup-dark.svg", wordmark_svg(True))
write("Wordmark-light.svg", wordmark_svg(False, with_symbol=False))
write("Wordmark-dark.svg", wordmark_svg(True, with_symbol=False))


def render(svg, png, w=None, h=None, zoom=None):
    cmd = ["rsvg-convert", os.path.join(OUT, svg), "-o", os.path.join(OUT, png)]
    if zoom:
        cmd += ["-z", str(zoom)]
    if w:
        cmd += ["-w", str(w)]
    if h:
        cmd += ["-h", str(h)]
    subprocess.run(cmd, check=True)


for size in (16, 32, 64, 128, 256, 512, 1024):
    src = "AppIcon-small.svg" if size <= 32 else "AppIcon.svg"
    render(src, f"icon_{size}.png", w=size, h=size)
render("Lockup-light.svg", "Lockup-light@3x.png", zoom=3)
render("Lockup-dark.svg", "Lockup-dark@3x.png", zoom=3)
render("Symbol-light.svg", "Symbol-light@3x.png", zoom=6)
render("Symbol-dark.svg", "Symbol-dark@3x.png", zoom=6)
print("ok")
