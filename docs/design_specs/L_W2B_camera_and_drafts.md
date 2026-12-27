# L_W2B: live camera, many pages, recovery after a stop

## Camera
- Own Android code on CameraX (`ScanCamera.kt`, three AndroidX libraries, Apache-2.0). The `camera` package was tried and removed: it sends frames through the UI thread at preview size, gives no lens data, and asks for the microphone and storage. No permission besides CAMERA is used.
- Preview about 1440 x 1080, photo in the largest 4:3 size (JPEG 95, written straight to a file), frames 512 pixels long. A frame is only made when the app asks for one, so nothing queues up.
- The camera is open only while the camera screen is on top. CameraX stops it with the activity and starts it again.
- Camera and Adjust stay upright. A photo taken with the phone held sideways is still stored upright, from the phone's own lean.

## Live outline (`OutlineTracker`)
- One frame at a time: ask, find the page (fast mode, own worker), show, ask again. The worker is separate, so finishing a page never holds the outline up.
- Shown only when the finder is sure (0.9 and more). Gone 0.35 s after the page. Smoothed by 0.3 while still, up to 0.9 while moving.
- Photo by itself: all corners stay within 1.8 percent of the picture for the chosen time (1, 2, 3 or 5 s) and at least four frames. The same page is taken again only after it moved 12 percent or was gone for 0.7 s. Dialogs and the settings panel hold it back.
- Edges are searched again on the full photo.

## Shape of the page
The lens distance comes from the camera, or from the file's 35 mm value for imports, and may be 5 percent off. On 1,200 real photos of A4 sheets (desks 2 to 5, corners from the data set, sideways film of 1920 x 1080):

| | A4 recognised | taken for another size | middle error | 9 of 10 below |
|---|---|---|---|---|
| lens unknown | 85.0 % | 123 | 1.45 % | 5.84 % |
| lens known (0.85) | 98.3 % | 15 | 0.91 % | 2.38 % |
| lens 6 % wrong (0.90) | 97.3 % | 20 | 1.00 % | 2.85 % |
| lens 12 % wrong (0.95) | 92.7 % | 41 | 1.33 % | 4.01 % |

The data set does not name its lens; 0.85 was chosen on desk 1 only.

## Draft (`FileScanDraftStore`, folder `draft/`, outside the vault)
- A photo is written as `<id>.part`, flushed, then renamed to `<id>.jpg`. Only then is it added to the scan and shown.
- `pages.json` holds order, corners, filter, name and removed pages, no paths. It is replaced in one step, newest wins. If it is missing, old or damaged, every photo still comes back; photos it does not know get the filter of the page before.
- Before each photo 30 MB must be free on top of the 50 MB reserve. A write that fails leaves no page and shows the storage message.
- At the start Home asks "Continue your scan?". Discard asks once more. Closing the question keeps the scan; a new photo then joins it.
- No database change was needed.

## Checked on the emulator
Generated sheet on the wall of the virtual room: outline, countdown, automatic photo, Adjust, Review, Arrange, delete with undo, double tap (one photo), Home and back, turned phone. Seven forced stops 0 to 1 s after the photo file appeared, others from the shutter on: no photo lost or broken; twice the photo was there before the list knew it, and it came back.

## Only a real phone can show
Focus and tap to focus, flash, shutter sound, volume keys, lens switch with a real front camera, speed of the outline, calls, split screen, camera taken by another app, sideways photos, a full phone.
