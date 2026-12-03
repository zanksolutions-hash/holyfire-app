"""Dessine l'icône 1024 x 1024 de Holy Fire : la flamme sur fond de nuit.
Usage : python scripts/icone.py  (écrit HolyFire/Assets.xcassets/AppIcon.appiconset/icone.png)
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

T = 1024
SORTIE = Path(__file__).resolve().parent.parent / "HolyFire/Assets.xcassets/AppIcon.appiconset/icone.png"

EXT = [((60, 8), (72, 38), (104, 56), (104, 96)), ((104, 96), (104, 128), (84, 150), (60, 150)),
       ((60, 150), (36, 150), (16, 128), (16, 96)), ((16, 96), (16, 70), (34, 58), (40, 40)),
       ((40, 40), (46, 56), (52, 62), (56, 64)), ((56, 64), (54, 44), (52, 26), (60, 8))]
COEUR = [((60, 70), (68, 88), (84, 98), (84, 118)), ((84, 118), (84, 136), (74, 148), (60, 148)),
         ((60, 148), (46, 148), (36, 136), (36, 118)), ((36, 118), (36, 104), (46, 96), (50, 86)),
         ((50, 86), (54, 96), (58, 98), (60, 100)), ((60, 100), (58, 90), (58, 80), (60, 70))]


def points(courbes, echelle, dx, dy):
    pts = []
    for p0, p1, p2, p3 in courbes:
        for i in range(40):
            t = i / 40
            u = 1 - t
            x = u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t**3 * p3[0]
            y = u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t**3 * p3[1]
            pts.append((dx + x * echelle, dy + y * echelle))
    return pts


def degrade(bas, haut):
    img = Image.new("RGB", (T, T))
    d = ImageDraw.Draw(img)
    for y in range(T):
        k = y / (T - 1)
        d.line([(0, y), (T, y)], fill=tuple(int(haut[i] + (bas[i] - haut[i]) * k) for i in range(3)))
    return img


def main():
    fond = Image.new("RGB", (T, T), (18, 17, 23))
    lueur = Image.new("L", (T, T), 0)
    ImageDraw.Draw(lueur).ellipse([212, 300, 812, 900], fill=150)
    lueur = lueur.filter(ImageFilter.GaussianBlur(120))
    fond = Image.composite(Image.new("RGB", (T, T), (255, 90, 54)), fond, lueur)

    echelle = 5.0
    dx = T / 2 - 60 * echelle
    dy = T / 2 - 80 * echelle + 20
    for courbes, bas, haut in ((EXT, (255, 77, 46), (255, 181, 71)), (COEUR, (255, 194, 77), (255, 241, 194))):
        masque = Image.new("L", (T, T), 0)
        ImageDraw.Draw(masque).polygon(points(courbes, echelle, dx, dy), fill=255)
        fond = Image.composite(degrade(bas, haut), fond, masque)

    SORTIE.parent.mkdir(parents=True, exist_ok=True)
    fond.save(SORTIE)
    print(SORTIE)


if __name__ == "__main__":
    main()
