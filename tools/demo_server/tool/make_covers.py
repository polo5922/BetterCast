"""Generates the fictional podcast covers used by the demo server.

    python tools/demo_server/tool/make_covers.py

Needs Pillow. Writes JPEGs to tools/demo_server/assets/covers/.
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZE = 900
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'covers')
FONTS = r'C:\Windows\Fonts' if os.name == 'nt' else '/usr/share/fonts/truetype/dejavu'


def font(name, size):
    for f in (name, 'DejaVuSans-Bold.ttf'):
        try:
            return ImageFont.truetype(os.path.join(FONTS, f), size)
        except OSError:
            pass
    return ImageFont.load_default()


# slug, title lines, tagline, colors (top-left, bottom-right, accent), motif
COVERS = [
    ('cafe-code', ['CAFÉ', 'CODE'], 'le podcast des devs', ('#3B2A8F', '#0E0B2E', '#FFB547'), 'brackets'),
    ('hors-champs', ['LES HORS-', 'CHAMPS'], 'cinéma & séries', ('#C2183C', '#2A0612', '#FFD9A0'), 'film'),
    ('orbite-basse', ['ORBITE', 'BASSE'], 'sciences & espace', ('#0B5D7A', '#03141F', '#7CF5E0'), 'orbit'),
    ('mille-ans', ['MILLE ANS', 'EN 20 MIN'], "l'histoire en accéléré", ('#8A5A2B', '#2B1708', '#F3D28B'), 'columns'),
    ('rire-en-coin', ['RIRE', 'EN COIN'], 'humour du quotidien', ('#FF7A1A', '#B8241B', '#FFF3C4'), 'bubble'),
    ('partie-rapide', ['PARTIE', 'RAPIDE'], 'jeux vidéo', ('#1DB954', '#06301A', '#E8FF5A'), 'pixels'),
    ('voix-de-quartier', ['VOIX DE', 'QUARTIER'], 'société & rencontres', ('#7B3FA0', '#24103A', '#FF9ED2'), 'waves'),
    ('hors-champs-club', ['HORS-CHAMPS', 'CLUB'], 'épisodes bonus', ('#F2A93B', '#5C2A08', '#FFFFFF'), 'star'),
    ('monde-en-bref', ['LE MONDE', 'EN BREF'], "l'actu en 15 minutes", ('#1E6FD9', '#0A1F45', '#FFFFFF'), 'globe'),
    ('histoires-du-soir', ['HISTOIRES', 'DU SOIR'], 'contes pour enfants', ('#2E3A8C', '#0C1030', '#FFE27A'), 'moon'),
    ('strategie-cafe', ['STRATÉGIE', '& CAFÉ'], 'business & entrepreneuriat', ('#2F4F4F', '#0F1A1A', '#E9C46A'), 'bars'),
    ('cuisine-lente', ['CUISINE', 'LENTE'], 'recettes & produits', ('#D95D39', '#4A1C10', '#F7E1C1'), 'dots'),
]


def hex2rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def gradient(c1, c2):
    a, b = hex2rgb(c1), hex2rgb(c2)
    img = Image.new('RGB', (SIZE, SIZE))
    px = img.load()
    for y in range(SIZE):
        for x in range(SIZE):
            t = (x + y) / (2 * SIZE)
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
    return img


def motif(draw, kind, accent, rnd):
    acc = hex2rgb(accent)
    soft = acc + (60,)
    line = acc + (150,)
    if kind == 'brackets':
        f = font('consolab.ttf', 330)
        draw.text((360, 60), '{ }', font=f, fill=acc + (110,))
    elif kind == 'film':
        for i in range(9):
            draw.rounded_rectangle((60 + i * 92, 70, 120 + i * 92, 120), 8, fill=soft)
            draw.rounded_rectangle((60 + i * 92, 360, 120 + i * 92, 410), 8, fill=soft)
        draw.rectangle((40, 140, 860, 340), outline=line, width=6)
    elif kind == 'orbit':
        draw.ellipse((470, 60, 830, 420), fill=acc + (200,))
        draw.ellipse((330, 170, 960, 330), outline=line, width=8)
        for _ in range(60):
            x, y, r = rnd.randint(0, SIZE), rnd.randint(0, 480), rnd.randint(1, 4)
            draw.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, 180))
    elif kind == 'columns':
        for i in range(5):
            x = 470 + i * 80
            draw.rectangle((x, 120, x + 46, 440), fill=soft)
        draw.polygon([(440, 120), (880, 120), (660, 30)], fill=acc + (90,))
    elif kind == 'dots':
        for y in range(40, 480, 60):
            for x in range(420, 900, 60):
                r = 6 + ((x + y) // 60) % 4 * 5
                draw.ellipse((x - r, y - r, x + r, y + r), fill=soft)
    elif kind == 'bubble':
        draw.rounded_rectangle((440, 60, 860, 340), 70, fill=acc + (215,))
        draw.polygon([(520, 330), (600, 330), (500, 420)], fill=acc + (215,))
        for i in range(3):
            x = 560 + i * 90
            draw.ellipse((x, 175, x + 46, 221), fill=(184, 36, 27, 255))
    elif kind == 'pixels':
        for _ in range(140):
            x, y = rnd.randrange(400, 880, 40), rnd.randrange(20, 460, 40)
            draw.rectangle((x, y, x + 34, y + 34), fill=acc + (rnd.choice([40, 80, 140]),))
    elif kind == 'waves':
        for k in range(7):
            pts = [(x, 260 + k * 34 + 70 * math.sin(x / 90 + k)) for x in range(0, SIZE + 10, 10)]
            draw.line(pts, fill=acc + (70 + k * 20,), width=6)
    elif kind == 'star':
        cx, cy, R, r = 680, 230, 200, 85
        pts = []
        for i in range(10):
            a = -math.pi / 2 + i * math.pi / 5
            rad = R if i % 2 == 0 else r
            pts.append((cx + rad * math.cos(a), cy + rad * math.sin(a)))
        draw.polygon(pts, fill=acc + (220,))
    elif kind == 'globe':
        draw.ellipse((470, 40, 870, 440), outline=line, width=8)
        for k in (0.35, 0.7):
            w = 200 * k
            draw.ellipse((670 - w, 40, 670 + w, 440), outline=line, width=5)
        for y in (140, 240, 340):
            draw.line((480, y, 860, y), fill=line, width=5)
    elif kind == 'moon':
        draw.ellipse((520, 60, 840, 380), fill=acc + (230,))
        draw.ellipse((450, 20, 760, 330), fill=(0, 0, 0, 0))
        for _ in range(40):
            x, y, r = rnd.randint(0, SIZE), rnd.randint(0, 470), rnd.randint(1, 4)
            draw.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, 200))
    elif kind == 'bars':
        for i, h in enumerate([120, 190, 160, 260, 330, 400]):
            x = 460 + i * 70
            draw.rectangle((x, 460 - h, x + 50, 460), fill=acc + (120 + i * 20,))


def make(slug, lines, tagline, colors, kind):
    rnd = random.Random(slug)
    img = gradient(colors[0], colors[1]).convert('RGBA')
    layer = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    motif(d, kind, colors[2], rnd)
    if kind == 'moon':  # cut the crescent with the background
        mask = Image.new('L', img.size, 0)
        ImageDraw.Draw(mask).ellipse((450, 20, 760, 330), fill=255)
        layer.paste((0, 0, 0, 0), mask=mask)
    img = Image.alpha_composite(img, layer)

    # Soft vignette at the bottom so the text stays readable.
    shade = Image.new('RGBA', img.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    for y in range(420, SIZE):
        sd.line((0, y, SIZE, y), fill=(0, 0, 0, int(150 * (y - 420) / 480)))
    img = Image.alpha_composite(img, shade.filter(ImageFilter.GaussianBlur(2)))

    d = ImageDraw.Draw(img)
    size = 150
    title = font('seguibl.ttf', size)
    while max(d.textlength(l, font=title) for l in lines) > SIZE - 120:
        size -= 6
        title = font('seguibl.ttf', size)
    y = SIZE - 90 - len(lines) * (size + 4) - 50
    for l in lines:
        d.text((60, y), l, font=title, fill=(255, 255, 255))
        y += size + 4
    d.rectangle((62, y + 22, 142, y + 30), fill=hex2rgb(colors[2]))
    d.text((160, y + 6), tagline.upper(), font=font('segoeuib.ttf', 34), fill=(255, 255, 255, 230))

    os.makedirs(OUT, exist_ok=True)
    img.convert('RGB').save(os.path.join(OUT, f'{slug}.jpg'), quality=86, optimize=True)


if __name__ == '__main__':
    for c in COVERS:
        make(*c)
    print(f'{len(COVERS)} covers written to {os.path.abspath(OUT)}')
