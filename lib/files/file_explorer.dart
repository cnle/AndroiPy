import 'dart:io';
import 'package:flutter/material.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/editor/editor_controller.dart';

/// 文件树 / 工作区 UI（玻璃面板）
class FileExplorer extends StatefulWidget {
  final Function(String)? onOpenFile;
  const FileExplorer({super.key, this.onOpenFile});

  @override
  State<FileExplorer> createState() => _FileExplorerState();
}

class _FileExplorerState extends State<FileExplorer> {
  List<FileSystemEntity> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    final items = await FileService.instance.listDir(FileService.instance.root);
    items.sort((a, b) {
      final ad = a is Directory, bd = b is Directory;
      if (ad != bd) return ad ? -1 : 1;
      return a.path.compareTo(b.path);
    });
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppTheme.glass(opacity: 0.04),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.folder_open, color: AppTheme.primaryCyan, size: 18),
                const SizedBox(width: 8),
                const Text('工作区', style: TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: _refresh,
                  tooltip: '刷新',
                ),
                IconButton(
                  icon: const Icon(Icons.note_add, size: 18),
                  onPressed: () => _newFile(context),
                  tooltip: '新建文件',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _items.length,
                    itemBuilder: (_, i) {
                      final e = _items[i];
                      final isDir = e is Directory;
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          isDir ? Icons.folder : Icons.insert_drive_file,
                          color: isDir ? AppTheme.warning : AppTheme.textSecondary,
                          size: 18,
                        ),
                        title: Text(
                          e.path.split('/').last,
                          style: const TextStyle(fontSize: 13),
                        ),
                        onTap: isDir ? null : () => widget.onOpenFile?.call(e.path),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _newFile(BuildContext context) async {
    final name = await _prompt(context, '新建文件', 'example.py');
    if (name == null || name.isEmpty) return;
    await FileService.instance.createFile(FileService.instance.root, name);
    _refresh();
  }

  Future<String?> _prompt(BuildContext context, String title, String hint) async {
    final ctl = TextEditingController(text: hint);
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctl),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(onPressed: () => Navigator.pop(context, ctl.text), child: const Text('确定')),
        ],
      ),
    );
  }
}
