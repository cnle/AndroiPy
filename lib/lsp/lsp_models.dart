/// LSP 数据类型（与 pylsp 通信）
class LspPosition {
  final int line;
  final int character;
  LspPosition(this.line, this.character);
  Map<String, int> toJson() => {'line': line, 'character': character};
}

class LspDiagnostic {
  final int line;
  final int character;
  final String message;
  final String severity;
  LspDiagnostic({
    required this.line,
    required this.character,
    required this.message,
    required this.severity,
  });
}

class LspCompletion {
  final String label;
  final String? detail;
  LspCompletion({required this.label, this.detail});
}
