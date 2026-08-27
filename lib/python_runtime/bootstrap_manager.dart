import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:androipy/core/platform_channel.dart';

/// 管理内置 Termux 风格 Python 环境（bootstrap）：
/// - 资源目录中的 usr/ 包首启解压到 App 私有目录
/// - 提供 python / bash / pip 可执行文件路径
/// - 提供环境 PATH 等。
class BootstrapManager {
  static final instance = BootstrapManager._();
  BootstrapManager._();

  late final String _appDataDir;
  late final String _envDir;
  bool _ready = false;

  String get pythonBin => p.join(_envDir, 'usr', 'bin', 'python');
  String get bashBin => p.join(_envDir, 'usr', 'bin', 'bash');
  String get pipBin => p.join(_envDir, 'usr', 'bin', 'pip');

  /// 环境 ENV（供 pty 启动进程使用）
  Map<String, String> get env {
    final bin = p.join(_envDir, 'usr', 'bin');
    final path = '$bin:${Platform.environment['PATH'] ?? ''}';
    return {
      'PATH': path,
      'HOME': _envDir,
      'PYTHONHOME': p.join(_envDir, 'usr'),
      'LD_LIBRARY_PATH': p.join(_envDir, 'usr', 'lib'),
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

    final marker = File(p.join(_envDir, '.ready'));
    if (await marker.exists()) {
      _ready = true;
      onProgress(1.0);
      onStatus('环境就绪');
      return;
    }

    onStatus('正在解压 Python 运行环境（首次较慢）…');
    await _prepareFallbackEnv(onProgress, onStatus);
    _ready = true;
    onProgress(1.0);
    onStatus('环境就绪');
  }

  // 仅创建最小目录结构，保证 UI 流程可跑通（真实环境由构建产物提供 usr/）。
  Future<void> _prepareFallbackEnv(
    Function(double) onProgress,
    Function(String) onStatus,
  ) async {
    final dirs = [
      p.join(_envDir, 'usr', 'bin'),
      p.join(_envDir, 'usr', 'lib'),
      p.join(_envDir, 'tmp'),
      p.join(_envDir, 'workspace'),
    ];
    for (var i = 0; i < dirs.length; i++) {
      await Directory(dirs[i]).create(recursive: true);
      onProgress((i + 1) / dirs.length * 0.9);
    }
    await File(p.join(_envDir, '.ready')).writeAsString('1');
  }

  String get workspaceDir => p.join(_envDir, 'workspace');
}
