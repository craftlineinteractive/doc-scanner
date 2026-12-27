# W2A-2: Find the page edges (F-017)

Builds on [L_W2A_scan_engine_plan.md](L_W2A_scan_engine_plan.md), section 6.

## 1. Result

`PageEdges`, always returned, never `null`:

| Field | Meaning |
|---|---|
| `corners` | Four corners: top left, top right, bottom right, bottom left as seen in the upright photo. Fractions of its width and height, so they fit any size. Never rounded to pixels. A corner cut off by the photo may lie a little outside 0 to 1 |
| `confidence` | 0 to 1, meaning the chance that the outline is right. Calibrated on the tuning set |
| `isSure` | `confidence` at or above the fixed limit. Later screens may trust it; otherwise they ask the user |
| `reason` | Why it is not sure: no page seen, weak edges, two similar outlines, page runs out of the photo |
| `others` | Up to three other outlines with their own confidence |

When nothing is good enough, `corners` is a frame 6 percent inside the photo, as the
crop screen uses today. An outline that is wrong but sure is the worst result: the
page would be cropped without a question. The limit is therefore chosen for few
wrong-but-sure results first, and for many sure results second.

## 2. Method

Plain Dart in `scan_engine/domain/edges/`, no OpenCV. OpenCV only opens the photo and
makes the two copies: 512 px to search in, 1600 px to refine on.

*Why not OpenCV for the cues too:* the same code then runs in `flutter test` on any
computer, gives the same answer everywhere, and holds no native memory. The work is on
200,000 pixels, which plain Dart does well inside the time limit. This differs from the
plan, which expected OpenCV here.

1. **Cues.** Colour differences per channel, taking the strongest channel at each pixel.
   A second version is divided by the local texture, so a faint line on a plain white
   desk counts and a strong thread in a cloth does not.
2. **Lines.** Each edge pixel votes only for lines in its own direction. The best lines
   are kept with their position, direction and which side is lighter. The four photo
   borders are added as weak lines, for pages that run out of the photo.
3. **Regions.** Light, evenly coloured areas at several levels; the outline of each
   becomes a four-sided shape. This helps when an edge is hidden or bent.
4. **Candidates.** Every sensible set of four lines, plus the region shapes.
5. **Score.** 32 measures. For each side: how much of it has an edge, whether the lighter side stays
   the same, whether inside differs from outside, whether the strip inside looks like
   blank paper, and whether the line carries on past the corner (a page edge stops; wood
   grain and table lines do not). For the shape: angles, size, position. For the inside:
   how much looks like the paper along the rim, and how much is far darker, as a screen is.
   A second, smaller formula compares the best 14 outlines with each other, so a table
   inside a likely page does not win.
6. **Weights.** A weighted sum with bends, no trained model. It is fitted on one question
   per photo: which outline is the page, or is there none? The answer is a share for each
   outline and for "no page", and the share of the best one is the confidence. Fitted on
   1,320 generated training scenes, never on the held-out list. To repeat it, follow the
   steps at the top of `test/scan_engine/edge_training_test.dart`.
7. **Refine.** On the larger copy the edge is measured at many points along each side to
   a fraction of a pixel. A robust curve is fitted, so a finger or a fold on one part does
   not pull the line, and the corners are where the curves meet.

`EdgeEffort.quick` tries fewer lines and levels, for camera frames in a later step.

## 3. Benchmark, version 2

Version 1 had no groups. Version 2 has a tuning and a held-out list with the same groups:
normal; white on white; shadow; dark page on dark desk; wood and cloth; clutter; inner
frame; two pages; corner cut off or covered; curled or folded; strong angle; page fills
the photo; tiny page; receipt; ID card; blur and noise; no page.

Training scenes come from a third seed and are in neither list.

| Figure | Meaning |
|---|---|
| Overlap | Shared area over total area (IoU), with both shapes cut to the photo |
| Corner error | Average and worst distance, as a percentage of the page's diagonal. Only for corners inside the photo |
| Correct | Overlap 0.95 or better. With two pages in view, either page counts |
| Honest | Not correct, but reported as "not sure" |
| Wrong but sure | Not correct and `isSure`. For a photo without a page, any `isSure` |

Targets on the held-out list:

- normal: at least 97 percent correct, average corner error under 1 percent
- hard groups together: at least 85 percent correct or honest
- wrong but sure: under 1 percent of all photos
- no page: under 2 percent accepted as a page
- time on the emulator: under 150 ms to search, refining reported separately

"Correct or honest" alone would reward a finder that is never sure. The report therefore
always shows correct and honest separately, and how often a correct outline was not sure.

## 4. Rules

- The held-out list is run once per release candidate; each run is written in section 6.
- Real photos are reported in their own table, never mixed with generated ones.
- After three rounds without real improvement, stop and report the groups that fail.
- `tool/edge_baseline.json` holds the last accepted result per group. The regression
  check fails when a group drops by more than 3 points or wrong-but-sure rises.

## 5. Results

### Generated photos (benchmark version 2)

