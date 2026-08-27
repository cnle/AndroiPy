import 'dart:async';
import 'package:androipy/core/models.dart';
import 'package:androipy/core/platform_channel.dart';
import 'package:androipy/python_runtime/bootstrap_manager.dart';

/// 统一 Python 运行服务：运行文件 / 启动 REPL / 启动 shell 复用同一套 pty。
class PythonRuntime {
  static final instance = PythonRuntime._();
  PythonRuntime._();

  final _boot = BootstrapManager.instance;

  /// 运行一个 .py 文件
  Future<PtySession> runFile(String filePath, {List<String> args = const []}) async {
    final cmd = _boot.pythonBin;
    final full = [filePath, ...args];
    final id = await PlatformBridge.startProcess(
      cmd: cmd,
      args: full,
      cwd: _boot.workspaceDir,
      env: _boot.env,
    );
    return PtySession(id, _filteredStream(id));
  }

  /// 启动交互式 REPL
  Future<PtySession> startRepl() async {
    final id = await PlatformBridge.startProcess(
      cmd: _boot.pythonBin,
      cwd: _boot.workspaceDir,
      env: _boot.env,
    );
    return PtySession(id, _filteredStream(id));
  }

  /// 启动 shell
  Future<PtySession> startShell() async {
    final id = await PlatformBridge.startProcess(
      cmd: _boot.bashBin,
      cwd: _boot.workspaceDir,
      env: _boot.env,
    );
    return PtySession(id, _filteredStream(id));
  }

  Stream<PtyData> _filteredStream(int id) =>
      PlatformBridge.ptyData.where((e) => e.id == id);
}

/// pip 安装封装
class PipService {
  static final instance = PipService._();
  PipService._();

  Future<PtySession> install(String name) async {
    final boot = BootstrapManager.instance;
    final id = await PlatformBridge.startProcess(
      cmd: boot.pipBin,
      args: ['install', name],
      cwd: boot.workspaceDir,
      env: boot.env,
    );
    return PtySession(id, PlatformBridge.ptyData.where((e) => e.id == id));
  }
}
