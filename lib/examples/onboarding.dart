import 'package:flutter/material.dart';
import 'package:androipy/app/theme.dart';

/// 新手引导流程（分步：环境初始化 → 写第一段代码 → 运行 → 装库）
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _steps = const [
    ('1. 初始化环境', '首次启动已内置 Python 3.11 运行环境，无需安装 Termux。'),
    ('2. 编写代码', '在编辑器中写 Python，支持语法高亮与智能补全。'),
    ('3. 运行', '点击右上角运行按钮，在底部终端查看输出。'),
    ('4. 安装库', '在终端使用 pip install 安装第三方库，随用随装。'),
  ];
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final s = _steps[_i];
    return Scaffold(
      body: Center(
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(28),
          decoration: AppTheme.glass(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(decoration: AppTheme.neonButton(), padding: const EdgeInsets.all(14),
                child: const Icon(Icons.rocket_launch, color: Colors.white, size: 30)),
              const SizedBox(height: 20),
              Text(s.$1, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              Text(s.$2, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('跳过')),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryCyan),
                    onPressed: () {
                      if (_i < _steps.length - 1) {
                        setState(() => _i++);
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    child: Text(_i < _steps.length - 1 ? '下一步' : '开始'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
