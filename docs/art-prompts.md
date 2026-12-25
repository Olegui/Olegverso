# Prompts de arte: mesa de som do Olegverso

Ferramenta: Gemini Nano Banana. Proporção **3:2** (paisagem), maior resolução disponível.

As duas imagens já foram geradas (`art-src/janela-original.jpg` e `art-src/pecas-original.jpg`). Os enfeites em volta foram retirados depois por `tools/clean_window.py`, que cria a `Janela.png`; `tools/make_skin.py` remonta a janela com pedaços dela (moldura, madeira, placa, painel), na disposição atual, e gera as texturas de `Art/`. Os botões de áudio e de pessoa usam a moldura das abas; o `make_skin.py` troca o miolo costurado por couro liso, para o texto ficar legível. As medidas do `clean_window.py` valem só para aquela imagem: uma janela nova pede medidas novas.

Para refazer a arte, são duas imagens, nesta ordem:

1. **Janela:** anexe `art-src/molde-janela.png`, cole o prompt 1 e salve como `art-src/Janela.png`.
2. **Peças:** anexe `art-src/molde-pecas.png` **e** a `Janela.png` já aprovada, cole o prompt 2 e salve como `art-src/Pecas.png`.

Gere a janela primeiro e mande para conferência antes das peças: elas copiam o material dela.

Nos moldes, cinza = janela e suas peças; magenta = fundo que será recortado; ciano = onde entram os enfeites.

Antes de mandar, confira na janela: os três painéis escuros estão vazios, não há nenhuma letra, e o magenta em volta é liso.

---

## 1. Janela (`Janela.png`)

```
The attached image is a grey blockout of a game interface window. Use it as
the exact layout and repaint it as a finished fantasy MMORPG interface window:
the console of a tinkerer's soundboard. Output in the same 3:2 landscape
framing, with every shape in the same position, size and proportion as in the
blockout.

How to read the blockout:
- Magenta = background. Keep it pure flat magenta #FF00FF everywhere outside
  the window: no gradient, no shadow, no glow, no drop shadow.
- Large mid-grey rounded rectangle = the console body. Paint it with the
  materials from LOOK.
- Large light grey circle at the top-left = a round medallion with an embossed
  emblem (see LOOK).
- Wide dark-grey bar right of the medallion = a blank, slightly recessed title
  plate. Leave it completely empty.
- Pill with a magnifying glass = a search field: dark inside, thin metal rim,
  one small magnifying glass at its right end.
- Two plain dark-grey rectangles right of the search field = two empty, shallow
  recesses in the console. Buttons are added later. Leave them plain and empty.
- Two small light grey circles at the top-right = round metal buttons: the
  first with a small cogwheel, the last with a small X.
- Three near-black rectangles (a narrow one on the left, a large one on the
  right, a long low one below them) = three recessed trays. Each has a thin
  metal rim with small corner pieces and a plain, dark, calm interior
  (brightness below 20%) with only a very faint material texture. Buttons are
  added later: paint nothing inside the trays.
- Thin dark-grey bar at the bottom = an empty footer strip of the console
  material.
- Cyan blobs = position markers only. They are NOT objects, plates, backdrops
  or shadows. Delete each cyan blob completely and paint, at that spot, the
  small objects listed in LOOK. The oval shape itself must not appear in the
  result in any color: no oval, disc, dark patch, halo or glow behind or
  around the objects. Wherever the blob was and the object does not cover, show
  what belongs there: pure flat magenta outside the window, the normal console
  body inside it. Each object is small and fits inside the area its blob
  marked. Put no decoration anywhere else.

Rules: no text, no letters, no numbers, no writing-like runes, no characters,
no creatures, no buttons, knobs, dials or icons inside the trays or recesses.
Perfectly flat front view, no perspective. Decorations never touch the image
border and never cover the trays, the title plate, the search field, the
recesses, the round buttons or the footer strip.

DARK THEME: the whole console is dark. Body materials stay dark (brightness
below 35%); bright colors appear only as thin accents on rims, rivets and
small details. No white, ivory, cream or pale body. No neon, no glowing
outlines, no blue or purple light.

STYLE: stylized hand-painted fantasy game UI in the spirit of World of
Warcraft and Hearthstone interface art. Chunky, slightly exaggerated shapes
with thick beveled edges and rounded corners; heavy metal trim and oversized
rivets; visible painterly brush strokes; saturated, warm colors with strong
highlights and deep soft shadows that make every piece look carved and solid.
Painted shading only: no black ink outlines, no cel shading, no flat vector
look, no photorealism. Sharp and highly detailed.

PROPORTIONS (most important): copy the blockout's proportions exactly. The
strips of console body between the trays and around them stay as thin as in the
blockout; do not make them wider to fit ornaments. The three trays keep their
full size and stay perfectly rectangular and aligned.

LOOK - GOBLIN TINKERER'S SOUNDBOARD: a sturdy portable sound console built in a
goblin workshop. The body is dark walnut wood planks with worn, stitched dark
brown leather panels, bound by thick aged bronze straps with oversized round
rivets. A few honest repairs give it character: one mismatched bronze patch
plate, a couple of scratches, slightly uneven rivets. Tray interiors: plain
very dark brown leather, completely uniform, with no pattern or emblem.
Accent colors: aged bronze and warm honey gold, with a little deep red enamel
only on tiny details. Medallion emblem: an embossed bronze war horn with three
short curved sound lines. Decorations, each small and fully outside the trays:
top edge, a small brass speaking-trumpet horn lying on its side, bolted to the
console; left side, a coiled leather-wrapped cable hanging from a bronze hook;
right side, a small stack of two bronze cogwheels; bottom-left, a small
leather-headed war drum; bottom-right, a small wrench crossed with a tuning
fork.
```

