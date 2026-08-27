import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/app/user_mode.dart';
import 'package:androipy/editor/code_editor.dart';
import 'package:androipy/editor/editor_controller.dart';
import 'package:androipy/files/file_explorer.dart';
import 'package:androipy/terminal/terminal_view.dart';
import 'package:androipy/preview/web_preview.dart';
import 'package:androipy/python_runtime/python_runtime.dart';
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
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    final mode = Provider.of<AppState>(context).userMode;
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentPath?.split('/').last ?? '未命名'),
        actions: [
          IconButton(
            icon: _running
                ? const Icon(Icons.stop, color: AppTheme.danger)
                : const Icon(Icons.play_arrow, color: AppTheme.success),
            tooltip: _running ? '停止' : '运行',
            onPressed: _running ? _stop : () => _run(),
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
                if (MediaQuery.of(context).size.width >= 720)
                  SizedBox(
                    width: 240,
                    child: FileExplorer(onOpenFile: _openFile),
                  ),
                Expanded(
                  child: CodeEditorWidget(
                    initialText: _code,
                    fileName: _currentPath?.split('/').last ?? 'main.py',
                    onChanged: (t) => _code = t,
                  ),
                ),
                if (MediaQuery.of(context).size.width >= 720)
                  SizedBox(
                    width: 360,
                    child: _rightPanel(),
                  ),
              ],
            ),
          ),
          if (MediaQuery.of(context).size.width < 720) _bottomTabs(),
        ],
      ),
    );
  }

  Widget _bottomTabs() => BottomNavigationBar(
        currentIndex: _bottomTab,
        onTap: (i) => setState(() => _bottomTab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.terminal), label: '终端'),
          BottomNavigationBarItem(icon: Icon(Icons.preview), label: '预览'),
          BottomNavigationBarItem(icon: Icon(Icons.folder), label: '文件'),
        ],
      );

  Widget _rightPanel() {
    switch (_bottomTab) {
      case 1:
        return const WebPreview();
      default:
        return const TerminalViewWidget();
    }
  }

  void _openFile(String path) async {
    final doc = await FileService.instance.readDoc(path);
    setState(() {
      _currentPath = path;
      _code = doc.content;
    });
  }

  Future<void> _run() async {
    final path = _currentPath ?? '${FileService.instance.root}/main.py';
    await FileService.instance.writeDoc(path, _code);
    setState(() => _running = true);
    try {
      final session = await PythonRuntime.instance.runFile(path);
      await session.stream.first;
    } catch (e) {
      // 运行失败已在终端输出，这里仅结束运行态
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _stop() => setState(() => _running = false);

  void _showHint(UserMode mode) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mode.hint), duration: const Duration(seconds: 3)),
    );
  }
}

/// 平板宽屏三栏布局（与 EditorPage 复用，仅宽度阈值不同已在 EditorPage 处理）。
class EditorScaffoldWide extends StatelessWidget {
  const EditorScaffoldWide({super.key});
  @override
  Widget build(BuildContext context) => const EditorPage();
}
