import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/preview/preview_service.dart';

/// WebView 网页预览：加载本地运行的 Web 服务（flask/fastapi）。
class WebPreview extends StatefulWidget {
  const WebPreview({super.key});

  @override
  State<WebPreview> createState() => _WebPreviewState();
}

class _WebPreviewState extends State<WebPreview> {
  late final WebViewController _ctrl;
  String? _url;

  @override
  void initState() {
    super.initState();
    _url = PreviewService.instance.previewUrl;
    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (u) => setState(() {}),
      ));
    if (_url != null) _ctrl.loadRequest(Uri.parse(_url!));
  }

  @override
  Widget build(BuildContext context) {
    if (_url == null) {
      return const Center(
        child: Text('运行 Web 服务后在此预览\n（如 flask 监听 127.0.0.1:5000）',
            textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary)),
      );
    }
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          color: AppTheme.bgPanel,
          child: Row(
            children: [
              Expanded(
                child: Text(_url!, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                onPressed: () => _ctrl.reload(),
                tooltip: '刷新',
              ),
            ],
          ),
        ),
        Expanded(child: WebViewWidget(controller: _ctrl)),
      ],
    );
  }
}
