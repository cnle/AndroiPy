import 'dart:async';
import 'package:flutter/services.dart';
import 'package:androipy/core/models.dart';

class PlatformBridge {
  static const _pty = MethodChannel('com.androipy/pty');
  static const _boot = MethodChannel('com.androipy/bootstrap');

  static final _dataController = StreamController<PtyData>.broadcast();
  static final Map<int, StreamController<PtyData>> _sessionControllers = {};
  static final Map<int, List<PtyData>> _pendingData = {};
  static bool _listening = false;

  static Stream<PtyData> get ptyData => _dataController.stream;

  /// Creates a single-consumer stream and replays events received before it was requested.
  static Stream<PtyData> streamForProcess(int id) {
    final controller = StreamController<PtyData>();
    _sessionControllers[id] = controller;
    final buffered = _pendingData.remove(id) ?? const <PtyData>[];
    for (final event in buffered) {
      if (event.kind == 'done') {
        controller.close();
        _sessionControllers.remove(id);
        break;
      }
      controller.add(event);
    }
    return controller.stream;
  }

  static void _ensureListening() {
    if (_listening) return;
    _listening = true;
    _pty.setMethodCallHandler((call) async {
      if (call.method == 'onData') {
        final id = call.arguments['id'] as int;
        final kind = call.arguments['kind'] as String;
        final data = call.arguments['data'] as Uint8List;
        final event = PtyData(id: id, kind: kind, data: data);
        _dataController.add(event);

        final controller = _sessionControllers[id];
        if (controller != null) {
          if (kind == 'done') {
            controller.close();
            _sessionControllers.remove(id);
          } else {
            controller.add(event);
          }
        } else {
          final pending = _pendingData.putIfAbsent(id, () => <PtyData>[]);
          if (pending.length < 512) pending.add(event);
        }
      }
      return null;
    });
  }

  static Future<int> startProcess({
    required String cmd,
    List<String> args = const [],
    required String cwd,
    Map<String, String> env = const {},
  }) async {
    _ensureListening();
    final id = await _pty.invokeMethod<int>('start', {
      'cmd': cmd,
      'args': args,
      'cwd': cwd,
      'env': env,
    });
    return id!;
  }

  static Future<void> writeToProcess(int id, Uint8List data) async {
    await _pty.invokeMethod('write', {'id': id, 'data': data});
  }

  static Future<void> resizeProcess(int id, int cols, int rows) async {
    await _pty.invokeMethod('resize', {'id': id, 'cols': cols, 'rows': rows});
  }

  static Future<void> killProcess(int id) async {
    await _pty.invokeMethod('kill', {'id': id});
    _sessionControllers.remove(id)?.close();
    _pendingData.remove(id);
  }

  static Future<String> getAppDataDir() async {
    final dir = await _boot.invokeMethod<String>('getDataDir');
    return dir!;
  }

  static Future<void> ensureBootstrap(
      {required Function(double) onProgress}) async {
    await _boot.invokeMethod('ensureBootstrap');
    onProgress(1.0);
  }

  static Future<String> getBootstrapVersion() async {
    final v = await _boot.invokeMethod<String>('getVersion');
    return v ?? '0';
  }
}
