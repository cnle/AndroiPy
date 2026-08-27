/// 预览服务：在运行 flask/fastapi 后，提供本地端口 WebView 加载。
class PreviewService {
  static final instance = PreviewService._();
  PreviewService._();

  int? _lastPort;

  void setRunningPort(int port) => _lastPort = port;

  String? get previewUrl =>
      _lastPort == null ? null : 'http://127.0.0.1:$_lastPort';
}
