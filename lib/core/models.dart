import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:androipy/core/platform_channel.dart';

class PtySession {
  final int id;
  final Stream<PtyData> stream;
  PtySession(this.id, this.stream);

  void write(String text) =>
      PlatformBridge.writeToProcess(id, Uint8List.fromList(utf8.encode(text)));
  void writeBytes(Uint8List bytes) => PlatformBridge.writeToProcess(id, bytes);
  Future<void> resize(int cols, int rows) =>
      PlatformBridge.resizeProcess(id, cols, rows);
  Future<void> kill() => PlatformBridge.killProcess(id);
}

class WorkspaceFile {
  final String name;
  final String path;
  final bool isDir;
  final int size;
  WorkspaceFile({
    required this.name,
    required this.path,
    required this.isDir,
    this.size = 0,
  });
}

class DiagnosticItem {
  final String file;
  final int line;
  final int character;
  final String message;
  final String severity;
  DiagnosticItem({
    required this.file,
    required this.line,
    required this.character,
    required this.message,
    required this.severity,
  });
}

class CompletionItem {
  final String label;
  final String? detail;
  final String? kind;
  CompletionItem({required this.label, this.detail, this.kind});
}

class PtyData {
  final int id;
  final String kind; // 'out' | 'err'
  final Uint8List data;
  PtyData({required this.id, required this.kind, required this.data});
}
