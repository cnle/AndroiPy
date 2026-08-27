import 'package:androipy/core/models.dart';
import 'package:androipy/core/platform_channel.dart';
import 'package:androipy/python_runtime/bootstrap_manager.dart';

/// Git 服务：封装 commit / pull / clone，底层调用内置环境里的 git 二进制。
class GitService {
  static final instance = GitService._();
  GitService._();

  Future<PtySession> clone(String url, String token, String target) async {
    final boot = BootstrapManager.instance;
    final authUrl = url.replaceFirst('https://', 'https://$token@');
    final id = await PlatformBridge.startProcess(
      cmd: '${boot.env['PATH']!.split(':').first}/git',
      args: ['clone', authUrl, target],
      cwd: boot.workspaceDir,
      env: boot.env,
    );
    return PtySession(id, PlatformBridge.ptyData.where((e) => e.id == id));
  }

  Future<PtySession> commitAndPush(String message) async {
    final boot = BootstrapManager.instance;
    final git = '${boot.env['PATH']!.split(':').first}/git';
    final id = await PlatformBridge.startProcess(
      cmd: git,
      args: ['-c', 'user.email=androipy@local', '-c', 'user.name=AndroiPy',
             'commit', '-am', message, '&&', git, 'push'],
      cwd: boot.workspaceDir,
      env: boot.env,
    );
    return PtySession(id, PlatformBridge.ptyData.where((e) => e.id == id));
  }
}
