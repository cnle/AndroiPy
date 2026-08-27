import 'dart:convert';
import 'package:xterm/xterm.dart';
import 'package:androipy/core/models.dart';
import 'package:androipy/core/platform_channel.dart';
import 'package:androipy/python_runtime/python_runtime.dart';

/// 终端会话管理：连接 pty，桥接 xterm 与底层进程。
class AndroiPyTerminalController {
  final Terminal terminal;
  PtySession? _session;
  int? _id;

  AndroiPyTerminalController(this.terminal) {
    terminal.onOutput = (data) {
      _session?.write(data);
    };
  }

  Future<void> connectShell() async {
    _session = await PythonRuntime.instance.startShell();
    _id = _session!.id;
    PlatformBridge.ptyData
        .where((e) => e.id == _id)
        .listen((e) => terminal.write(utf8.decode(e.data, allowMalformed: true)));
  }

  Future<void> runPythonFile(String filePath) async {
    _session?.kill();
    _session = await PythonRuntime.instance.runFile(filePath);
    _id = _session!.id;
    PlatformBridge.ptyData
        .where((e) => e.id == _id)
        .listen((e) => terminal.write(utf8.decode(e.data, allowMalformed: true)));
  }

  void dispose() {
    _session?.kill();
  }
}
