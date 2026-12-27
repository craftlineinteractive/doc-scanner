# W2A-3 Crop and straighten (F-018)

**Engine:** `ScanEngine.flatten(FlattenRequest)` reads the photo, never changes it, and
returns a JPEG. Code: `domain/crop/` (plain Dart, tested on the PC) and
`data/page_flattener.dart` (OpenCV, tested on the emulator).

- **One resampling.** The decoded photo goes to the flat page in one step (cubic). A photo
  at least twice as large as needed is decoded at half, a quarter or an eighth. What is
  still shrunk is softened first by 0.5 · √(shrink² − 1) pixels, so fine print does not
  flicker. The result never has more pixels than the photo.
- **Size.** Long side at most 2400, 3508 or 5000 (scan quality), within 200 MB.
- **Shape.** Zhang and He's method gives width : height from the four corners. The lens is
  estimated too, with the usual phone lens as a weak first guess. A4, Letter, Legal and card
  are used when the measured shape is within 3 percent, or 4.5 percent for a page seen at an
  angle (one side 10 percent longer than the one across). Otherwise the shape stays free.
  The whole photo always keeps its own shape.
- **Small tilt.** Rows of print are counted along their own direction on a 900-pixel copy.
  The page is turned only between 0.2 and 5 degrees, with confidence 0.6 or more, when both
  halves of the page agree. A 90 or 180 degree suggestion comes with OCR.
- **Corner rules** (`CornerEditor`): inside the photo, no crossing or folding, sides at least
  8 percent of the shorter photo side, angles 15 to 165 degrees. A side moves as a whole.
  One drag is one step to undo; 50 steps are kept.

**Adjust screen:** a page with `ScanPage.photo` shows the real photo; sample pages are
unchanged. Corners start from the found page. When it is not sure, the existing hint
"Drag the points to adjust the borders." is shown in the accent colour. Leaving cancels the
work. Scan Lab opens it with "Open in Adjust".

**Stored:** corners, angle, shape and quarter turns are settings beside the untouched photo.

| Target | Measure |
|---|---|
| Position within 1% on average | nine marks on a 12 MP page, share of the page |
| Shape within 1.5% | A4, Letter, Legal and card from 240 generated angles |
| Tilt within 0.3° | print turned by −4.5° to 4.6° |
| Sharp | contrast of 2 lines per mm, as a share of the photo's own contrast: 90% at High |
| 12 MP under 1.5 s, under 200 MB more | emulator |

Results: see the end of [L_W2A_04_look.md](L_W2A_04_look.md).

**Left out:** snapping a corner to a nearby edge.
