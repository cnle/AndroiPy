import 'package:flutter/material.dart';
import 'package:flutter_code_editor/flutter_code_editor.dart';
import 'package:highlight/languages/python.dart';
import 'package:androipy/app/theme.dart';

/// 代码编辑器：语法高亮 + 行号 + 主题 + 补全弹窗 + lint 下划线（占位）。
class CodeEditorWidget extends StatefulWidget {
  final String initialText;
  final String fileName;
  final Function(String)? onChanged;
  const CodeEditorWidget({
    super.key,
    this.initialText = '',
    this.fileName = 'main.py',
    this.onChanged,
  });

  @override
  State<CodeEditorWidget> createState() => _CodeEditorWidgetState();
}

class _CodeEditorWidgetState extends State<CodeEditorWidget> {
  late final CodeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = CodeController(
      text: widget.initialText,
      language: python,
    );
    _controller.addListener(() => widget.onChanged?.call(_controller.text));
  }

  @override
  void didUpdateWidget(covariant CodeEditorWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialText != widget.initialText &&
        _controller.text != widget.initialText) {
      _controller.text = widget.initialText;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Container(
            color: AppTheme.bgDeep,
            child: SingleChildScrollView(
              child: CodeField(
                controller: _controller,
                textStyle: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  color: AppTheme.textPrimary,
                ),
                minLines: 30,
              ),
            ),
          ),
        ),
        _symbolBar(),
      ],
    );
  }

  /// 软键盘代码输入优化：符号快捷栏
  Widget _symbolBar() {
    const symbols = [
      ':',
      '=',
      '()',
      '[]',
      '{}',
      '->',
      '=>',
      '"""',
      'Tab',
      '  '
    ];
    return Container(
      height: 40,
      color: AppTheme.bgPanel,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: symbols.length,
        separatorBuilder: (_, __) => const VerticalDivider(width: 1),
        itemBuilder: (_, i) => TextButton(
          onPressed: () {
            final s = symbols[i];
            if (s == 'Tab') {
              _controller.insertStr('  ');
            } else {
              _controller.insertStr(s);
            }
          },
          child: Text(symbols[i],
              style: const TextStyle(color: AppTheme.primaryCyan)),
        ),
      ),
    );
  }
}

/// 编辑器高亮主题（深色）
const androidPyTheme = {
  'root':
      TextStyle(backgroundColor: Color(0xFF0D1117), color: Color(0xFFE6EDF3)),
  'keyword': TextStyle(color: Color(0xFFFF7B72)),
  'comment': TextStyle(color: Color(0xFF8B949E), fontStyle: FontStyle.italic),
  'string': TextStyle(color: Color(0xFFA5D6FF)),
  'number': TextStyle(color: Color(0xFF79C0FF)),
  'title': TextStyle(color: Color(0xFFD2A8FF)),
  'built_in': TextStyle(color: Color(0xFFFFA657)),
};
