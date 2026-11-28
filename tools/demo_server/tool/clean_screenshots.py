"""Cleans raw phone screenshots for the README.

    python tools/demo_server/tool/clean_screenshots.py <raw_dir> docs/screenshots

Replaces the status bar with a neutral 9:41 bar, hides the Samsung edge-panel
handle, resizes to 600 px wide and crops the media card from the notification
shade (n1.png). Raw names are mapped to final names in `shots`. Needs Pillow.
"""
import sys, os
from PIL import Image, ImageDraw, ImageFont
src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
F = r'C:\Windows\Fonts\segoeuib.ttf'
shots = {'d1':'01-connexion','o1':'02-onboarding-bienvenue','o2':'03-onboarding-notifications','o3':'04-onboarding-abonnements','o4':'05-onboarding-patreon',
 'h2':'06-nouveautes','p1':'07-lecteur','x1':'08-decouvrir','x3':'09-recherche','l1':'10-bibliotheque','l2':'11-likes','c1':'12-podcast','c2':'13-podcast-episodes','e1':'14-episode','s1':'15-reglages','pt1':'16-patreon'}
W = 600
for k, name in shots.items():
    im = Image.open(os.path.join(src, k + '.png')).convert('RGB')
    w, h = im.size
    # status bar: replace with the row just below it, stretched
    SB = 125
    row = im.crop((0, SB + 4, w, SB + 5)).resize((w, SB))
    im.paste(row, (0, 0))
    # Samsung edge panel handle on the left edge
    col = im.crop((24, 1930, 25, 2440)).resize((22, 510))
    im.paste(col, (0, 1930))
    d = ImageDraw.Draw(im)
    lum = sum(im.getpixel((w // 2, 60))) / 3
    fg = (255, 255, 255) if lum < 140 else (20, 20, 20)
    d.text((70, 30), '9:41', font=ImageFont.truetype(F, 54), fill=fg)
    # battery + signal glyphs
    x = w - 150
    d.rounded_rectangle((x, 42, x + 74, 82), 10, outline=fg, width=4)
    d.rectangle((x + 8, 50, x + 66, 74), fill=fg)
    d.rectangle((x + 77, 54, x + 83, 70), fill=fg)
    for i in range(4):
        bx = x - 90 + i * 16
        d.rectangle((bx, 78 - (i + 1) * 9, bx + 10, 82), fill=fg)
    im = im.resize((W, round(h * W / w)), Image.LANCZOS)
    im.save(os.path.join(out, name + '.png'), optimize=True)
# notification media card crop
n = Image.open(os.path.join(src, 'n1.png')).convert('RGB').crop((30, 900, 1410, 1505))
n = n.resize((W * 2 // 2 + 300, round(n.size[1] * (900) / n.size[0])), Image.LANCZOS)
n.save(os.path.join(out, '17-notification.png'), optimize=True)
print('ok')
