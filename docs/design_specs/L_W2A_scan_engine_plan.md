# Logic Wave 2A: Scan engine plan

Status: W2A-1 in progress. The engine works on **image files only**. It never
imports a camera package; the camera (Wave 2B) will hand it a file.

An earlier attempt at this part of the app failed, so every claim about quality
is a measurement on a fixed, versioned benchmark. "It looks good" is not a result.

## 1. The six steps

| Step | Builds | Uses | Closes |
|---|---|---|---|
| W2A-1 Pipeline and Scan Lab | Safe loading, sizes, worker, storage, thumbnails, test pages, Scan Lab | Vault (Wave 1) | none alone; base for F-017 to F-021 |
| W2A-2 Edge detection | Four corners plus a confidence value, or "no page found" | detection copy | F-017 |
| W2A-3 Crop and straighten | Perspective warp, true proportions, crop shapes, rotate, flip | corners, full image | F-018 |
| W2A-4 Auto adjust | Even light, shadow removal, white balance | straightened page | first half of F-019 |
| W2A-5 Filters | The five filters of the app, one-to-one with `ScanFilter` | adjusted page | F-019, F-064 (filter and quality) |
| W2A-6 Quality gate | Held-out benchmark run, blur and glare warnings, real phone run | all steps | confirms F-017 to F-019 |

F-020 and F-021 (saving a scan session as a document) use the engine and come
after W2A-6. A step starts only when the step before it has met its targets.

## 2. How the parts join

```
file -> header check -> decode (reduced, upright, sRGB, on white)
            |-> detection copy 512 px -> corners (W2A-2)
            |-> preview 1600 px       -> warp -> adjust -> filter -> screen
            '-> full size, capped     -> warp -> adjust -> filter -> page file, thumbnail
```

- **Domain** (`lib/core/scan_engine/domain/`): pure Dart. `ScanEngine` with typed
  requests (`ImageSource`, `ScanTarget`, `PageEdits`), results (`EngineImage`
  with size, bytes, time per stage) and `ScanFailure`. No Flutter, no OpenCV.
- **Data** (`lib/core/scan_engine/data/`): the only place that may import OpenCV,
  checked by the architecture test. A long-lived worker isolate owns all native
  memory.
- **Stages** are separate functions with one input and one output, so Scan Lab and
  the benchmark can run one alone, and the app can run them together.
- **Coordinates** are fractions (0 to 1) of the *upright* image. The same corners
  therefore fit the 512 px copy, the preview and the full photo.
- **Preview and saved page use the same code**, at different sizes. A filter never
  has a second, simulated version.

## 3. What is stored

| Item | Where | Rule |
|---|---|---|
| Original | `docs/<doc>/<page>_orig.<ext>` | The bytes as received. Never rewritten. Private, inside the vault |
| Edit settings | database | Corners, shape, turns, flip, filter, strength, engine version. Turns and filter have columns today; the rest needs a schema step in W2A-3 |
| Processed page | `docs/<doc>/<page>_proc.jpg` | Made from the original and the settings; can always be made again |
| Thumbnail | `thumbs/<doc>/<page>.jpg` | Made from the processed page; can always be made again |

Every edit starts from the original, so quality never drops with repeated edits.
The original keeps its own EXIF inside the vault; processed pages and thumbnails
carry none. Export must use the processed page, or strip the original first.

## 4. Targets

**P** marks a number that only a real phone can confirm. Emulator times are for
comparison between versions only. "Phone" means a mid-range arm64 phone.

| Stage | Accuracy | Speed for 12 MP | Memory |
|---|---|---|---|
| Load | All 8 orientations exact; wide colour within 3 levels per channel of sRGB | detection copy 150 ms **P**, full 400 ms **P** | peak 200 MB above idle at any photo size |
| Edges | Mean overlap (IoU) 0.97 and 95% of pages at 0.95 or better on the held-out set; largest corner error under 1% of the long side for 90% of pages; false page on an empty desk under 2% | 80 ms at 512 px **P** | 20 MB |
| Straighten | Corner landmarks within 0.5% of the long side; page proportions within 2% | 250 ms **P** | 2 output bitmaps |
| Auto adjust | Paper light varies under 5% after correction, from 40% before; ink contrast not lowered; coloured ink hue within 10 degrees | 300 ms **P** | 2 output bitmaps |
| Filters | B&W: 95% of true ink pixels kept and under 1% of paper marked; text on shadow readable | preview 100 ms, full 400 ms **P** | 2 output bitmaps |
| Whole page | Every stage passes on the held-out set; no crash in 500 runs | 1.5 s full, 300 ms preview **P** | 250 MB peak **P** |

Interface: no frame over 32 ms caused by the engine, with normal frames at 16 ms **P**.

Generated pages are cleaner than life. The numbers above prove the maths and guard
against steps backwards; they do **not** prove real-photo quality. W2A-6 therefore
needs real photos: the public SmartDoc 2015 set (section 6) and a phone.

## 5. Rules for measuring

1. The benchmark list has a version. Results name the version and the engine version.
2. It is split into a **tuning** set and a **held-out** set. The held-out set is run
   for a report, never while choosing settings.
3. If a held-out picture is ever studied to fix a problem, it moves to the tuning
   set and is replaced; the version goes up.
4. Every stage reports failures by kind (white desk, shadow, cut corner...), because
   an average can hide a kind that always fails.

## 6. Research note for W2A-2: finding the page corners

| | Classic OpenCV (edges, lines, contours) | Small on-device model |
|---|---|---|
| Licence | Apache-2.0 with OpenCV | Example: DocAligner, Apache-2.0. Licences of its *training* data must be checked separately |
| Extra size | none beyond OpenCV | a model file plus a runtime (ONNX Runtime or LiteRT, both several MB per ABI) |
| Speed | A published Hough-line method reports about 65 ms a frame on an iPhone 6 | must be measured on a phone |
| Accuracy published | that same method: about 0.985 mean overlap on SmartDoc, second to a U-Net style model | usually better in clutter |
| Weak spots | white paper on a white desk, patterned cloth, blur, covered corners, strong text lines inside the page | unusual shapes, curled pages, corner precision at small input sizes; hard to explain a failure |

**Proposal:** build the classic method first: several candidates (edges in
brightness *and* colour, line segments, bright regions) and one scoring step that
picks the best or says "not sure". Measure it by kind of scene. Add a model only if
white-on-white or clutter misses the target after tuning. "Not sure" must show the
whole photo with handles; it must never crop away text.

**Public real photos:** SmartDoc 2015 Challenge 1 has corner positions for every
frame (30 documents, 5 backgrounds, about 25,000 frames). Licence CC BY 4.0, which
allows internal testing with credit. Size 1.5 GB (videos, Zenodo record 1230218) or
1.0 GB (frames, `jchazalon/smartdoc15-ch1-dataset` v2.0.0). Not downloaded and not in
the repository. MIDV-500 (ID cards) mixes source licences and is not proposed.

Sources: zenodo.org/records/1230218, github.com/jchazalon/smartdoc15-ch1-dataset,
github.com/DocsaidLab/DocAligner, arxiv.org/abs/2106.09987,
dropbox.tech/machine-learning/fast-and-accurate-document-detection-for-scanning.