---

## 2. Peças (`Pecas.png`)

```
Two images are attached. The first is a grey blockout of separate interface
pieces on a magenta background. The second is the finished console these pieces
belong to. Repaint every piece of the first image with the materials, colors
and painting style of the second. Output in the same 3:2 landscape framing,
with every piece in the same position, size and proportion as in the blockout.

This is a sprite sheet. Each piece will be cut out and used alone, so:
- Keep the background pure flat magenta #FF00FF everywhere around and between
  the pieces: no gradient, no shadow, no glow, no drop shadow.
- Pieces never touch each other. Add no piece and leave none out.
- Every piece is symmetrical, with straight edges and even rounded corners. The
  rim has the same thickness all around, and the center is plain and calm,
  because text is written over it. Rivets only at the corners.

The pieces, row by row from the top, left to right:
1. A large rectangular soundboard pad at rest: thick padded dark brown leather
   cap with a beveled aged bronze rim. Then the same pad lit: identical shape,
   the cap now warm honey gold, as if a lantern shone behind it. The light
   stays inside the rim and does not spill onto the magenta.
   Then a smaller pad at rest and the same smaller pad lit. Each of these two
   has a small, empty, dark inset label plate near its top edge.
2. A flat wide leather tab with a thin bronze rim at rest, then the same tab
   selected in warm honey gold. Then a drop-down field: dark inside, thin
   bronze rim, one small chevron pointing down at its right end.
3. Three identical small rectangular buttons: dark leather, honey gold, and
   deep red enamel. Then a round bronze button with a plain, empty center. Then
   an empty square checkbox, and the same checkbox with a gold check mark. Then
   a thin vertical bronze bar with rounded ends.
4. A wide rectangular box: plain very dark brown leather inside, thin bronze
   rim.

Rules: no text, no letters, no numbers, no icons or symbols other than the
chevron and the check mark. Perfectly flat front view, no perspective. The two
versions of a pair have exactly the same outline and size. No neon, no blue or
purple light, no white or cream surfaces.

STYLE: stylized hand-painted fantasy game UI in the spirit of World of Warcraft
and Hearthstone interface art: beveled edges, visible painterly brush strokes,
strong highlights and soft shadows inside each piece. No black ink outlines, no
cel shading, no flat vector look, no photorealism. Sharp and highly detailed.
```
