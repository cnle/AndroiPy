import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/terminal/terminal_controller.dart';

/// Terminal UI attached to the app-wide Python session.
class TerminalViewWidget extends StatelessWidget {
  final AndroiPyTerminalController controller;

  const TerminalViewWidget({super.key, required this.controller});

  Future<void> _createTerminal(BuildContext context) async {
    if (controller.isScriptRunning) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('新建終端？'),
          content: const Text('目前的腳本仍在執行。新建終端會停止它並清空目前輸出。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('停止並新建'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    await controller.newTerminal();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 40,
          child: Row(
            children: [
              const SizedBox(width: 12),
              const Icon(Icons.terminal, size: 18, color: AppTheme.primaryCyan),
              const SizedBox(width: 8),
              const Expanded(child: Text('終端')),
              IconButton(
                tooltip: '新建終端',
                visualDensity: VisualDensity.compact,
                onPressed: () => _createTerminal(context),
                icon: const Icon(Icons.add, size: 20),
              ),
              AnimatedBuilder(
                animation: controller,
                builder: (context, _) => IconButton(
                  tooltip: controller.isScriptRunning ? '停止腳本' : '目前沒有執行中的腳本',
                  visualDensity: VisualDensity.compact,
                  onPressed:
                      controller.isScriptRunning ? controller.stopScript : null,
                  icon: const Icon(Icons.stop, size: 19),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
        Expanded(
          child: Container(
            color: AppTheme.bgDeep,
            child: TerminalView(
              controller.terminal,
              theme: const TerminalTheme(
                background: AppTheme.bgDeep,
                foreground: AppTheme.textPrimary,
                cursor: AppTheme.primaryCyan,
                selection: AppTheme.primaryBlue,
                searchHitBackground: AppTheme.warning,
                searchHitBackgroundCurrent: AppTheme.danger,
                searchHitForeground: Colors.black,
                black: Colors.black,
                red: AppTheme.danger,
                green: AppTheme.success,
                yellow: AppTheme.warning,
                blue: AppTheme.info,
                magenta: Colors.purple,
                cyan: AppTheme.primaryCyan,
                white: Colors.white,
                brightBlack: Colors.grey,
                brightRed: Colors.redAccent,
                brightGreen: Colors.greenAccent,
                brightYellow: Colors.yellowAccent,
                brightBlue: Colors.blueAccent,
                brightMagenta: Colors.purpleAccent,
                brightCyan: AppTheme.primaryCyan,
                brightWhite: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
