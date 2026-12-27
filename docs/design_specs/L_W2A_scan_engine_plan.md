# Logic Wave 2A: Scan engine plan

Status: W2A-1 built (2026-12-27), waiting for review. The engine works on **image files only**. It never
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
  requests (`ImageSource`, `ScanTarget`; page edits come with W2A-3), results (`EngineImage`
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

> **Outcome of W2A-2:** the classic way was built, in plain Dart instead of OpenCV. Targets,
> method and results are in [L_W2A_02_edges.md](L_W2A_02_edges.md) and replace the "Edges"
> row of section 4.

## 7. What W2A-1 decided

**Library.** OpenCV 4.13.0 through `dartcv4` 2.3.3, as a trimmed copy in
`third_party/dartcv4/` (reasons, changes, checksum and how to update:
`DOC_SCANNER_CHANGES.md` there). Only `imgproc` and `imgcodecs` are built.
`opencv_dart` 2.2.2 and `opencv_core` 1.4.5 were rejected: they free memory that is
still in use. The first build on a computer needs the network (GitHub for OpenCV,
GitLab for KleidiCV) and several minutes; later builds reuse it.

**Windows tests.** The library is not built for Windows, so `flutter test` needs no
C++ compiler. There the engine reports `engineUnavailable`, which is also what a
phone without the library would show: a message, not a crash.

**Sizes.** Detection 512, preview 1600, thumbnail 320, full page 2400 (Standard),
3508 (High) or 5000 (Max) pixels on the long side. A JPEG is reduced while it is
decoded. If a step would pass the 200 MB budget it is reduced more instead of
refused, so a 50 MP photo at Max gives 4080 pixels. Refused: over 250 MP, over
30,000 pixels on a side, over 64 MiB, CMYK.

**HEIC.** Not decoded by the engine; it answers `needsPlatformDecoder` from the
header alone. Android can decode HEIC from version 9 (API 28). The import step will
have the system turn it into a JPEG and pass that on. Android 7 and 8 get a clear
message. Not built or tested yet.

**Thumbnails.** Made when a card first asks for one, 320 pixels, kept in the vault
and in memory (6 MB at most). One is remade when its page file is newer. Cards in
demo mode, documents without a page file and locked documents look as before.
Trash keeps drawn pages, because its cards do not hide locked documents yet.

**Tests with real OpenCV.** One command, before each commit that touches the engine:

    tool/engine_tests.sh [device id]

It needs an Android device or emulator, and it **removes the app with its data**
from that device when it ends.

**App size.** The release file for all processors grew from 71.8 MB to 100.0 MB. One
phone needs only one of the libraries, so a per-processor download (Play Store
bundle) grows by:

| Processor | OpenCV library |
|---|---|
| arm64-v8a (almost all phones) | 8.8 MB |
| armeabi-v7a (old 32-bit phones) | 5.9 MB |
| x86_64 (emulators) | 13.1 MB |

**32-bit phones.** The library builds for them and is in the release file, so the app
does not lack it there. It has **not been run** on one: the emulator has no 32-bit
mode. A library that cannot load gives `engineUnavailable`, not a crash. Recommended:
keep 32-bit, and try it on one such phone before release.

**Build time.** The first release build on this PC took 14 minutes for the three
processors; later ones take under a minute. After running the emulator tests, build
the release without `--no-pub`, or the test plugin stays registered and it fails.

**Measured on the emulator** (compare versions only; memory is read every millisecond):

| Photo | Result | Extra memory at peak |
|---|---|---|
| 50 MP, High | 3508 x 2631 | 61 MB |
| 50 MP, Max | 4080 x 3060 | 40 MB |
| 108 MP, High | 3508 x 2631 | 102 MB |
| 108 MP, Max | 5000 x 3750 | 129 MB |

400 loads with damaged files and cancels in between left memory unchanged and no
image alive. The longest wait on the interface side during six 12 MP loads was 12 ms.
With the full test suite running on the same PC it was 119 ms and that test failed, so
run the engine tests with nothing else busy.
Scan Lab ran the 70 tuning pages at preview size: middle 10 ms, no failure.
