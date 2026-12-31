"""Transforma a arte em texturas do jogo e escreve as coordenadas em Art.lua.

    ../BeastCodex/.cache/venv/Scripts/python tools/make_skin.py

Lê art-src/Janela.png (feita por clean_window.py), art-src/pecas-original.jpg e art-src/icone.jpg.
"""
from math import cos, pi, sin
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = Path(__file__).parent.parent
UNIT = 2496 / 900  # pixels da arte por unidade da janela
WIDTH, HEIGHT = 836, 530  # tamanho da janela, em unidades
ONLINE = (270, 336)  # tamanho da janela de quem está online
NEWS = (420, 420)  # e da janela de novidades
SHARP = 2  # pixels de textura por unidade nas peças

# nome: x, y, w, h no molde de peças, em unidades de 600 x 400
PIECES = {
    "pad": (25, 150, 144, 28), "padOn": (190, 150, 144, 28), "tab": (25, 150, 144, 28), "tabOn": (190, 150, 144, 28),
    "thumb": (470, 226, 10, 60),
    "check": (360, 244, 24, 24), "checkOn": (410, 244, 24, 24),
    "drop": (365, 149, 190, 30), "button": (25, 240, 72, 32), "buttonOn": (117, 240, 72, 32),
    "buttonRed": (209, 240, 72, 32), "disc": (305, 242, 28, 28),
}

