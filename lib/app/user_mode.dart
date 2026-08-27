/// 目标用户模式：可在设置中切换，影响默认示例与 UI 提示。
enum UserMode {
  beginner('初学者 / 学生', '从零开始，循序渐进学习 Python'),
  devops('移动开发 / 运维', '随时随地编写脚本、跑命令、管理文件'),
  datascience('数据科学 / AI', '使用 numpy / pandas / matplotlib 做分析'),
  general('通用全功能', '面向所有 Python 用户，功能全面');

  final String label;
  final String desc;
  const UserMode(this.label, this.desc);
}

/// 各模式对应的欢迎提示与默认入口示例类别
extension UserModeMeta on UserMode {
  String get hint {
    switch (this) {
      case UserMode.beginner:
        return '试着运行第一个程序，让 "Hello, AndroiPy!" 出现在终端里 🚀';
      case UserMode.devops:
        return '打开终端，执行 shell 命令或运行你的运维脚本。';
      case UserMode.datascience:
        return '新建 notebook 风格的脚本，导入 numpy / pandas 开始分析。';
      case UserMode.general:
        return '选择示例或新建文件，开始你的 Python 之旅。';
    }
  }
}
