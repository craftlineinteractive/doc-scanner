#!/usr/bin/env bash
# Runs every test that needs OpenCV, on a connected Android device or emulator.
# Run this before each commit that touches the scan engine, with nothing else
# busy on the computer: one test measures how long the interface has to wait.
#
#   tool/engine_tests.sh [device id]
#
# WARNING: this replaces the app on that device and removes it, WITH ALL ITS
# DOCUMENTS, at the end. Use an emulator or a phone without real documents.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter test integration_test --no-pub -d "${1:-emulator-5554}"
