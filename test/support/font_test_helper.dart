import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
// Isolated to test support so all standard tests and layout goldens continue
// using the deterministic Ahem test font unless explicitly opted in.
// ignore: implementation_imports
import 'package:google_fonts/src/google_fonts_base.dart' as gf;

class _EmptyTestAssetManifest implements AssetManifest {
  const _EmptyTestAssetManifest();

  @override
  List<AssetMetadata>? getAssetVariants(String key) => null;

  @override
  List<String> listAssets() => const <String>[];
}

/// Keeps bundled `assets/google_fonts/` files invisible to [GoogleFonts] so
/// Flutter tests render with the deterministic Ahem font at 1.0x and 1.3x.
void enableAhemFontForTests() {
  GoogleFonts.config.allowRuntimeFetching = false;
  gf.clearCache();
  gf.assetManifest = const _EmptyTestAssetManifest();
}

/// Restores real [AssetManifest] font loading for opt-in font tests.
void enableRealBundledFontsForTest() {
  GoogleFonts.config.allowRuntimeFetching = false;
  gf.clearCache();
  gf.assetManifest = null;
}
