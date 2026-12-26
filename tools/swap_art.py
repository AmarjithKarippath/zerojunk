"""Draws the landing page's swap illustrations: made-up products in realistic packaging.

Run: python3 tools/swap_art.py   (writes website/assets/swaps/*.svg)
All brand names are invented for illustration.
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "website", "assets", "swaps")
SANS = "-apple-system, BlinkMacSystemFont, 'Helvetica Neue', Arial, sans-serif"
SERIF = "Georgia, 'Times New Roman', serif"
W, H = 420, 250


def frame(name, title, left, right, defs):
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" role="img" aria-label="{title}">
<defs>
  <radialGradient id="{name}-shadow"><stop offset="0" stop-color="#2B1114" stop-opacity="0.28"/><stop offset="1" stop-color="#2B1114" stop-opacity="0"/></radialGradient>
  <linearGradient id="{name}-ugly-bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF1EF"/><stop offset="1" stop-color="#FFDCD7"/></linearGradient>
  <linearGradient id="{name}-good-bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#EEF9F2"/><stop offset="1" stop-color="#D3F0DE"/></linearGradient>
  {defs}
</defs>
<rect x="0" y="0" width="186" height="{H}" rx="18" fill="url(#{name}-ugly-bg)"/>
<rect x="234" y="0" width="186" height="{H}" rx="18" fill="url(#{name}-good-bg)"/>
<ellipse cx="93" cy="226" rx="66" ry="9" fill="url(#{name}-shadow)"/>
<ellipse cx="327" cy="226" rx="66" ry="9" fill="url(#{name}-shadow)"/>
{left}
{right}
<rect x="12" y="12" width="70" height="30" rx="15" fill="#FF0800"/>
<text x="47" y="33" text-anchor="middle" font-family="{SANS}" font-size="17" font-weight="800" fill="#fff">Ugly</text>
<rect x="246" y="12" width="74" height="30" rx="15" fill="#1F9D5B"/>
<text x="283" y="33" text-anchor="middle" font-family="{SANS}" font-size="17" font-weight="800" fill="#fff">Good</text>
<circle cx="210" cy="125" r="20" fill="#fff" stroke="#F3DFE1" stroke-width="2"/>
<path d="M200 125 H219 M212 117 L220 125 L212 133" fill="none" stroke="#2B1114" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
'''
    with open(os.path.join(OUT, f"{name}.svg"), "w") as f:
        f.write(svg)


def box(cx, front, side, top, content, gid):
    """A cereal box seen slightly from the right: front, side and top faces."""
    x0, x1, y0, y1, d = cx - 50, cx + 38, 64, 220, 16
    return f'''<g>
  <polygon points="{x1},{y0} {x1+d},{y0-10} {x1+d},{y1-10} {x1},{y1}" fill="{side}"/>
  <polygon points="{x0},{y0} {x0+d},{y0-10} {x1+d},{y0-10} {x1},{y0}" fill="{top}"/>
  <rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" fill="url(#{gid})"/>
  <clipPath id="{gid}-clip"><rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}"/></clipPath>
  <g clip-path="url(#{gid}-clip)">{content}</g>
  <rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" fill="url(#gloss)" />
</g>'''


def bowl(cx, cy, rings, rx=30):
    out = f'<path d="M{cx-rx} {cy} Q{cx-rx+2} {cy+30} {cx} {cy+30} Q{cx+rx-2} {cy+30} {cx+rx} {cy} Z" fill="#FFFFFF" stroke="#D9D2E6" stroke-width="1.5"/>'
    out += f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="7" fill="#FFF9F0"/>'
    pos = [(-20, -2), (-9, -7), (2, -3), (13, -8), (22, -2), (-15, 3), (6, 3), (17, 3), (-3, -10), (9, -13), (-14, -10)]
    for (dx, dy), c in zip(pos, rings):
        out += f'<circle cx="{cx+dx}" cy="{cy+dy}" r="4.6" fill="none" stroke="{c}" stroke-width="3.4"/>'
    return out


def cereal():
    gloss = '''<linearGradient id="gloss" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset="0.55" stop-color="#fff" stop-opacity="0"/><stop offset="0.7" stop-color="#fff" stop-opacity="0.18"/><stop offset="0.85" stop-color="#fff" stop-opacity="0"/></linearGradient>'''
    defs = gloss + '''
  <linearGradient id="loop-front" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7A1FD1"/><stop offset="0.55" stop-color="#C21CB6"/><stop offset="1" stop-color="#FF3D7F"/></linearGradient>
  <linearGradient id="meadow-front" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F3E6CC"/><stop offset="1" stop-color="#E2CDA3"/></linearGradient>'''
    neon = ["#FF0800", "#FFD400", "#00B3FF", "#32E05A", "#FF7A00", "#FF4FD8", "#FFD400", "#00B3FF", "#32E05A", "#FF0800", "#FF7A00"]
    cx = 93
    burst = " ".join(f"{cx+22+(14 if i%2==0 else 8)*__import__('math').cos(i*0.5236):.1f},{196+(14 if i%2==0 else 8)*__import__('math').sin(i*0.5236):.1f}" for i in range(12))
    ugly = box(cx, None, "#4B0F86", "#9B3CF0", f'''
    <circle cx="{cx-40}" cy="82" r="26" fill="#FFD400" opacity="0.25"/>
    <text x="{cx-6}" y="94" text-anchor="middle" font-family="{SANS}" font-size="19" font-weight="900" font-style="italic" fill="#FFE600" stroke="#3A0A6B" stroke-width="3" paint-order="stroke" letter-spacing="-0.5" transform="rotate(-6 {cx-6} 94)">LOOP</text>
    <text x="{cx-6}" y="114" text-anchor="middle" font-family="{SANS}" font-size="19" font-weight="900" font-style="italic" fill="#FFE600" stroke="#3A0A6B" stroke-width="3" paint-order="stroke" letter-spacing="-0.5" transform="rotate(-6 {cx-6} 114)">ZILLA</text>
    <text x="{cx-6}" y="130" text-anchor="middle" font-family="{SANS}" font-size="7" font-weight="800" fill="#fff" letter-spacing="1.2">NEON LOOPS</text>
    {bowl(cx-8, 158, neon)}
    <polygon points="{burst}" fill="#FFE600" stroke="#FF7A00" stroke-width="1.5"/>
    <text x="{cx+22}" y="195" text-anchor="middle" font-family="{SANS}" font-size="5.2" font-weight="900" fill="#C21CB6">MORE</text>
    <text x="{cx+22}" y="202" text-anchor="middle" font-family="{SANS}" font-size="5.2" font-weight="900" fill="#C21CB6">COLOR!</text>
    <text x="{cx-46}" y="214" font-family="{SANS}" font-size="6.5" font-weight="700" fill="#FFE3F4">NET WT 12 OZ</text>''', "loop-front")
    cx = 327
    wheat = "".join(f'<ellipse cx="{cx+26+(3 if i%2 else -3)}" cy="{100+i*6}" rx="2.6" ry="5" fill="#C9963E" transform="rotate({25 if i%2 else -25} {cx+26+(3 if i%2 else -3)} {100+i*6})"/>' for i in range(6))
    good = box(cx, None, "#B79563", "#EBDABA", f'''
    <rect x="{cx-50}" y="64" width="88" height="22" fill="#2E6B3F"/>
    <text x="{cx-6}" y="80" text-anchor="middle" font-family="{SERIF}" font-size="13" font-style="italic" fill="#F3E6CC">Meadowgrain</text>
    <text x="{cx-14}" y="104" text-anchor="middle" font-family="{SERIF}" font-size="13" font-weight="700" fill="#2E4A2F">Whole</text>
    <text x="{cx-14}" y="119" text-anchor="middle" font-family="{SERIF}" font-size="13" font-weight="700" fill="#2E4A2F">Grain O's</text>
    <path d="M{cx+26} 98 V150" stroke="#A87A2E" stroke-width="1.5"/>{wheat}
    {bowl(cx-8, 160, ["#C99245", "#D9A75A", "#BF8638"] * 4)}
    <circle cx="{cx-28}" cy="152" r="3.6" fill="#3B4A9E"/><circle cx="{cx+4}" cy="150" r="3.6" fill="#3B4A9E"/><circle cx="{cx-12}" cy="148" r="3.6" fill="#3B4A9E"/>
    <circle cx="{cx+22}" cy="190" r="15" fill="#2E6B3F"/><circle cx="{cx+22}" cy="190" r="12" fill="none" stroke="#F3E6CC" stroke-width="0.8" stroke-dasharray="2 1.5"/>
    <text x="{cx+22}" y="188.5" text-anchor="middle" font-family="{SANS}" font-size="4.6" font-weight="800" fill="#F3E6CC">NO ADDED</text>
    <text x="{cx+22}" y="195" text-anchor="middle" font-family="{SANS}" font-size="4.6" font-weight="800" fill="#F3E6CC">SUGAR</text>
    <text x="{cx-46}" y="214" font-family="{SANS}" font-size="6.5" font-weight="700" fill="#6B5634">WHOLE GRAIN</text>''', "meadow-front")
    frame("cereal", "Swap LOOPZILLA, a neon dyed kids' cereal (Ugly), for Meadowgrain Whole Grain O's with no added sugar (Good). Brands are made up.", ugly, good, defs)


def crimp(x, y0, y1, step=5, depth=6, left=True):
    pts, y, i = [], y0, 0
    while y <= y1:
        pts.append(f"{x - depth if (i % 2 == 0) == left else x},{y}" if left else f"{x + depth if i % 2 == 0 else x},{y}")
        y += step; i += 1
    return pts


def bars():
    defs = '''
  <linearGradient id="choc-wrap" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FF4A3D"/><stop offset="0.45" stop-color="#E0161B"/><stop offset="1" stop-color="#8E0A12"/></linearGradient>
  <linearGradient id="choc-end" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#C8101A"/><stop offset="1" stop-color="#6E070D"/></linearGradient>
  <linearGradient id="kraft" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E7D1A6"/><stop offset="0.5" stop-color="#D9BE8A"/><stop offset="1" stop-color="#BFA06B"/></linearGradient>
  <linearGradient id="bar-shine" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff" stop-opacity="0.45"/><stop offset="0.35" stop-color="#fff" stop-opacity="0"/></linearGradient>
  <linearGradient id="oat" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E9C98F"/><stop offset="1" stop-color="#C9A062"/></linearGradient>'''

    def wrapper(cx, fill, endfill, content, clip_id):
        x0, x1, y0, y1 = cx - 64, cx + 64, 140, 204
        lz = " ".join(f"{x0 - (8 if i % 2 == 0 else 2)},{y0 + i * 4}" for i in range(15))
        rz = " ".join(f"{x1 + (8 if i % 2 == 0 else 2)},{y1 - i * 4}" for i in range(15))
        return f'''<g transform="rotate(-8 {cx} 172)">
  <polygon points="{x0},{y0} {lz} {x0},{y1}" fill="{endfill}"/>
  <polygon points="{x1},{y1} {rz} {x1},{y0}" fill="{endfill}"/>
  <rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" rx="4" fill="{fill}"/>
  <clipPath id="{clip_id}"><rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" rx="4"/></clipPath>
  <g clip-path="url(#{clip_id})">{content}</g>
  <rect x="{x0}" y="{y0}" width="{x1-x0}" height="{y1-y0}" rx="4" fill="url(#bar-shine)"/>
  <path d="M{x0+4} {y1-3} H{x1-4}" stroke="#000" stroke-opacity="0.15" stroke-width="2"/>
</g>'''

    cx = 93
    drips = "".join(f'<path d="M{cx-62+i*14} 140 v{6+(i*7)%9} a3.5 3.5 0 0 0 7 0 v-{6+(i*7)%9} Z" fill="#5A2A12"/>' for i in range(10))
    ugly = wrapper(cx, "url(#choc-wrap)", "url(#choc-end)", f'''
    <rect x="{cx-64}" y="138" width="128" height="6" fill="#5A2A12"/>{drips}
    <text x="{cx}" y="180" text-anchor="middle" font-family="{SANS}" font-size="15.5" font-weight="900" font-style="italic" fill="#FFE600" stroke="#5A0A0E" stroke-width="3.2" paint-order="stroke" letter-spacing="-0.6">CHOC-O-RAMA</text>
    <text x="{cx-56}" y="195" font-family="{SANS}" font-size="6.5" font-weight="800" fill="#FFE3E3" letter-spacing="1.4">CARAMEL</text>
    <rect x="{cx+30}" y="186" width="28" height="13" rx="3" fill="#FFE600"/>
    <text x="{cx+44}" y="195" text-anchor="middle" font-family="{SANS}" font-size="6" font-weight="900" fill="#C8101A">KING</text>''', "choc-clip")
    cx = 327
    bits = ""
    import random
    rnd = random.Random(7)
    for _ in range(26):
        x = cx - 36 + rnd.random() * 72; y = 166 + rnd.random() * 24
        kind = rnd.choice(["nut", "nut", "berry", "oat", "oat"])
        if kind == "nut": bits += f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="4.2" ry="2.6" fill="#A8692F" transform="rotate({rnd.randint(-40,40)} {x:.1f} {y:.1f})"/>'
        elif kind == "berry": bits += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="2.6" fill="#A3173A"/>'
        else: bits += f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="2.6" ry="1.6" fill="#F6E5BF"/>'
    good = wrapper(cx, "url(#kraft)", "#B8975E", f'''
    <text x="{cx}" y="158" text-anchor="middle" font-family="{SERIF}" font-size="15" font-style="italic" fill="#2E5B34">Hedgerow</text>
    <rect x="{cx-40}" y="163" width="80" height="30" rx="15" fill="url(#oat)" stroke="#fff" stroke-opacity="0.7" stroke-width="2"/>
    <clipPath id="win"><rect x="{cx-40}" y="163" width="80" height="30" rx="15"/></clipPath><g clip-path="url(#win)">{bits}</g>
    <text x="{cx}" y="200" text-anchor="middle" font-family="{SANS}" font-size="6" font-weight="800" fill="#4A3B22" letter-spacing="1">FRUIT &amp; NUT BAR</text>
    <path d="M{cx-58} 148 q6 -6 12 0 q-6 5 -12 0" fill="#4E8A3A"/><path d="M{cx+46} 148 q6 -6 12 0 q-6 5 -12 0" fill="#4E8A3A"/>''', "kraft-clip")
    rnd2 = random.Random(3)
    loose_ugly = "".join(f'<g transform="translate({93-48+i*24} {204+(i%2)*6}) rotate({rnd2.randint(-30,30)})"><rect x="-8" y="-6" width="16" height="12" rx="2" fill="#5A2A12"/><rect x="-8" y="-6" width="16" height="4" rx="2" fill="#E8A33A"/></g>' for i in range(5))
    loose_good = "".join(f'<ellipse cx="{327-50+i*20}" cy="{205+(i%2)*6}" rx="7" ry="4.4" fill="#A8692F" transform="rotate({rnd2.randint(-40,40)} {327-50+i*20} {205+(i%2)*6})"/>' for i in range(6)) + "".join(f'<circle cx="{327-40+i*20}" cy="{213-(i%2)*10}" r="3.6" fill="#A3173A"/>' for i in range(5))
    ugly = f'<g transform="translate(0 -36)">{ugly}</g>' + loose_ugly
    good = f'<g transform="translate(0 -36)">{good}</g>' + loose_good
    frame("sweet-snacks", "Swap CHOC-O-RAMA, a king-size candy bar (Ugly), for a Hedgerow fruit and nut bar with five ingredients (Good). Brands are made up.", ugly, good, defs)


def chips():
    defs = '''
  <linearGradient id="blaze-bag" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#5A0508"/><stop offset="0.3" stop-color="#C8101A"/><stop offset="0.55" stop-color="#FF2A1A"/><stop offset="0.8" stop-color="#B00D16"/><stop offset="1" stop-color="#4A0306"/></linearGradient>
  <linearGradient id="salt-bag" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#D9D2BE"/><stop offset="0.3" stop-color="#F7F3E8"/><stop offset="0.55" stop-color="#FFFFFF"/><stop offset="0.8" stop-color="#EFE9D9"/><stop offset="1" stop-color="#CFC7B0"/></linearGradient>
  <linearGradient id="flame" x1="0" y1="1" x2="0" y2="0"><stop offset="0" stop-color="#FF7A00"/><stop offset="1" stop-color="#FFE600"/></linearGradient>
  <linearGradient id="gold-chip" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FAD67A"/><stop offset="1" stop-color="#E0A63A"/></linearGradient>'''

    def bag(cx, fill, content, clip_id, crimp_fill):
        x0, x1, y0, y1 = cx - 50, cx + 50, 62, 216
        top = " ".join(f"{x0 + i * 5},{y0 + (0 if i % 2 == 0 else 5)}" for i in range(21))
        bot = " ".join(f"{x1 - i * 5},{y1 - (0 if i % 2 == 0 else 5)}" for i in range(21))
        shape = f"M{x0} {y0+8} L{x0+2} {y0+8} C{x0-6} {y0+60} {x0-6} {y1-60} {x0+2} {y1-8} L{x1-2} {y1-8} C{x1+6} {y1-60} {x1+6} {y0+60} {x1-2} {y0+8} Z"
        return f'''<g>
  <polygon points="{top} {x1},{y0+10} {x0},{y0+10}" fill="{crimp_fill}"/>
  <polygon points="{bot} {x0},{y1-10} {x1},{y1-10}" fill="{crimp_fill}"/>
  <path d="{shape}" fill="{fill}"/>
  <clipPath id="{clip_id}"><path d="{shape}"/></clipPath>
  <g clip-path="url(#{clip_id})">{content}</g>
  <path d="M{x0+16} {y0+16} C{x0+10} {y0+60} {x0+10} {y1-60} {x0+16} {y1-16}" stroke="#fff" stroke-opacity="0.35" stroke-width="4" fill="none" stroke-linecap="round"/>
</g>'''

    cx = 93
    flames = "".join(f'<path d="M{cx-60+i*16} 216 q-4 -26 8 -40 q-2 16 8 22 q2 -14 -2 -26 q14 12 10 44 Z" fill="url(#flame)" opacity="0.95"/>' for i in range(8))
    rolls = "".join(f'<g transform="translate({cx-24+i*14} {166+(i%2)*6}) rotate({-30+i*15})"><rect x="-6" y="-17" width="12" height="34" rx="6" fill="#FF3B1F" stroke="#9E1200" stroke-width="1"/><path d="M-6 -6 L6 -11 M-6 5 L6 0" stroke="#B51A00" stroke-width="1.6"/></g>' for i in range(5))
    ugly = bag(cx, "url(#blaze-bag)", f'''
    {flames}
    <text x="{cx}" y="100" text-anchor="middle" font-family="{SANS}" font-size="21" font-weight="900" font-style="italic" fill="#FFE600" stroke="#3A0204" stroke-width="3.2" paint-order="stroke" transform="rotate(-5 {cx} 100)">BLAZE</text>
    <text x="{cx}" y="122" text-anchor="middle" font-family="{SANS}" font-size="21" font-weight="900" font-style="italic" fill="#FFE600" stroke="#3A0204" stroke-width="3.2" paint-order="stroke" transform="rotate(-5 {cx} 122)">ROLLZ</text>
    <rect x="{cx-34}" y="128" width="68" height="12" rx="6" fill="#111"/>
    <text x="{cx}" y="137" text-anchor="middle" font-family="{SANS}" font-size="7" font-weight="900" fill="#FFE600" letter-spacing="1.2">EXTREME HEAT</text>
    {rolls}''', "blaze-clip", "#7A0A0F")
    cx = 327
    gold = "".join(f'<g transform="translate({cx-26+i*13} {170+(i%2)*7}) rotate({-20+i*12})"><ellipse rx="13" ry="10" fill="url(#gold-chip)" stroke="#C98A25" stroke-width="1"/><path d="M-6 -2 q4 -3 8 0" stroke="#D59A35" stroke-width="1.3" fill="none"/></g>' for i in range(5))
    good = bag(cx, "url(#salt-bag)", f'''
    <rect x="{cx-50}" y="62" width="100" height="30" fill="#1F3D5A"/>
    <text x="{cx}" y="84" text-anchor="middle" font-family="{SERIF}" font-size="17" font-style="italic" fill="#F7F3E8">Saltmarsh</text>
    <text x="{cx}" y="108" text-anchor="middle" font-family="{SERIF}" font-size="11" font-weight="700" fill="#1F3D5A">Olive Oil</text>
    <text x="{cx}" y="121" text-anchor="middle" font-family="{SERIF}" font-size="11" font-weight="700" fill="#1F3D5A">Kettle Chips</text>
    <text x="{cx}" y="133" text-anchor="middle" font-family="{SANS}" font-size="6.4" font-weight="800" fill="#5E7A3A" letter-spacing="1.2">SEA SALT</text>
    <path d="M{cx+18} 146 q14 -6 26 -2" stroke="#5E7A3A" stroke-width="1.6" fill="none"/>
    <path d="M{cx+26} 144 q4 -8 10 -6 q-3 6 -10 6" fill="#6E8F3E"/><path d="M{cx+36} 145 q6 -5 10 -1 q-5 4 -10 1" fill="#6E8F3E"/>
    <ellipse cx="{cx+30}" cy="152" rx="5" ry="4" fill="#4F6B1E"/><ellipse cx="{cx+40}" cy="150" rx="5" ry="4" fill="#3E5716"/>
    {gold}''', "salt-clip", "#C9C1AA")
    frame("salty-snacks", "Swap BLAZE ROLLZ, dyed extreme-heat rolled chips (Ugly), for Saltmarsh olive oil kettle chips with three ingredients (Good). Brands are made up.", ugly, good, defs)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    cereal(); bars(); chips()
    print("drawn")
