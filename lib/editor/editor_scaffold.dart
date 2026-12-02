import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:path/path.dart' as p;
import 'package:androipy/app/theme.dart';
import 'package:androipy/app/user_mode.dart';
import 'package:androipy/editor/code_editor.dart';
import 'package:androipy/editor/editor_controller.dart';
import 'package:androipy/files/file_explorer.dart';
import 'package:androipy/terminal/terminal_controller.dart';
import 'package:androipy/terminal/terminal_view.dart';
import 'package:androipy/preview/web_preview.dart';
import 'package:androipy/main.dart';

class EditorPage extends StatefulWidget {
  const EditorPage({super.key});
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  String? _currentPath;
  String _code = "print('Hello, AndroiPy!')\n";
  int _bottomTab = 0;
  bool _previewFullscreen = false;
  final GlobalKey _previewKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    if (_previewFullscreen) {
      return Scaffold(
        body: SafeArea(
          child: WebPreview(
            key: _previewKey,
            fullscreen: true,
            onToggleFullscreen: _togglePreviewFullscreen,
          ),
        ),
      );
    }

    final mode = Provider.of<AppState>(context).userMode;
    final terminalController = AndroiPyTerminalController.instance;
    final isWide = MediaQuery.of(context).size.width >= 720;
    final toolPanelHeight = (MediaQuery.of(context).size.height * 0.28)
        .clamp(140.0, 240.0)
        .toDouble();
    final editor = CodeEditorWidget(
      initialText: _code,
      fileName: _currentPath?.split('/').last ?? 'main.py',
      onChanged: (text) => _code = text,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentPath?.split('/').last ?? '未命名'),
        actions: [
          AnimatedBuilder(
            animation: terminalController,
            builder: (context, _) => IconButton(
              icon: Icon(
                terminalController.isScriptRunning
                    ? Icons.stop
                    : Icons.play_arrow,
                color: terminalController.isScriptRunning
                    ? AppTheme.danger
                    : AppTheme.success,
              ),
              tooltip: terminalController.isScriptRunning ? '停止' : '运行',
              onPressed: _run,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.lightbulb_outline, color: AppTheme.warning),
            tooltip: mode.hint,
            onPressed: () => _showHint(mode),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                if (isWide)
                  SizedBox(
                    width: 240,
                    child: FileExplorer(
                      onOpenFile: _openFile,
                      onProjectDeleted: _onProjectDeleted,
                    ),
                  ),
                Expanded(
                  child: isWide
                      ? editor
                      : Column(
                          children: [
                            Expanded(child: editor),
                            SizedBox(
                                height: toolPanelHeight, child: _rightPanel()),
                          ],
                        ),
                ),
                if (isWide) SizedBox(width: 360, child: _rightPanel()),
              ],
            ),
          ),
          if (!isWide) _bottomTabs(),
        ],
      ),
    );
  }

  Widget _bottomTabs() => BottomNavigationBar(
        currentIndex: _bottomTab,
        onTap: (index) => setState(() => _bottomTab = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.terminal), label: '终端'),
          BottomNavigationBarItem(icon: Icon(Icons.preview), label: '预览'),
          BottomNavigationBarItem(icon: Icon(Icons.folder), label: '文件'),
        ],
      );

  Widget _rightPanel() {
    switch (_bottomTab) {
      case 1:
        return WebPreview(
          key: _previewKey,
          onToggleFullscreen: _togglePreviewFullscreen,
        );
      case 2:
        return FileExplorer(
          onOpenFile: _openFile,
          onProjectDeleted: _onProjectDeleted,
        );
      default:
        return TerminalViewWidget(
          controller: AndroiPyTerminalController.instance,
        );
    }
  }

  void _togglePreviewFullscreen() {
    setState(() => _previewFullscreen = !_previewFullscreen);
  }

  void _openFile(String path) async {
    try {
      final doc = await FileService.instance.readDoc(path);
      if (!mounted) return;
      setState(() {
        _currentPath = path;
        _code = doc.content;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('无法打开文件：$error')),
      );
    }
  }

  void _onProjectDeleted(String projectPath) {
    final currentPath = _currentPath;
    if (currentPath == null || !p.isWithin(projectPath, currentPath)) return;
    setState(() {
      _currentPath = null;
      _code = "print('Hello, AndroiPy!')\n";
    });
  }

  Future<void> _run() async {
    final terminal = AndroiPyTerminalController.instance;
    if (terminal.isScriptRunning) {
      await terminal.stopScript();
      return;
    }
    try {
      final path = _currentPath ?? '${FileService.instance.root}/main.py';
      await FileService.instance.writeDoc(path, _code);
      if (!mounted) return;
      setState(() => _bottomTab = 0);
      await terminal.runPythonFile(path);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Python 执行失败：$error')),
        );
      }
    }
  }

  void _showHint(UserMode mode) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mode.hint), duration: const Duration(seconds: 3)),
    );
  }
}

/// 平板宽屏三栏布局（与 EditorPage 复用）。
class EditorScaffoldWide extends StatelessWidget {
  const EditorScaffoldWide({super.key});
  @override
  Widget build(BuildContext context) => const EditorPage();
}
