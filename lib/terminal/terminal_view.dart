import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/terminal/terminal_controller.dart';

/// 终端 UI：xterm 渲染，连接 pty 会话
class TerminalViewWidget extends StatefulWidget {
  const TerminalViewWidget({super.key});

  @override
  State<TerminalViewWidget> createState() => _TerminalViewWidgetState();
}

class _TerminalViewWidgetState extends State<TerminalViewWidget> {
  late final AndroiPyTerminalController _ctrl;
  late final Terminal _terminal;

  @override
  void initState() {
    super.initState();
    _terminal = Terminal(maxLines: 5000);
    _ctrl = AndroiPyTerminalController(_terminal);
    _ctrl.connectShell();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.bgDeep,
      child: TerminalView(
        _terminal,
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
    );
  }
}