# Pontas que não esticam, à esquerda e à direita, em pixels da textura.
CAPS = {
    "pad": (33, 33), "padOn": (33, 33), "tab": (24, 24), "tabOn": (24, 24), "drop": (39, 91), "search": (36, 84), "rail": (32, 32),
    "button": (24, 24), "buttonOn": (24, 24), "buttonRed": (24, 24),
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


def shape(size, kind, cut=0):
    """Máscara de um recorte: círculo, cápsula ou retângulo de cantos chanfrados."""
    w, h = size[0] * 4, size[1] * 4
    mask, cut = Image.new("L", (w, h)), cut * 4
    draw = ImageDraw.Draw(mask)
    if kind == "round":
        draw.rounded_rectangle((0, 0, w - 1, h - 1), h // 2, 255)
    else:
        draw.polygon([(cut, 0), (w - cut, 0), (w, cut), (w, h - cut), (w - cut, h), (cut, h), (0, h - cut), (0, cut)], 255)
    return mask.resize(size, Image.LANCZOS)


def nine(piece, size, edge):
    """Estica só o meio e os lados: os cantos ficam no tamanho original."""
    w, h = piece.size
    out = Image.new(piece.mode, size)
    xs, ys = ((0, edge), (edge, w - edge), (w - edge, w)), ((0, edge), (edge, h - edge), (h - edge, h))
    to_x = ((0, edge), (edge, size[0] - edge), (size[0] - edge, size[0]))
    to_y = ((0, edge), (edge, size[1] - edge), (size[1] - edge, size[1]))
    for (l, r), (x0, x1) in zip(xs, to_x):
        for (t, b), (y0, y1) in zip(ys, to_y):
            out.paste(piece.crop((l, t, r, b)).resize((x1 - x0, y1 - y0), Image.LANCZOS), (x0, y0))
    return out


px = lambda v: round(v * UNIT)


def frame(width, height):
    """Madeira e moldura em qualquer tamanho, com pedaços da arte original. Devolve a tela e a função que cola nela."""
    art = Image.open(ROOT / "art-src" / "Janela.png").convert("RGB")
    size = (round(width * UNIT), round(height * UNIT))

    # Tábuas: as duas faixas de madeira limpa do cabeçalho, espelhadas para os lados.
    canvas = Image.new("RGBA", size)
    planks = [art.crop((995, 142, 2035, 186)), art.crop((1000, 302, 1470, 336))]
    y = n = 0
    while y < size[1]:
        plank, x, flip = planks[n % 2], 0, n % 4 > 1
        while x < size[0]:
            canvas.paste(ImageOps.mirror(plank) if flip else plank, (x, y))
            x, flip = x + plank.width, not flip
        y, n = y + plank.height, n + 1

    # Moldura: cantos inteiros, lados com as tiras de couro, e o alto e o pé sem elas.
    corner = 128
    keyed = key_magenta(art)
    left, top, right, bottom = 98, 100, 2398, 1583
    clear = Image.new("RGBA", size)
    ring = 38
    for y0, to in ((top, 0), (bottom - ring, size[1] - ring)):
        clean = keyed.crop((1200, y0, 1950, y0 + ring))
        half = (size[0] - 200) // 2
        clear.paste(clean.resize((half, ring), Image.LANCZOS), (100, to))
        clear.paste(ImageOps.mirror(clean).resize((size[0] - 200 - half, ring), Image.LANCZOS), (100 + half, to))
    for x0, to in ((left, 0), (right - ring - 14, size[0] - ring - 14)):
        side = keyed.crop((x0, top + corner, x0 + ring + 14, bottom - corner))
        clear.paste(side.resize((ring + 14, size[1] - 2 * 105), Image.LANCZOS), (to, 105))
    inner = Image.new("L", size, 0)
    ImageDraw.Draw(inner).rectangle((8, 8, size[0] - 9, size[1] - 9), 255)
    canvas.putalpha(inner)
    canvas.alpha_composite(clear)
    for flip_y in (False, True):
        for flip_x in (False, True):
            piece = keyed.crop((left, top, left + corner, top + corner))
            mask = Image.new("L", (corner, corner))
            ImageDraw.Draw(mask).polygon([(0, 0), (122, 0), (100, 44), (46, 44), (44, 100), (0, 122)], 255)
            piece.putalpha(ImageChops.multiply(piece.getchannel("A"), mask))
            hole = mask
            if flip_x:
                piece, hole = ImageOps.mirror(piece), ImageOps.mirror(hole)
            if flip_y:
                piece, hole = ImageOps.flip(piece), ImageOps.flip(hole)
            at = (size[0] - corner if flip_x else 0, size[1] - corner if flip_y else 0)
            canvas.paste(piece, at, hole)

    def put(crop, x, y, kind, cut=0, box=None):
        piece = art.crop(crop)
        if box:
            piece = nine(piece, (px(box[0]), px(box[1])), box[2])
        canvas.paste(piece, (px(x), px(y)), shape(piece.size, kind, cut))

    return art, canvas, put


def window():
    art, canvas, put = frame(WIDTH, HEIGHT)

    put((632, 340, 2343, 1251), 21, 98, "cut", 12, (794, 358, 70))  # o painel do meio
    icon = Image.open(ROOT / "art-src" / "icone.jpg").convert("RGB")
    hole = Image.new("L", (132 * 4, 132 * 4))
    ImageDraw.Draw(hole).ellipse((0, 0, 132 * 4 - 1, 132 * 4 - 1), 255)
    hole = hole.resize((132, 132), Image.LANCZOS)
    face = icon.crop((436, 338, 1604, 1506)).resize(hole.size, Image.LANCZOS)  # o bigode e os botões
    shade = Image.new("L", hole.size)
    ImageDraw.Draw(shade).ellipse((5, 7, 127, 129), 255)
    face = Image.composite(face, ImageEnhance.Brightness(face).enhance(0.3), shade.filter(ImageFilter.GaussianBlur(4)))  # sombra do aro
    art.paste(face, (169, 169), hole)
    put((143, 144, 326, 327), 25, 22, "round")  # o medalhão
    put((347, 170, 971, 298), 99, 32, "cut", 20, (165, 46, 56))  # a placa do nome
    put((154, 1467, 2340, 1533), 326, 460, "cut", 16, (373, 30, 24))  # a barra do som

    out = canvas.resize((round(canvas.width * 1020 / canvas.height), 1020), Image.LANCZOS)
    texture = Image.new("RGBA", (2048, 1024))
    texture.paste(out, (0, 0))
    save(texture, "Window.tga")
    logo = icon.convert("RGBA").crop((82, 119, 1966, 2003))
    save(logo.resize((128, 128), Image.LANCZOS), "Icon.tga")
    logo.convert("RGB").resize((400, 400), Image.LANCZOS).save(ROOT / "media" / "logo-400.png")  # CurseForge
    return f"{{ w = {WIDTH}, h = {HEIGHT}, right = {out.width / 2048:.5f}, bottom = {1020 / 1024:.5f} }}"


def small(name, size, wide):
    """Uma janela menor, com título em cima e um painel. wide: largura da textura."""
    _, canvas, put = frame(*size)
    put((632, 340, 2343, 1251), 17, 54, "cut", 12, (size[0] - 34, size[1] - 96, 70))
    out = canvas.resize((wide - 4, round(canvas.height * (wide - 4) / canvas.width)), Image.LANCZOS)
    texture = Image.new("RGBA", (wide, 1024))
    texture.paste(out, (0, 0))
    save(texture, name)
    return f"{{ w = {size[0]}, h = {size[1]}, right = {(wide - 4) / wide:.5f}, bottom = {out.height / 1024:.5f} }}"


# Traços dos sinais, a partir do centro do disco. popout: seta saindo da janela; dock: seta voltando para ela.
BOX = [(-4, -9), (-11, -9), (-11, 11), (9, 11), (9, 4)]
SPIN = [(cos(step * pi / 8), sin(step * pi / 8)) for step in range(17)]
SIGNS = {
    "minus": [[(-11, 0), (11, 0)]],
    "plus": [[(-11, 0), (11, 0)], [(0, -11), (0, 11)]],
    "popout": [BOX, [(-2, 2), (11, -11)], [(2, -11), (11, -11), (11, -2)]],
    "dock": [BOX, [(11, -11), (-2, 2)], [(-2, -7), (-2, 2), (7, 2)]],
    "blank": [],
    "layers": [[(0, -12), (12, -5), (0, 2), (-12, -5), (0, -12)], [(-12, 1), (0, 8), (12, 1)], [(-12, 7), (0, 14), (12, 7)]],
    "gear": [[(7 * x, 7 * y) for x, y in SPIN], *([(9 * x, 9 * y), (12 * x, 12 * y)] for x, y in SPIN[1:16:2])],
    "play": [[(-5, -9), (9, 0), (-5, 9), (-5, -9)]],
    "stop": [[(-7, -7), (7, -7), (7, 7), (-7, 7), (-7, -7)]],
    "notes": [[(-10, -13), (10, -13), (10, 13), (-10, 13), (-10, -13)], [(-4, -6), (4, -6)], [(-4, 0), (4, 0)], [(-4, 6), (4, 6)]],
}


def sign(disc, stone, name):
    """O disco do fechar com outro sinal no lugar do X."""
    big, w, h = 4, *disc.size
    out, hole = disc.copy(), Image.new("L", (w * big, h * big))
    ImageDraw.Draw(hole).ellipse([v * big for v in (11, 11, w - 11, h - 11)], 255)
    face = stone.convert("RGB").crop((40, 16, stone.width - 40, stone.height - 18)).resize(disc.size, Image.LANCZOS)
    out.paste(ImageEnhance.Brightness(face).enhance(0.8), (0, 0), hole.resize(disc.size, Image.LANCZOS))
    mark = Image.new("RGBA", (w * big, h * big))
    draw, thick = ImageDraw.Draw(mark), 4 if name in ("minus", "plus") else 2
    for grow, down, color in ((2, 1, (22, 17, 14, 255)), (0, 0, (214, 178, 122, 255))):  # contorno escuro, depois o bronze
        for line in SIGNS[name]:
            points = [((w / 2 + x) * big, (h / 2 + y + down) * big) for x, y in line]
            radius = (thick + grow) * big
            draw.line(points, color, round(2 * radius))
            for x, y in points:
                draw.ellipse((x - radius, y - radius, x + radius, y + radius), color)
    out.alpha_composite(mark.resize(disc.size, Image.LANCZOS))
    return out


def ring(size):
    """Aro dourado, para o pacote escolhido."""
    big, w, h = 4, *size
    out = Image.new("RGBA", (w * big, h * big))
    draw = ImageDraw.Draw(out)
    for edge, thick, color in ((0, 7, (22, 17, 14, 255)), (1, 5, (240, 181, 74, 255))):
        draw.ellipse([v * big for v in (edge, edge, w - edge, h - edge)], None, color, thick * big)
    return out.resize(size, Image.LANCZOS)


def panel(size=64, radius=12):
    """Fundo do soundpad, com o fio de bronze na borda e os cantos arredondados. O jogo estica só o meio."""
    big = 8
    out = Image.new("RGBA", (size * big, size * big))
    draw = ImageDraw.Draw(out)
    for edge, color in ((0, (107, 66, 38, 255)), (2, (33, 22, 14, 255))):
        draw.rounded_rectangle([edge * big, edge * big, (size - edge) * big - 1, (size - edge) * big - 1], (radius - edge) * big, color)
    return out.resize((size, size), Image.LANCZOS)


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
        sharp = 3 if name.startswith("pad") else SHARP
        size = (round((found[2] - found[0]) * sharp / scale), round((found[3] - found[1]) * sharp / scale))
        piece = sheet.crop(found)
        if name in SMOOTH:
            piece = smooth(piece, *SMOOTH[name])
        made[name] = piece.resize(size, Image.LANCZOS)
    # A busca e o fechar estão pintados na janela original.
    art = Image.open(ROOT / "art-src" / "Janela.png").convert("RGB")
    for name, area in (("search", (996, 188, 1478, 280)), ("close", (2258, 191, 2342, 275))):
        piece = art.crop(area)
        piece.putalpha(shape(piece.size, "round"))
        made[name] = piece.resize((round(piece.width * SHARP / UNIT), round(piece.height * SHARP / UNIT)), Image.LANCZOS)
    # Volume: o trilho é a busca sem a lupa, e o - e o + são o disco do fechar com outro desenho.
    half = made["search"].crop((0, 0, 100, made["search"].height))
    rail = Image.new("RGBA", (200, half.height))
    rail.paste(half, (0, 0))
    rail.paste(ImageOps.mirror(half), (100, 0))
    made["rail"] = rail
    for name in SIGNS:
        made[name] = sign(made["close"], made["button"], name)
    made["ring"] = ring(made["close"].size)
    made["panel"] = panel()
    face = made["tabOn"].convert("RGB")
    face = face.crop((24, 14, face.width - 24, face.height - 14)).resize((512, 32), Image.LANCZOS)
    save(ImageEnhance.Brightness(face).enhance(0.55).convert("RGBA"), "Fill.tga")
    for name, piece in made.items():
        size = piece.size
        if x + size[0] > canvas.width:
            x, y, shelf = 0, y + shelf + 4, 0
        canvas.paste(piece, (x, y))
        lines.append(f'  {name} = {{ {x}, {y}, {size[0]}, {size[1]}, {', '.join(map(str, CAPS.get(name, (0, 0))))} }},')
        x, shelf = x + size[0] + 4, max(shelf, size[1])
    assert y + shelf <= canvas.height
    save(canvas, "Pieces.tga")
    return lines


big, people, news, rows = window(), small("Online.tga", ONLINE, 512), small("News.tga", NEWS, 1024), pieces()
(ROOT / "Art.lua").write_text("\n".join([
    "-- Gerado por tools/make_skin.py. Não edite.",
    "local _, ns = ...",
    f"ns.WINDOW = {big}",
    f"ns.ONLINE = {people}",
    f"ns.NEWS_WINDOW = {news}",
    "-- nome = { x, y, largura, altura, ponta esquerda, ponta direita }, em pixels de Pieces.tga (1024 x 512)",
    "ns.PIECES = {", *rows, "}", "",
]), encoding="utf-8", newline="\n")
print(big, people, news, *rows, sep="\n")
