import 'package:flutter_test/flutter_test.dart';
import 'package:androipy/preview/preview_service.dart';

void main() {
  final preview = PreviewService.instance;

  setUp(() => preview.reset());

  test('detects the project server URL from terminal output', () {
    preview
        .observeOutput('Panel running: http://127.0.0.1:8765 accounts: main');
    expect(preview.previewUrl, 'http://127.0.0.1:8765');
  });

  test('detects a URL split across terminal chunks', () {
    preview.observeOutput('Server ready at http://127.0.0.1:');
    expect(preview.previewUrl, isNull);
    preview.observeOutput('8765/');
    expect(preview.previewUrl, 'http://127.0.0.1:8765/');
  });

  test('maps a wildcard bind address to loopback for the WebView', () {
    preview.observeOutput('Serving on http://0.0.0.0:8000');
    expect(preview.previewUrl, 'http://127.0.0.1:8000');
  });

  test('accepts a bare port and converts it to a local URL', () {
    preview.setLocalUrl('8765');
    expect(preview.previewUrl, 'http://127.0.0.1:8765');
  });

  test('rejects non-loopback URLs', () {
    expect(
      () => preview.setLocalUrl('http://example.com:8765'),
      throwsFormatException,
    );
  });
}
