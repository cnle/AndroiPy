import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:xterm/xterm.dart';
import 'package:androipy/core/models.dart';
import 'package:androipy/preview/preview_service.dart';
import 'package:androipy/python_runtime/python_runtime.dart';

/// Shared terminal manager. It survives editor subpage rebuilds so a server
/// script keeps running while the user switches between the app's tabs.
class AndroiPyTerminalController extends ChangeNotifier {
  static final AndroiPyTerminalController instance =
      AndroiPyTerminalController._(Terminal(maxLines: 5000));

  final Terminal terminal;
  PtySession? _session;
  StreamSubscription<PtyData>? _subscription;
  Future<void> _ready = Future<void>.value();
  bool _scriptRunning = false;
  bool _stopRequested = false;
  String? _activeScriptPath;

  bool get isScriptRunning => _scriptRunning;
  String? get activeScriptPath => _activeScriptPath;

  AndroiPyTerminalController._(this.terminal) {
    terminal.onOutput = (data) {
      _session?.write(data);
    };
    _ready = _startShell();
  }

  Future<void> _startShell() async {
    try {
      final session = await PythonRuntime.instance.startShell();
      _session = session;
      _listen(session, isScript: false);
    } catch (error) {
      terminal.write('\r\n[AndroiPy] 無法啟動 Python 終端：$error\r\n');
    }
  }

  void _listen(PtySession session, {required bool isScript}) {
    _subscription?.cancel();
    _subscription = session.stream.listen(
      _renderData,
      onError: (Object error) {
        terminal.write('\r\n[AndroiPy] 程序錯誤：$error\r\n');
      },
      onDone: () {
        if (_session?.id != session.id) return;
        _session = null;
        if (isScript) {
          _scriptRunning = false;
          _activeScriptPath = null;
          PreviewService.instance.reset();
          terminal.write(_stopRequested
              ? '\r\n[AndroiPy] 已停止。\r\n'
              : '\r\n[AndroiPy] 程式已結束。\r\n');
          _stopRequested = false;
          notifyListeners();
        }
      },
    );
  }

  void _renderData(PtyData event) {
    final text = utf8.decode(event.data, allowMalformed: true);
    PreviewService.instance.observeOutput(text);
    terminal.write(text);
  }

  Future<void> runPythonFile(String filePath) async {
    await _ready;
    await _stopCurrentSession();
    terminal.write('\r\n[AndroiPy] 執行：$filePath\r\n');
    _activeScriptPath = filePath;
    _scriptRunning = true;
    _stopRequested = false;
    notifyListeners();

    try {
      final session = await PythonRuntime.instance.runFile(filePath);
      _session = session;
      _listen(session, isScript: true);
    } catch (error) {
      _scriptRunning = false;
      _activeScriptPath = null;
      PreviewService.instance.reset();
      terminal.write('[AndroiPy] 啟動失敗：$error\r\n');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> stopScript() async {
    if (!_scriptRunning) return;
    _stopRequested = true;
    terminal.write('\r\n[AndroiPy] 正在停止程式…\r\n');
    await _stopCurrentSession();
  }

  /// Starts a fresh interactive Python terminal. The caller should warn before
  /// invoking this while a long-running script is active.
  Future<void> newTerminal() async {
    await _ready;
    await _stopCurrentSession();
    terminal.buffer.clear();
    _ready = _startShell();
    await _ready;
  }

  Future<void> _stopCurrentSession() async {
    final session = _session;
    _session = null;
    final subscription = _subscription;
    _subscription = null;
    if (_scriptRunning) {
      _scriptRunning = false;
      _activeScriptPath = null;
      PreviewService.instance.reset();
      notifyListeners();
    }
    await subscription?.cancel();
    if (session != null) {
      await session.kill();
    }
  }
}
