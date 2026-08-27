import 'package:flutter/material.dart';
import 'package:androipy/editor/editor_scaffold.dart';
import 'package:androipy/examples/example_library.dart';
import 'package:androipy/settings/settings_page.dart';

/// 响应式布局工具：平板（宽屏）走三栏，手机走底部 Tab。
class Responsive {
  static bool isWide(BuildContext context) =>
      MediaQuery.of(context).size.width >= 720;

  static int get kHomeIndex => 0;
}

/// 主路由：根据宽度切换布局
class AppRouter extends StatelessWidget {
  final int initialIndex;
  const AppRouter({super.key, this.initialIndex = 0});

  @override
  Widget build(BuildContext context) {
    if (Responsive.isWide(context)) {
      return const EditorScaffoldWide();
    }
    return const AppTabScaffold();
  }
}

class AppTabScaffold extends StatefulWidget {
  const AppTabScaffold({super.key});
  @override
  State<AppTabScaffold> createState() => _AppTabScaffoldState();
}

class _AppTabScaffoldState extends State<AppTabScaffold> {
  int _index = 0;
  final _pages = const [
    EditorPage(),
    ExampleLibraryPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.code), label: '编辑器'),
          NavigationDestination(icon: Icon(Icons.library_books), label: '示例'),
          NavigationDestination(icon: Icon(Icons.settings), label: '设置'),
        ],
      ),
    );
  }
}
