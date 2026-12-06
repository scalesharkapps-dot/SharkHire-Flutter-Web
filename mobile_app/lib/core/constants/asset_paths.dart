/// Central registry of asset paths. Never type asset strings inline.
abstract final class AssetPaths {
  static const String _brand = 'assets/images/brand';

  /// Official Scale Shark logo from thescaleshark.io: a 512 px copy for in-app use (shown at up to ~132 pt). The 1254 px
  /// original stays for app-icon generation (flutter_launcher_icons.yaml).
  static const String scaleSharkLogo = '$_brand/scale_shark_logo_512.jpg';

  /// Official 128×128 Scale Shark mark (website favicon) for small sizes.
  static const String scaleSharkMark = '$_brand/scale_shark_mark_128.png';
}
