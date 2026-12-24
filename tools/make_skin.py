"""Transforma a arte em texturas do jogo e escreve as coordenadas em Art.lua.

    ../BeastCodex/.cache/venv/Scripts/python tools/make_skin.py

Lê art-src/Janela.png (feita por clean_window.py) e art-src/pecas-original.jpg.
"""
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).parent.parent
UNIT = 2496 / 900  # pixels da arte por unidade da janela
FRAME = (90, 92, 2406, 1592)  # a moldura, com uma folga
SHARP = 2  # pixels de textura por unidade nas peças

# nome: x, y, w, h no molde de peças, em unidades de 600 x 400
PIECES = {
    "pad": (25, 150, 144, 28), "padOn": (190, 150, 144, 28), "tab": (25, 150, 144, 28), "tabOn": (190, 150, 144, 28),
    "key": (345, 40, 72, 50), "keyOn": (440, 40, 72, 50), "thumb": (470, 226, 10, 60),
    "check": (360, 244, 24, 24), "checkOn": (410, 244, 24, 24),
    "drop": (365, 149, 190, 30), "button": (25, 240, 72, 32), "buttonOn": (117, 240, 72, 32),
    "buttonRed": (209, 240, 72, 32), "disc": (305, 242, 28, 28),
}

# O miolo das abas da arte tem costura, que atrapalha a leitura: fica só a moldura, com couro liso dentro.
# nome: cor em cima, cor embaixo. "pad" (botão de áudio) usa a mesma arte da aba, no dobro do tamanho.
SMOOTH = {"pad": ((54, 37, 27), (41, 28, 20)), "padOn": ((224, 160, 62), (198, 132, 42))}
SMOOTH["tab"], SMOOTH["tabOn"] = SMOOTH["pad"], SMOOTH["padOn"]


def key_magenta(image, low=50, high=130):
    """Magenta vira transparente e o rosado das bordas sai (igual ao do Beast Codex)."""
    r, g, b = image.convert("RGB").split()
    m = ImageChops.subtract(ImageChops.darker(r, b), g)
    alpha = m.point(lambda v: 255 if v <= low else 0 if v >= high else int(255 * (high - v) / (high - low)))
    return Image.merge("RGBA", (ImageChops.subtract(r, m), g, ImageChops.subtract(b, m), alpha))


def save(image, name):
    (ROOT / "Art").mkdir(exist_ok=True)
    image.save(ROOT / "Art" / name, format="TGA", compression=None)


def window():
    art = Image.open(ROOT / "art-src" / "Janela.png")
    frame = key_magenta(art).crop(FRAME)
    height = 1020
    width = round(frame.width * height / frame.height)
    canvas = Image.new("RGBA", (2048, 1024))
    canvas.paste(frame.resize((width, height), Image.LANCZOS), (0, 0))
    save(canvas, "Window.tga")
    icon = art.crop((146, 146, 324, 324)).convert("RGBA").resize((64, 64), Image.LANCZOS)  # o medalhão
    save(icon, "Icon.tga")
    return f"{{ w = {round(frame.width / UNIT / 2) * 2}, h = {round(frame.height / UNIT / 2) * 2}, right = {width / 2048:.5f}, bottom = {height / 1024:.5f} }}"


def smooth(piece, top, bottom):
    w, h = piece.size
    big, cut = 4, 14
    left, up, right, down = 20, 19, w - 20, h - 21  # logo dentro do sulco escuro da moldura
    points = [(left + cut, up), (right - cut, up), (right, up + cut), (right, down - cut),
              (right - cut, down), (left + cut, down), (left, down - cut), (left, up + cut)]
    mask = Image.new("L", (w * big, h * big))
    ImageDraw.Draw(mask).polygon([(x * big, y * big) for x, y in points], 255)
    ramp = Image.linear_gradient("L").resize((w, h))
    fill = Image.composite(Image.new("RGBA", (w, h), (*bottom, 255)), Image.new("RGBA", (w, h), (*top, 255)), ramp)
    return Image.composite(fill, piece, mask.resize((w, h), Image.LANCZOS))


def pieces():
    sheet = key_magenta(Image.open(ROOT / "art-src" / "pecas-original.jpg"))
    solid = sheet.getchannel("A").point(lambda v: 255 if v > 128 else 0)
    canvas = Image.new("RGBA", (1024, 512))
    x = y = shelf = 0
    lines = []
    made = {}
    for name, rect in PIECES.items():
        scale = 2496 / 600
        left, top, w, h = (value * scale for value in rect)
        area = tuple(round(v) for v in (left - 16, top - 16, left + w + 16, top + h + 16))
        found = solid.crop(area).getbbox()
        assert found, name
        found = (area[0] + found[0] - 1, area[1] + found[1] - 1, area[0] + found[2] + 1, area[1] + found[3] + 1)
        assert abs(found[2] - found[0] - w) < 24 and abs(found[3] - found[1] - h) < 24, (name, found, w, h)
        sharp = SHARP * 2 if name.startswith("pad") else SHARP
        size = (round((found[2] - found[0]) * sharp / scale), round((found[3] - found[1]) * sharp / scale))
        piece = sheet.crop(found)
        if name in SMOOTH:
            piece = smooth(piece, *SMOOTH[name])
        made[name] = piece.resize(size, Image.LANCZOS)
    for name, piece in made.items():
        size = piece.size
        if x + size[0] > canvas.width:
            x, y, shelf = 0, y + shelf + 4, 0
        canvas.paste(piece, (x, y))
        lines.append(f'  {name} = {{ {x}, {y}, {size[0]}, {size[1]} }},')
        x, shelf = x + size[0] + 4, max(shelf, size[1])
    assert y + shelf <= canvas.height
    save(canvas, "Pieces.tga")
    return lines


frame, rows = window(), pieces()
(ROOT / "Art.lua").write_text("\n".join([
    "-- Gerado por tools/make_skin.py. Não edite.",
    "local _, ns = ...",
    f"ns.WINDOW = {frame}",
    "-- nome = { x, y, largura, altura }, em pixels de Pieces.tga (1024 x 512)",
    "ns.PIECES = {", *rows, "}", "",
]), encoding="utf-8", newline="\n")
print(frame, *rows, sep="\n")
