import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:androipy/python_runtime/bootstrap_manager.dart';

/// 文档模型：当前打开的文件、内容、脏标记。
class EditorDoc {
  final String path;
  String content;
  bool dirty;
  EditorDoc({required this.path, required this.content, this.dirty = false});

  String get name => p.basename(path);

  Future<void> save() async {
    await File(path).writeAsString(content);
    dirty = false;
  }
}

/// 文件服务：工作区读写、目录树、跨文件 import 解析。
class FileService {
  static final instance = FileService._();
  FileService._();

  String get root => BootstrapManager.instance.workspaceDir;

  Future<List<FileSystemEntity>> listDir(String dir) async {
    final d = Directory(dir);
    if (!await d.exists()) return [];
    return d.list().toList();
  }

  Future<EditorDoc> readDoc(String path) async {
    final content = await File(path).readAsString();
    return EditorDoc(path: path, content: content);
  }

  Future<void> writeDoc(String path, String content) async {
    await File(path).writeAsString(content);
  }

  Future<File> createFile(String dir, String name) async {
    final f = File(p.join(dir, name));
    if (!await f.exists()) await f.writeAsString('');
    return f;
  }

  Future<Directory> createDir(String parent, String name) async {
    final d = Directory(p.join(parent, name));
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<void> delete(String path) async {
    final e = FileSystemEntity.typeSync(path);
    if (e == FileSystemEntityType.directory) {
      await Directory(path).delete(recursive: true);
    } else {
      await File(path).delete();
    }
  }
}
