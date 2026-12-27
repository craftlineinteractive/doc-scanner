# dartcv4 2.3.3, changed for Doc Scanner

Source: https://pub.dev/packages/dartcv4/versions/2.3.3 (Apache-2.0). `test/`,
`tool/`, `example/` and `images/` are left out. SHA-256 of the original archive:
`9fba490d5773d81f21bd609a20d3249f5c3088c59e776ba56df5de3e57670362`.

The code changes are in `doc_scanner.patch`:

1. `lib/src/hook_helpers/run_build.dart`: builds nothing for Windows, so
   `flutter test` works on a PC without a C++ compiler.
2. `src/cmake/opencv_options.cmake`: TIFF, JPEG 2000, HDR, Sun raster, PXM, PFM,
   Protobuf, QUIRC, Vulkan and OpenCL are off.
3. `LICENSE`: adds the licences of OpenCV and the libraries built into it.

To update: check the new archive against the checksum on pub.dev, copy it over this
folder without the left-out parts, run `patch -p1 < doc_scanner.patch` here, add the
licences again, then run the engine tests (`tool/engine_tests.sh`).
Never go below 2.3.2: older versions can read freed memory in resize and warp.
