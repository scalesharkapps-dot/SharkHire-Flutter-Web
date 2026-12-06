/// Central registry of asset paths. Never type asset strings inline.
abstract final class AssetPaths {
  static const String _brand = 'assets/images/brand';

  /// Official Scale Shark logo with its white background removed (256 px,
  /// shown at up to ~92 pt). The 1254 px original JPG stays for app-icon
  /// generation (flutter_launcher_icons.yaml).
  static const String scaleSharkLogo = '$_brand/scale_shark_logo_clear_256.png';

  /// The same logo at 128 px for small sizes (navigation, form headers).
  static const String scaleSharkMark = '$_brand/scale_shark_mark_clear_128.png';
}
