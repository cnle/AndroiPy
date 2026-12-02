import 'package:flutter/foundation.dart';

/// Tracks the loopback URL for the local web server shown in the Preview tab.
class PreviewService extends ChangeNotifier {
  static final instance = PreviewService._();
  PreviewService._();

  static final RegExp _localUrlPattern = RegExp(
    r'https?://(?:127\.0\.0\.1|localhost|0\.0\.0\.0|\[::1\]):\d{1,5}(?:/[^\s]*)?',
    caseSensitive: false,
  );

  String? _previewUrl;
  String _outputTail = '';

  String? get previewUrl => _previewUrl;

  /// Scans streamed stdout/stderr for common local-server startup URLs.
  /// Keeping a short tail handles URLs split across terminal chunks.
  void observeOutput(String text) {
    if (text.isEmpty) return;
    final combined = '$_outputTail$text';
    _outputTail = combined.length > 256
        ? combined.substring(combined.length - 256)
        : combined;

    for (final match in _localUrlPattern.allMatches(combined)) {
      final candidate = match.group(0)?.replaceFirst(RegExp(r'[),.;]+$'), '');
      if (candidate == null) continue;
      try {
        setLocalUrl(candidate);
      } on FormatException {
        // Ignore malformed or out-of-range addresses in program output.
      }
    }
  }

  /// Validates and stores a loopback-only URL. Bind addresses such as 0.0.0.0
  /// map to IPv4 loopback for the in-app WebView.
  void setLocalUrl(String input) {
    var text = input.trim();
    if (text.isEmpty) throw const FormatException('請輸入本機網址或連接埠。');
    if (RegExp(r'^\d{1,5}$').hasMatch(text)) {
      text = 'http://127.0.0.1:$text';
    }
    if (!text.contains('://')) text = 'http://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) {
      throw const FormatException('網址格式不正確。');
    }
    if (uri.scheme != 'http' && uri.scheme != 'https') {
      throw const FormatException('預覽僅支援 HTTP 或 HTTPS 本機網址。');
    }
    final host = uri.host.toLowerCase();
    const localHosts = {'127.0.0.1', 'localhost', '0.0.0.0', '::1'};
    if (!localHosts.contains(host)) {
      throw const FormatException('請使用 127.0.0.1、localhost 或 0.0.0.0 本機網址。');
    }
    final port = uri.hasPort ? uri.port : (uri.scheme == 'https' ? 443 : 80);
    if (port < 1 || port > 65535) {
      throw const FormatException('連接埠必須介於 1 到 65535。');
    }
    final normalized = Uri(
      scheme: uri.scheme,
      host: '127.0.0.1',
      port: uri.hasPort ? port : null,
      path: uri.path,
      query: uri.hasQuery ? uri.query : null,
      fragment: uri.hasFragment ? uri.fragment : null,
    ).toString();
    if (_previewUrl == normalized) return;
    _previewUrl = normalized;
    notifyListeners();
  }

  void reset() {
    _outputTail = '';
    if (_previewUrl == null) return;
    _previewUrl = null;
    notifyListeners();
  }
}
