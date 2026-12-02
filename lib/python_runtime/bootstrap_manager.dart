import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:androipy/core/platform_channel.dart';

/// Manages the app-private Python workspace and starts its embedded CPython runtime.
class BootstrapManager {
  static final instance = BootstrapManager._();
  BootstrapManager._();

  late final String _appDataDir;
  late final String _envDir;
  bool _ready = false;

  // These are logical command paths: PtyPlugin dispatches Python to Chaquopy,
  // rather than trying to execute a missing binary from app-private storage.
  String get pythonBin => p.join(_envDir, 'usr', 'bin', 'python');
  String get bashBin => p.join(_envDir, 'usr', 'bin', 'bash');
  String get pipBin => p.join(_envDir, 'usr', 'bin', 'pip');

  Map<String, String> get env {
    final bin = p.join(_envDir, 'usr', 'bin');
    final systemPath =
        Platform.environment['PATH'] ?? '/system/bin:/system/xbin';
    return {
      'PATH': '$bin:$systemPath',
      'HOME': _envDir,
      'TMPDIR': p.join(_envDir, 'tmp'),
    };
  }

  Future<void> ensureReady({
    required Function(double) onProgress,
    required Function(String) onStatus,
  }) async {
    if (_ready) return;
    _appDataDir = await PlatformBridge.getAppDataDir();
    _envDir = p.join(_appDataDir, 'python_env');

    final dirs = [
      p.join(_envDir, 'usr', 'bin'),
      p.join(_envDir, 'tmp'),
      p.join(_envDir, 'workspace'),
    ];
    for (var i = 0; i < dirs.length; i++) {
      await Directory(dirs[i]).create(recursive: true);
      onProgress((i + 1) / (dirs.length + 1));
    }

    onStatus('正在啟動內嵌 Python 3.11…');
    await PlatformBridge.ensureBootstrap(onProgress: onProgress);
    await File(p.join(_envDir, '.ready'))
        .writeAsString('chaquopy-17.2.0-python-3.11');
    _ready = true;
    onProgress(1.0);
    onStatus('Python 環境就緒');
  }

  String get workspaceDir => p.join(_envDir, 'workspace');
}
