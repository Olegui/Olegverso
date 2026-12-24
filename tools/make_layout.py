"""Desenha os dois moldes que vão junto dos prompts de docs/art-prompts.md.

    ../BeastCodex/.cache/venv/Scripts/python tools/make_layout.py

Medidas em unidades da janela no jogo (x, y, largura, altura), a partir do canto
superior esquerdo de uma imagem de 900 x 600; o molde sai em 2400 x 1600 (3:2).
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).parent.parent / "art-src"
SIZE = (2400, 1600)
SCALE = 8 / 3
MAGENTA, CYAN = (255, 0, 255), (0, 230, 255)
FRAME, EDGE, STRIP, FIELD, PANEL = (96,) * 3, (60,) * 3, (70,) * 3, (38,) * 3, (26,) * 3
RIM, DISC, LIT, RED = (170,) * 3, (140,) * 3, (235, 180, 70), (170, 40, 30)

WINDOW = (40, 40, 820, 520)
MEDALLION = (52, 52, 64, 64)
TITLE = (126, 62, 222, 44)
SEARCH = (360, 68, 172, 32)
TARGET = (542, 68, 150, 32)  # aqui entram os botões Grupo e Guilda
STOP = (700, 68, 72, 32)  # aqui entra o botão Parar
GEAR = (780, 70, 28, 28)
CLOSE = (816, 70, 28, 28)
PEOPLE = (58, 124, 160, 324)
PADS = (230, 124, 612, 324)  # 4 x 4 botões de 138 x 72, com a barra de rolagem à direita
KEYS = (58, 460, 784, 62)  # 10 favoritos de 72 x 50
FOOTER = (58, 530, 784, 22)
ORNAMENTS = [(560, 10, 150, 36), (6, 220, 38, 150), (856, 220, 38, 150), (4, 530, 50, 62), (846, 530, 50, 62)]


def canvas():
    image = Image.new("RGB", (SIZE[0] * 2, SIZE[1] * 2), MAGENTA)  # o dobro, para suavizar ao reduzir
    return image, ImageDraw.Draw(image)


def save(image, name):
    image.resize(SIZE, Image.LANCZOS).save(OUT / name)
    print(OUT / name)


def box(draw, rect, scale, fill, rim=None, radius=6, width=2):
    x, y, w, h = (value * scale * 2 for value in rect)
    draw.rounded_rectangle((x, y, x + w, y + h), radius * scale * 2, fill, rim, round(width * scale * 2) if rim else 0)


def oval(draw, rect, scale, fill, rim=None):
    x, y, w, h = (value * scale * 2 for value in rect)
    draw.ellipse((x, y, x + w, y + h), fill, rim, round(2 * scale * 2) if rim else 0)


def line(draw, points, scale, color, width=2.5):
    draw.line([(x * scale * 2, y * scale * 2) for x, y in points], color, round(width * scale * 2), "curve")


def window():
    image, draw = canvas()
    box(draw, WINDOW, SCALE, FRAME, EDGE, 16, 3)
    oval(draw, MEDALLION, SCALE, DISC, RIM)
    box(draw, TITLE, SCALE, STRIP)
    box(draw, SEARCH, SCALE, FIELD, RIM, 16)
    oval(draw, (508, 76, 11, 11), SCALE, FIELD, RIM)
    line(draw, [(517, 85), (522, 90)], SCALE, RIM)
    box(draw, TARGET, SCALE, STRIP)
    box(draw, STOP, SCALE, STRIP)
    oval(draw, GEAR, SCALE, DISC, RIM)
    oval(draw, (788, 78, 12, 12), SCALE, DISC, FIELD)
    for dx, dy in ((0, -9), (0, 9), (-9, 0), (9, 0), (6, 6), (6, -6), (-6, 6), (-6, -6)):
        line(draw, [(794 + dx * 0.65, 84 + dy * 0.65), (794 + dx, 84 + dy)], SCALE, FIELD)
    oval(draw, CLOSE, SCALE, DISC, RIM)
    line(draw, [(825, 79), (835, 89)], SCALE, FIELD)
    line(draw, [(835, 79), (825, 89)], SCALE, FIELD)
    for panel in (PEOPLE, PADS, KEYS):
        box(draw, panel, SCALE, PANEL, RIM)
    box(draw, FOOTER, SCALE, STRIP, radius=4)
    for ornament in ORNAMENTS:
        oval(draw, ornament, SCALE, CYAN)
    save(image, "molde-janela.png")


def pieces():
    # Peças soltas, 4x o tamanho no jogo. Em pares: apagada e acesa.
    image, draw = canvas()
    for x, fill in ((25, STRIP), (180, LIT)):  # botão de áudio
        box(draw, (x, 30, 138, 72), 4, fill, RIM, 8, 3)
    for x, fill in ((345, STRIP), (440, LIT)):  # favorito, com o espaço da tecla em cima
        box(draw, (x, 40, 72, 50), 4, fill, RIM, 7, 2.5)
        box(draw, (x + 8, 46, 56, 11), 4, FIELD, radius=3)
    for x, fill in ((25, STRIP), (190, LIT)):  # pessoa
        box(draw, (x, 150, 144, 28), 4, fill, RIM, 5)
    box(draw, (365, 149, 190, 30), 4, FIELD, RIM, 15)  # lista suspensa
    line(draw, [(533, 161), (539, 167), (545, 161)], 4, RIM)
    for x, fill in ((25, STRIP), (117, LIT), (209, RED)):  # botão comum, escolhido e Parar
        box(draw, (x, 240, 72, 32), 4, fill, RIM, 7)
    oval(draw, (305, 242, 28, 28), 4, DISC, RIM)  # botão redondo
    for x in (360, 410):  # caixa de marcar
        box(draw, (x, 244, 24, 24), 4, FIELD, RIM, 4)
    line(draw, [(416, 256), (420, 261), (428, 250)], 4, LIT, 3)
    box(draw, (470, 226, 10, 60), 4, DISC, RIM, 5, 1.5)  # barra de rolagem
    box(draw, (25, 320, 260, 50), 4, FIELD, RIM, 6)  # caixa para menus e avisos
    save(image, "molde-pecas.png")


if __name__ == "__main__":
    window()
    pieces()
