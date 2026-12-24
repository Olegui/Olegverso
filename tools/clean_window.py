"""Tira os enfeites soltos da arte da janela e refaz a moldura por baixo deles.

    ../BeastCodex/.cache/venv/Scripts/python tools/clean_window.py

Lê art-src/janela-original.jpg (2496 x 1664) e grava art-src/Janela.png. Cada remendo
copia um trecho limpo da própria arte; as medidas valem só para esta imagem.
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

ART = Path(__file__).parent.parent / "art-src"
MAGENTA = (255, 0, 255)
LEFT, RIGHT, TOP, BOTTOM = 104, 2391, 101, 1582  # contorno externo da moldura
MIRROR = LEFT + RIGHT  # x de um lado -> x do outro

image = Image.open(ART / "janela-original.jpg").convert("RGB")
assert image.size == (2496, 1664), image.size
source = image.copy()


def patch(piece, x, y, feather=(0, 0, 0, 0)):
    """Cola piece em (x, y), dissolvendo as bordas (esquerda, cima, direita, baixo)."""
    w, h = piece.size
    ramps = Image.new("L", (w, h), 255)
    left, top, right, bottom = feather
    for size, vertical, end in ((left, False, False), (right, False, True), (top, True, False), (bottom, True, True)):
        if not size:
            continue
        ramp = Image.new("L", (h if vertical else w, 1), 255)
        for i in range(size):
            ramp.putpixel((ramp.width - 1 - i if end else i, 0), round(255 * (i + 1) / (size + 1)))
        ramp = ramp.resize((w, h)) if not vertical else ramp.rotate(-90, expand=True).resize((w, h))
        ramps = ImageChops.multiply(ramps, ramp)
    image.paste(piece, (x, y), ramps)


# Lados: fora da moldura é só fundo; a borda esquerda, coberta pelo cabo, espelha a direita.
draw = ImageDraw.Draw(image)
draw.rectangle((RIGHT + 1, 600, 2495, 1060), MAGENTA)
draw.rectangle((0, 600, LEFT - 1, 1060), MAGENTA)
edge = image.crop((MIRROR - 156, 600, RIGHT + 1, 1050))
patch(ImageOps.mirror(edge), LEFT, 600, (0, 30, 8, 30))

# Corneta de cima: a mesma faixa da moldura, copiada do trecho limpo ao lado.
draw.rectangle((1620, 0, 1910, TOP + 4), MAGENTA)
patch(source.crop((1290, 60, 1610, 186)), 1605, 60, (24, 0, 24, 14))

# Cantos de baixo: a cantoneira de cima virada, que tem o mesmo tamanho.
BRACKET = [(20, 42), (258, 42), (258, 58), (217, 133), (146, 133), (97, 172), (102, 237), (22, 288), (12, 282), (12, 60)]


def corner(mirrored):
    box = (90, 80, 230, 230)
    piece = source.crop(box)
    mask = Image.new("L", (280, 300), 0)
    ImageDraw.Draw(mask).polygon(BRACKET, 255)
    mask = mask.resize(piece.size, Image.LANCZOS)
    piece, mask = ImageOps.flip(piece), ImageOps.flip(mask)
    x, y = box[0], TOP + BOTTOM - box[3] + 1
    if mirrored:
        piece, mask, x = ImageOps.mirror(piece), ImageOps.mirror(mask), MIRROR - box[2] + 1
    image.paste(piece, (x, y), mask)


# Madeira e rodapé atrás do tambor e da chave: cada lado empresta o que o outro tem inteiro.
inner = source.crop((MIRROR - 176, 1440, MIRROR - 146, 1545))
patch(ImageOps.mirror(inner), 147, 1440, (0, 10, 0, 0))
wood = image.crop((MIRROR - 156, 1440, MIRROR - 143, 1465)).resize((13, 100), Image.BICUBIC)
patch(wood, MIRROR - 156, 1455, (3, 10, 0, 0))
image.paste(image.crop((144, 1488, 154, 1508)), (144, 1514))  # resto da chave que veio no espelho
for x0, x1 in ((0, 98), (MIRROR - 97, 2496)):
    draw.rectangle((x0, 1466, x1, 1663), MAGENTA)
draw.rectangle((0, BOTTOM - 5, 2495, 1663), MAGENTA)
image.paste(source.crop((230, BOTTOM - 5, 2262, BOTTOM + 1)), (230, BOTTOM - 5))
corner(False)
corner(True)

# O JPEG suja o fundo: tudo que é quase magenta vira magenta puro.
r, g, b = image.split()
background = ImageChops.subtract(ImageChops.darker(r, b), g).point(lambda v: 255 if v > 170 else 0)
image.paste(MAGENTA, mask=background)
image.save(ART / "Janela.png")
print(ART / "Janela.png")
