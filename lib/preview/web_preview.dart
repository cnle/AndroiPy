import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/preview/preview_service.dart';

/// WebView preview for a local HTTP server running in the embedded Python app.
class WebPreview extends StatefulWidget {
  const WebPreview({
    super.key,
    this.fullscreen = false,
    this.onToggleFullscreen,
  });

  final bool fullscreen;
  final VoidCallback? onToggleFullscreen;

  @override
  State<WebPreview> createState() => _WebPreviewState();
}

class _WebPreviewState extends State<WebPreview> {
  final PreviewService _service = PreviewService.instance;
  late final WebViewController _controller;
  late final TextEditingController _addressController;
  String? _loadedUrl;
  String? _loadError;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController(text: _service.previewUrl ?? '');
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (!mounted) return;
          setState(() {
            _loading = true;
            _loadError = null;
          });
        },
        onPageFinished: (_) {
          if (!mounted) return;
          setState(() => _loading = false);
        },
        onWebResourceError: (error) {
          if (!mounted) return;
          setState(() {
            _loading = false;
            _loadError = error.description;
          });
        },
      ));
    _service.addListener(_onPreviewChanged);
    final initialUrl = _service.previewUrl;
    if (initialUrl != null) unawaited(_load(initialUrl));
  }

  @override
  void dispose() {
    _service.removeListener(_onPreviewChanged);
    _addressController.dispose();
    super.dispose();
  }

  void _onPreviewChanged() {
    final url = _service.previewUrl;
    if (url == null) {
      _loadedUrl = null;
      _loadError = null;
      _loading = false;
    } else if (url != _loadedUrl) {
      unawaited(_load(url));
    }
    if (mounted) setState(() {});
  }

  Future<void> _load(String url) async {
    _loadedUrl = url;
    _addressController.text = url;
    if (mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }
    try {
      await _controller.loadRequest(Uri.parse(url));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _editUrl() async {
    final input = TextEditingController(
      text: _service.previewUrl ?? 'http://127.0.0.1:8765',
    );
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('連線到本機網站'),
        content: TextField(
          controller: input,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: '網址或連接埠',
            hintText: 'http://127.0.0.1:8765',
          ),
          onSubmitted: (text) => Navigator.pop(dialogContext, text),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, input.text),
            child: const Text('連線'),
          ),
        ],
      ),
    );
    input.dispose();
    if (value == null || !mounted) return;
    try {
      _service.setLocalUrl(value);
    } on FormatException catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _reload() async {
    if (_service.previewUrl == null) {
      await _editUrl();
      return;
    }
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      await _controller.reload();
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = _service.previewUrl;
    if (url == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.web, size: 34, color: AppTheme.primaryCyan),
              const SizedBox(height: 12),
              const Text(
                '這裡會顯示正在本機執行的網站',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                '執行 Flask、FastAPI 或其他 Web 伺服器後，若終端印出本機網址，預覽會自動載入。也可以手動輸入網址。',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _editUrl,
                icon: const Icon(Icons.link),
                label: const Text('連線到 127.0.0.1:8765'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.only(left: 10, right: 4),
          color: AppTheme.bgPanel,
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _addressController,
                  readOnly: true,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                  ),
                  onTap: _editUrl,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: _editUrl,
                tooltip: '輸入本機網址',
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                onPressed: _reload,
                tooltip: '重新載入',
              ),
              IconButton(
                icon: Icon(
                  widget.fullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
                  size: 20,
                ),
                onPressed: widget.onToggleFullscreen,
                tooltip: widget.fullscreen ? '退出全螢幕' : '全螢幕',
              ),
            ],
          ),
        ),
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        if (_loadError != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: AppTheme.bgPanel,
            child: Text(
              '無法載入本機網站：確認程式仍在執行、監聽位址為 127.0.0.1，且連接埠正確後再重新整理。\n$_loadError',
              style:
                  const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
            ),
          ),
        Expanded(child: WebViewWidget(controller: _controller)),
      ],
    );
  }
}
