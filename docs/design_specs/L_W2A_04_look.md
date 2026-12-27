# W2A-4 Auto adjust and filters (F-019)

Plain Dart in `scan_engine/domain/look/`, run in the worker on the flat page.

| Filter in the app | What it does |
|---|---|
| Original | nothing |
| Auto Enhance | even light, white paper, stronger print, less grain, mild sharpening |
| Vivid Light | the same, darker print and 30 percent more colour |
| Grayscale | Auto Enhance without colour |
| B&W | black print on white; pictures as dots |

**Paper map** (`PaperMap`, from a 640-pixel copy at any size). The brighter part of each
small cell is the paper between the print. Paper has one colour and changes slowly;
where that breaks there is a picture, a stamp or a marker, and the paper is carried on
underneath it. A darker part at the rim with the paper's colour is a shadow. At its edge the
map follows the photo itself, or a dark band would hide the print.

**Rules.** Never darker. Never lifted more than 4.5 times. Paper with a weak tint (under 22
percent) becomes white, with a strong one (over 32 percent) keeps its colour. Pictures get
almost no extra contrast. Sharpening stays between the lightest and darkest neighbour,
so no seams appear. B&W compares each spot with the darkest print next to it; faint print on
its own is kept, a dark dot alone is dropped.

**Strength** 0 to 1 mixes the result with the page. It is stored and applied, but the app
has no control for it yet, so it is always 1.

**Weak points.** Lilac or pale coloured paper under 22 percent tint becomes white. A real
coloured light above that stays partly. Grain in deep shadow is lighter but visible. Faint
pencil within 1 mm of dark print can be lost in B&W.

## Results, 2026-12-27 (crop and filters)

Emulator, debug build. No phone was measured; the emulator is only for comparison.

| Target | Result | Met |
|---|---|---|
| Position within 1% | 0.003% on nine marks | yes |
| Shape within 1.5% | exact for A4, Letter, Legal, card from 240 generated angles; real A4 pages: 703 of 810 set to A4 | generated yes, real 87% |
| Tilt within 0.3° | 2.00 found for 2 | yes |
| Sharp: 90% of contrast at 2 lines per mm | 102% High, 94% Standard | yes |
| 12 MP crop under 1.5 s | 0.16 s | yes |
| 12 MP photo to finished page | 0.39 to 0.46 s; screen preview 0.10 to 0.14 s | yes |
| Memory under 200 MB more | at most 75 MB more, 108 MP photo included | yes |
| 100 pages in a row | 9 MB more than after 15, no image left, one damaged file among them | yes |
| Preview equals saved page | 0.6 to 1.8 of 255 on average | yes |
| Even paper | within 7 of 255 at nine places, under light fall-off and two shadows | yes |
| Colours of stamp, marker, picture | off by 3 to 5 of 255 | yes |
| Good page stays almost the same | under 2 of 255 on average | yes |
| Faint pencil in B&W | 97% of the line kept, 0.04% specks | yes |

**Six real photos (SmartDoc), looked at:** blue and violet light becomes white paper,
photos, an orange and a green marker keep their colour, a lying cable and its shadow stay. The
frames are small and compressed, so blurred print stays blurred. There was no real photo
with a stamp, pencil or coloured paper; those are checked on generated pages only.
