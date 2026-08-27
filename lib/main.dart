import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/app/user_mode.dart';
import 'package:androipy/app/router.dart';
import 'package:androipy/python_runtime/bootstrap_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(AndroiPyApp(prefs: prefs));
}

class AppState extends ChangeNotifier {
  UserMode _userMode = UserMode.general;
  ThemeMode _themeMode = ThemeMode.dark;
  String? _githubToken;

  UserMode get userMode => _userMode;
  ThemeMode get themeMode => _themeMode;
  String? get githubToken => _githubToken;

  AppState(SharedPreferences prefs) {
    final modeIdx = prefs.getInt('user_mode') ?? 3;
    _userMode = UserMode.values[modeIdx.clamp(0, UserMode.values.length - 1)];
    final dark = prefs.getBool('dark') ?? true;
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    _githubToken = prefs.getString('github_token');
  }

  void setUserMode(UserMode mode, SharedPreferences prefs) {
    _userMode = mode;
    prefs.setInt('user_mode', mode.index);
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode, SharedPreferences prefs) {
    _themeMode = mode;
    prefs.setBool('dark', mode == ThemeMode.dark);
    notifyListeners();
  }

  void setGithubToken(String? token, SharedPreferences prefs) {
    _githubToken = token;
    if (token == null) {
      prefs.remove('github_token');
    } else {
      prefs.setString('github_token', token);
    }
    notifyListeners();
  }
}

class AndroiPyApp extends StatelessWidget {
  final SharedPreferences prefs;
  const AndroiPyApp({super.key, required this.prefs});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(prefs),
      child: Consumer<AppState>(
        builder: (ctx, state, _) {
          return MaterialApp(
            title: 'AndroiPy',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(ctx),
            darkTheme: AppTheme.dark(ctx),
            themeMode: state.themeMode,
            locale: const Locale('zh', 'CN'),
            home: const BootstrapGate(),
          );
        },
      ),
    );
  }
}

/// 首启门卫：确保 Termux 环境解压完成后再进入主界面。
class BootstrapGate extends StatefulWidget {
  const BootstrapGate({super.key});
  @override
  State<BootstrapGate> createState() => _BootstrapGateState();
}

class _BootstrapGateState extends State<BootstrapGate> {
  double _progress = 0;
  String _status = '正在初始化 Python 运行环境…';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      await BootstrapManager.instance.ensureReady(
        onProgress: (p) => setState(() => _progress = p),
        onStatus: (s) => setState(() => _status = s),
      );
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AppRouter()),
        );
      }
    } catch (e) {
      setState(() => _status = '初始化失败：$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: AppTheme.glass(),
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: AppTheme.neonButton(),
                padding: const EdgeInsets.all(16),
                child: const Icon(Icons.terminal, size: 40, color: Colors.white),
              ),
              const SizedBox(height: 24),
              const Text('AndroiPy', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(_status, style: const TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
              LinearProgressIndicator(value: _progress, color: AppTheme.primaryCyan),
            ],
          ),
        ),
      ),
    );
  }
}