"Right / sure" is the percentage that is correct, and the percentage that is correct
*and* sure. "Wrong + sure" is a number of photos. The error is the average corner error
of the correct ones on the held-out list, in percent of the page's diagonal.

| Group | Photos per list | Tuning: right / sure | wrong + sure | Held-out: right / sure | wrong + sure | Error % |
|---|---|---|---|---|---|---|
| Normal | 80 | 100 / 100 | 0 | 100 / 100 | 0 | 0.00 |
| White on white | 20 | 100 / 100 | 0 | 100 / 100 | 0 | 0.02 |
| Shadow | 20 | 100 / 100 | 0 | 100 / 100 | 0 | 0.01 |
| Dark on dark | 20 | 100 / 100 | 0 | 100 / 100 | 0 | 0.01 |
| Wood and cloth | 20 | 100 / 100 | 0 | 100 / 100 | 0 | 0.00 |
| Clutter | 20 | 95 / 95 | 0 | 100 / 100 | 0 | 0.01 |
| Printed frame | 20 | 100 / 100 | 0 | 100 / 100 | 0 | 0.01 |
| Two pages | 20 | 100 / 25 | 0 | 95 / 25 | 1 | 0.02 |
| Corner cut off or covered | 20 | 100 / 95 | 0 | 95 / 90 | 0 | 0.09 |
| Curled or folded | 20 | 75 / 60 | 1 | 80 / 65 | 0 | 0.03 |
| Strong angle | 20 | 100 / 100 | 0 | 100 / 100 | 0 | 0.01 |
| Fills the photo | 20 | 85 / 65 | 0 | 100 / 75 | 0 | 0.10 |
| Tiny page | 20 | 90 / 90 | 0 | 100 / 100 | 0 | 0.03 |
| Receipt | 20 | 100 / 100 | 0 | 100 / 100 | 0 | 0.01 |
| ID card | 20 | 100 / 100 | 0 | 100 / 95 | 0 | 0.01 |
| Blur and noise | 20 | 100 / 100 | 0 | 100 / 100 | 0 | 0.03 |
| No page | 60 | 100 rejected | 0 | 98 rejected | 1 | |

| Target | Held-out | Met |
|---|---|---|
| Normal at least 97% correct, error under 1% | 100%, 0.004% | yes |
| Hard groups at least 85% correct or honest | 299 of 300 (294 correct, 5 honest) | yes |
| Wrong but sure under 1% | 2 of 440 (0.5%) | yes |
| No page accepted under 2% | 1 of 60 (1.7%) | yes, but one more photo would miss it |

The two wrong but sure held-out photos: a pair of framed pages on a checked cloth
(overlap 0.79), and a dark desk with one object that is not a page.

Confidence against how often it was right (overlap 0.95), on the tuning list:

| Confidence | Photos | Right |
|---|---|---|
| 0.95 and up | 297 | 297 |
| 0.75 to 0.95 | 50 | 49 |
| 0.5 to 0.75 | 19 | 17 |
| 0.3 to 0.5 | 11 | 6 |
| under 0.3 | 63 | 0 |

It is a little too modest in the middle, which is the safe side.

### Real photos

**Not measured. How well this works on real photos is unknown.** Generated desks and
paper are cleaner than life, and the weights were fitted on the same kind of pictures.
The public SmartDoc 2015 frames wait for the owner's approval to download them. That set
has no white paper on a white desk, no clutter and no photo without a page.

### Speed and memory

| | Emulator, profile build | PC, one photo at a time |
|---|---|---|
| Search, full | middle 50 ms, slowest 5% from 65 ms, slowest 93 ms | middle 36 ms |
| Search, quick | not measured | middle 24 ms |
| Measuring the corners | middle 7 ms | |

The emulator times are from the version just before the final fit; the fit changes
numbers, not the amount of work. No phone was measured. Quick mode on the tuning list:
normal pages 100% correct and 97.5% sure, all photos 75.5% correct and sure against
78.6%, 1 wrong but sure.

After 100 runs, 300 more with cancelled and replaced ones added no memory (between
4 MB less and 4 MB more in two runs) and left no native image behind.

### What is still weak

- Strongly bent pages: a bow of more than about 4% of the page. Four corners cannot
  follow a bent rim, so overlap ends at 0.80 to 0.95. Most of them say "not sure".
- Pages that fill the photo, with only a sliver of desk: often "not sure".
- Two pages: it finds one but usually asks, because both are equally likely.
- A light frame around something dark, such as a laptop, scores up to 0.74, close to
  the limit of 0.75.

### Decisions

- **Limit for "sure" 0.75.** On the tuning list 0.70 gives 349 right and sure and 2
  wrong, 0.75 gives 346 and 1.
- **Weights fitted twice.** The first fit split the training photos by counting, and the
  scene list has a pattern, so one part held all photos with laptops. The split is now
  shuffled. Nobody looked at the held-out list before that was settled.
- **No on-device model needed** for the generated targets. Real photos may change that.


## 6. Held-out runs

| Run | Date | Why |
|---|---|---|
| 1 | 2026-12-27 | First release candidate of W2A-2. Nothing was changed after it. The photos were not looked at; the two failures were described from their scene settings |
