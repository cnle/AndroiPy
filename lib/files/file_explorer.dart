import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:androipy/app/theme.dart';
import 'package:androipy/editor/editor_controller.dart';
import 'package:androipy/terminal/terminal_controller.dart';

/// 文件樹 / 工作區 UI（玻璃面板）
class FileExplorer extends StatefulWidget {
  final Function(String)? onOpenFile;
  final Function(String)? onProjectDeleted;
  const FileExplorer({super.key, this.onOpenFile, this.onProjectDeleted});

  @override
  State<FileExplorer> createState() => _FileExplorerState();
}

class _FileExplorerState extends State<FileExplorer> {
  List<FileSystemEntity> _items = [];
  bool _loading = true;
  String? _importing;
  final Set<String> _expandedDirectories = {};
  final Map<String, Future<List<FileSystemEntity>>> _childrenCache = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  List<FileSystemEntity> _sortItems(List<FileSystemEntity> items) {
    items.sort((a, b) {
      final aIsDirectory = a is Directory;
      final bIsDirectory = b is Directory;
      if (aIsDirectory != bIsDirectory) return aIsDirectory ? -1 : 1;
      return p.basename(a.path).toLowerCase().compareTo(
            p.basename(b.path).toLowerCase(),
          );
    });
    return items;
  }

  Future<List<FileSystemEntity>> _loadChildren(String directory) {
    return _childrenCache.putIfAbsent(
      directory,
      () async => _sortItems(await FileService.instance.listDir(directory)),
    );
  }

