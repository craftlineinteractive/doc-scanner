#!/usr/bin/env bash
# Runs every test that needs OpenCV, on a connected Android device or emulator.
# Run this before each commit that touches the scan engine.
#
#   tool/engine_tests.sh [device id]
#
# WARNING: this replaces the app on that device and removes it, WITH ALL ITS
# DOCUMENTS, at the end. Use an emulator or a phone without real documents.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter test integration_test --no-pub -d "${1:-emulator-5554}"
