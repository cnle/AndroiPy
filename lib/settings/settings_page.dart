import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:androipy/app/theme.dart';
import 'package:androipy/app/user_mode.dart';
import 'package:androipy/main.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) => setState(() => _prefs = p));
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final prefs = _prefs;
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('目标用户模式'),
          ...UserMode.values.map((m) => RadioListTile<UserMode>(
                title: Text(m.label),
                subtitle: Text(m.desc, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                value: m,
                groupValue: state.userMode,
                activeColor: AppTheme.primaryCyan,
                onChanged: prefs == null ? null : (v) => state.setUserMode(v!, prefs),
              )),
          const Divider(),
          _sectionTitle('外观'),
          SwitchListTile(
            title: const Text('深色模式'),
            value: state.themeMode == ThemeMode.dark,
            activeColor: AppTheme.primaryCyan,
            onChanged: prefs == null
                ? null
                : (v) => state.setThemeMode(v ? ThemeMode.dark : ThemeMode.light, prefs),
          ),
          const Divider(),
          _sectionTitle('GitHub 令牌'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              obscureText: true,
              decoration: const InputDecoration(
                hintText: '粘贴 Personal Access Token',
                hintStyle: TextStyle(color: AppTheme.textSecondary),
              ),
              onSubmitted: prefs == null
                  ? null
                  : (t) => state.setGithubToken(t.isEmpty ? null : t, prefs),
            ),
          ),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('令牌仅保存在本机，用于克隆私有仓库与推送。',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppTheme.primaryCyan),
            title: const Text('关于 AndroiPy'),
            subtitle: const Text('安卓上的开源 Python IDE · v0.1.0'),
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
        child: Text(t, style: const TextStyle(color: AppTheme.primaryCyan, fontWeight: FontWeight.w600)),
      );
}