  Future<void> _refresh() async {
    if (mounted) setState(() => _loading = true);
    _childrenCache.clear();
    final items = _sortItems(await FileService.instance.listDir(
      FileService.instance.root,
    ));
    if (!mounted) return;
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
                const Icon(Icons.folder_open,
                    color: AppTheme.primaryCyan, size: 18),
                const SizedBox(width: 8),
                const Text('工作區',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: _refresh,
                  tooltip: '重新整理',
                ),
                IconButton(
                  icon: _importing == 'file'
                      ? _progressIndicator()
                      : const Icon(Icons.file_open, size: 18),
                  onPressed: _importing == null ? _importLocalFile : null,
                  tooltip: '匯入本機檔案（不限副檔名）',
                ),
                IconButton(
                  icon: _importing == 'directory'
                      ? _progressIndicator()
                      : const Icon(Icons.drive_folder_upload, size: 18),
                  onPressed: _importing == null ? _importLocalDirectory : null,
                  tooltip: '匯入本機資料夾',
                ),
                IconButton(
                  icon: const Icon(Icons.note_add, size: 18),
                  onPressed: () => _newFile(context),
                  tooltip: '新增檔案',
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    children: _items
                        .map((item) => _buildEntry(
                              item,
                              isProjectRoot: item is Directory,
                            ))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _progressIndicator() => const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );

  Widget _buildEntry(FileSystemEntity entity, {bool isProjectRoot = false}) {
    if (entity is Directory) {
      return ExpansionTile(
        key: PageStorageKey<String>(entity.path),
        initiallyExpanded: _expandedDirectories.contains(entity.path),
        onExpansionChanged: (expanded) {
          if (expanded) {
            _expandedDirectories.add(entity.path);
          } else {
            _expandedDirectories.remove(entity.path);
          }
        },
        leading: const Icon(Icons.folder, color: AppTheme.warning, size: 18),
        title: Row(
          children: [
            Expanded(
              child: Text(
                p.basename(entity.path),
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isProjectRoot)
              PopupMenuButton<String>(
                tooltip: '專案操作',
                icon: const Icon(Icons.more_vert, size: 18),
                onSelected: (action) {
                  if (action == 'delete') _confirmDeleteProject(entity);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.redAccent),
                        SizedBox(width: 10),
                        Text('刪除專案'),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
        childrenPadding: const EdgeInsets.only(left: 16),
        children: [
          FutureBuilder<List<FileSystemEntity>>(
            future: _loadChildren(entity.path),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }
              if (snapshot.hasError) {
                return ListTile(
                  dense: true,
                  title: Text('無法讀取資料夾：${snapshot.error}',
                      style: const TextStyle(fontSize: 12)),
                );
              }
              final children = snapshot.data ?? const <FileSystemEntity>[];
              if (children.isEmpty) {
                return const ListTile(
                  dense: true,
                  title: Text('（空資料夾）', style: TextStyle(fontSize: 12)),
                );
              }
              return Column(
                children: children.map((child) => _buildEntry(child)).toList(),
              );
            },
          ),
        ],
      );
    }

    final canOpen = _isTextFile(entity.path);
    return ListTile(
      dense: true,
      leading: const Icon(Icons.insert_drive_file,
          color: AppTheme.textSecondary, size: 18),
      title: Text(
        p.basename(entity.path),
        style: TextStyle(
          fontSize: 13,
          color: canOpen ? null : AppTheme.textSecondary,
        ),
      ),
      onTap: canOpen ? () => widget.onOpenFile?.call(entity.path) : null,
    );
  }

  bool _isTextFile(String path) {
    final extension = p.extension(path).replaceFirst('.', '').toLowerCase();
    if (extension.isEmpty) return true;
    const textExtensions = {
      'py',
      'json',
      'jsonc',
      'json5',
      'jsonl',
      'yaml',
      'yml',
      'toml',
      'ini',
      'cfg',
      'conf',
      'txt',
      'md',
      'markdown',
      'csv',
      'tsv',
      'xml',
      'html',
      'htm',
      'css',
      'js',
      'mjs',
      'ts',
      'tsx',
      'jsx',
      'sh',
      'bash',
      'properties',
      'env',
      'pem',
      'crt',
      'cer',
      'sql',
      'rst',
      'log',
      'gradle',
      'kt',
      'java',
      'dart',
      'svg',
      'service',
      'desktop',
    };
    return textExtensions.contains(extension);
  }

  Future<void> _newFile(BuildContext context) async {
    final name = await _prompt(context, '新增檔案', 'example.py');
    if (name == null || name.isEmpty) return;
    await FileService.instance.createFile(FileService.instance.root, name);
    await _refresh();
  }

  Future<void> _importLocalFile() async {
    setState(() => _importing = 'file');
    try {
      final file = await FileService.instance.importLocalFile();
      if (file == null || !mounted) return;
      await _refresh();
      if (!mounted) return;
      if (_isTextFile(file.path)) widget.onOpenFile?.call(file.path);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已匯入檔案：${p.basename(file.path)}')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('匯入失敗：$error')),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = null);
    }
  }

  Future<void> _importLocalDirectory() async {
    setState(() => _importing = 'directory');
    try {
      final directory = await FileService.instance.importLocalDirectory();
      if (directory == null || !mounted) return;
      _expandedDirectories.add(directory.path);
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已匯入資料夾：${p.basename(directory.path)}')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('匯入失敗：$error')),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = null);
    }
  }

  Future<void> _confirmDeleteProject(Directory project) async {
    final runningPath = AndroiPyTerminalController.instance.activeScriptPath;
    if (runningPath != null && p.isWithin(project.path, runningPath)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('這個專案仍有程式在執行，請先停止後再刪除。')),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('刪除專案？'),
        content: Text(
          '「${p.basename(project.path)}」及其中所有檔案將永久刪除，無法復原。若其中有未儲存的編輯內容，也會一併遺失。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('永久刪除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await FileService.instance.deleteImportedProject(project.path);
      widget.onProjectDeleted?.call(project.path);
      _expandedDirectories.remove(project.path);
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已刪除專案：${p.basename(project.path)}')),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('刪除失敗：$error')),
        );
      }
    }
  }

  Future<String?> _prompt(
      BuildContext context, String title, String hint) async {
    final ctl = TextEditingController(text: hint);
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: TextField(controller: ctl),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('取消')),
          TextButton(
              onPressed: () => Navigator.pop(context, ctl.text),
              child: const Text('確定')),
        ],
      ),
    );
  }
}
