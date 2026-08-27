import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/app/user_mode.dart';
import 'package:androipy/editor/code_editor.dart';
import 'package:androipy/main.dart';

class Example {
  final String title;
  final String desc;
  final String code;
  final UserMode mode;
  Example({required this.title, required this.desc, required this.code, required this.mode});
}

/// 按用户模式分组的示例库
final List<Example> examples = [
  Example(
    title: '第一个程序',
    desc: '打印 Hello, AndroiPy!',
    mode: UserMode.beginner,
    code: "print('Hello, AndroiPy!')\n",
  ),
  Example(
    title: '猜数字',
    desc: 'while 循环与小练习',
    mode: UserMode.beginner,
    code: "import random\nn = random.randint(1, 10)\nprint('我想到的数是', n)\n",
  ),
  Example(
    title: '文件批量重命名',
    desc: '遍历目录处理文件',
    mode: UserMode.devops,
    code: "import os\nfor f in os.listdir('.'):\n    print(f)\n",
  ),
  Example(
    title: '端口扫描练习',
    desc: 'socket 网络 IO',
    mode: UserMode.devops,
    code: "import socket\ns = socket.socket()\nprint('socket ok')\n",
  ),
  Example(
    title: 'numpy 数组',
    desc: '科学计算入门',
    mode: UserMode.datascience,
    code: "import numpy as np\nprint(np.arange(10).reshape(2, 5))\n",
  ),
  Example(
    title: 'matplotlib 绘图',
    desc: '绘制简单折线',
    mode: UserMode.datascience,
    code: "import matplotlib.pyplot as plt\nplt.plot([1, 2, 3], [1, 4, 9])\nplt.show()\n",
  ),
  Example(
    title: 'Flask Web 服务',
    desc: '运行后可在预览页查看',
    mode: UserMode.general,
    code: "from flask import Flask\napp = Flask(__name__)\n@app.route('/')\ndef hi():\n    return 'Hello from AndroiPy'\napp.run(port=5000)\n",
  ),
  Example(
    title: '多线程',
    desc: '并发基础',
    mode: UserMode.general,
    code: "import threading\n\ndef job():\n    print('running')\n\nthreading.Thread(target=job).start()\n",
  ),
];

class ExampleLibraryPage extends StatelessWidget {
  const ExampleLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = Provider.of<AppState>(context).userMode;
    final list = examples.where((e) => e.mode == mode || mode == UserMode.general).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('示例与模板')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 280,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.4,
        ),
        itemCount: list.length,
        itemBuilder: (_, i) {
          final ex = list[i];
          return InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => ExampleView(ex)),
            ),
            child: Container(
              decoration: AppTheme.glass(opacity: 0.05),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ex.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(ex.desc, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                  const Spacer(),
                  const Text('点击查看代码 →', style: TextStyle(color: AppTheme.primaryCyan, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class ExampleView extends StatelessWidget {
  final Example ex;
  const ExampleView(this.ex, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(ex.title)),
      body: CodeEditorWidget(initialText: ex.code, fileName: '${ex.title}.py'),
    );
  }
}
