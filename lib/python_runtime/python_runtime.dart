import 'dart:async';
import 'package:androipy/core/models.dart';
import 'package:androipy/core/platform_channel.dart';
import 'package:androipy/python_runtime/bootstrap_manager.dart';

/// Python script and REPL sessions backed by the embedded Chaquopy interpreter.
class PythonRuntime {
  static final instance = PythonRuntime._();
  PythonRuntime._();

  final _boot = BootstrapManager.instance;

  Future<PtySession> runFile(String filePath,
      {List<String> args = const []}) async {
    final id = await PlatformBridge.startProcess(
      cmd: _boot.pythonBin,
      args: [filePath, ...args],
      cwd: _boot.workspaceDir,
      env: {..._boot.env, 'AW_NO_BROWSER': '1'},
    );
    return PtySession(id, PlatformBridge.streamForProcess(id));
  }

  Future<PtySession> startRepl() async {
    final id = await PlatformBridge.startProcess(
      cmd: _boot.pythonBin,
      cwd: _boot.workspaceDir,
      env: _boot.env,
    );
    return PtySession(id, PlatformBridge.streamForProcess(id));
  }

  /// The terminal is a Python REPL; Android does not provide a bundled bash.
  Future<PtySession> startShell() => startRepl();
}

/// Chaquopy packages dependencies into the APK at build time. Runtime pip
/// installation is not enabled by this embedded interpreter.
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
    return PtySession(id, PlatformBridge.streamForProcess(id));
  }
}
