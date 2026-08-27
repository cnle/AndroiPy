import 'dart:async';
import 'dart:convert';
import 'package:androipy/core/models.dart';
import 'package:androipy/core/platform_channel.dart';
import 'package:androipy/python_runtime/bootstrap_manager.dart';
import 'package:androipy/lsp/lsp_models.dart';

/// Dart 侧 LSP 客户端：与内置 pylsp 通过 stdio JSON-RPC 通信。
/// 提供补全 / 诊断 / 签名提示。移动端做单实例常驻 + 防抖。
class LspClient {
  static final instance = LspClient._();
  LspClient._();

  PtySession? _session;
  final _diagController = StreamController<List<LspDiagnostic>>.broadcast();
  int _msgId = 1;
  final Map<int, Completer<dynamic>> _pending = {};

  Stream<List<LspDiagnostic>> get diagnostics => _diagController.stream;

  Future<void> initialize(String rootUri) async {
    final boot = BootstrapManager.instance;
    final id = await PlatformBridge.startProcess(
      cmd: boot.pythonBin,
      args: ['-m', 'pylsp'],
      cwd: boot.workspaceDir,
      env: boot.env,
    );
    _session = PtySession(id, PlatformBridge.ptyData.where((e) => e.id == id));
    _session!.stream.listen(_onMessage);
    await _request('initialize', {
      'rootUri': 'file://$rootUri',
      'capabilities': {
        'textDocument': {
          'completion': {'completionItem': {'snippetSupport': true}},
          'publishDiagnostics': {},
        }
      },
    });
    await _notify('initialized', {});
  }

  void _onMessage(PtyData e) {
    final text = utf8.decode(e.data, allowMalformed: true);
    for (final line in text.split('\n')) {
      if (!line.startsWith('{')) continue;
      try {
        final msg = jsonDecode(line) as Map<String, dynamic>;
        if (msg.containsKey('id') && _pending.containsKey(msg['id'])) {
          _pending[msg['id']]!.complete(msg['result']);
          _pending.remove(msg['id']);
        } else if (msg['method'] == 'textDocument/publishDiagnostics') {
          final diags = (msg['params']['diagnostics'] as List).map((d) {
            final range = d['range']['start'];
            return LspDiagnostic(
              line: range['line'],
              character: range['character'],
              message: d['message'],
              severity: _severity(d['severity']),
            );
          }).toList();
          _diagController.add(diags);
        }
      } catch (_) {}
    }
  }

  String _severity(int? s) {
    switch (s) {
      case 1:
        return 'error';
      case 2:
        return 'warning';
      default:
        return 'info';
    }
  }

  Future<dynamic> _request(String method, Map<String, dynamic> params) async {
    final id = _msgId++;
    final completer = Completer<dynamic>();
    _pending[id] = completer;
    _send({'jsonrpc': '2.0', 'id': id, 'method': method, 'params': params});
    return completer.future;
  }

  Future<void> _notify(String method, Map<String, dynamic> params) async =>
      _send({'jsonrpc': '2.0', 'method': method, 'params': params});

  void _send(Map<String, dynamic> msg) {
    final s = jsonEncode(msg);
    _session?.write('Content-Length: ${s.length}\r\n\r\n$s');
  }

  Future<List<LspCompletion>> complete(String file, int line, int character) async {
    final res = await _request('textDocument/completion', {
      'textDocument': {'uri': 'file://$file'},
      'position': {'line': line, 'character': character},
    });
    final items = (res?['items'] as List?) ?? [];
    return items
        .map((i) => LspCompletion(
              label: i['label'],
              detail: i['detail'],
            ))
        .toList();
  }

  void didChange(String file, String text) {
    _notify('textDocument/didChange', {
      'textDocument': {'uri': 'file://$file', 'version': DateTime.now().millisecondsSinceEpoch},
      'contentChanges': [
        {'text': text}
      ],
    });
  }

  void dispose() {
    _session?.kill();
    _diagController.close();
  }
}
