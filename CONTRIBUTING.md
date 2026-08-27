# 贡献指南 (Contributing)

感谢你考虑为 **AndroiPy** 做出贡献！这是一个开源的、运行在安卓上的 Python IDE。

## 行为准则

请保持友好、尊重的沟通氛围。我们采用常见的开源社区准则。

## 如何开始

1. Fork 本仓库并克隆到本地。
2. 确保已安装：
   - Flutter **3.47.x**（或 `pubspec.yaml` 中 `environment.flutter` 指定的版本）
   - JDK **17**
   - Android SDK（minSdk 24 / Android 7.0+）
3. 安装依赖：`flutter pub get`
4. 运行：`flutter run`（连接设备或启动模拟器）

## 代码规范

- 遵循 `flutter analyze` 的检查（无 error / warning）。
- Dart 代码使用 `dart format .` 格式化。
- 提交信息清晰描述改动目的，建议采用 [Conventional Commits](https://www.conventionalcommits.org/) 风格，例如：
  - `feat: 新增断点调试面板`
  - `fix: 修复 REPL 中文编码问题`
  - `docs: 完善 README 构建章节`

## 提交 Pull Request

1. 从 `main` 分支切出特性分支：`git checkout -b feat/your-feature`。
2. 完成改动并通过本地校验。
3. 推送到你的 Fork 并发起 PR，描述改动内容与测试方式。
4. CI（GitHub Actions）会自动构建 APK，请确保通过。

## 报告问题

请通过 GitHub Issues 提交 bug 或功能建议，并尽量包含：

- 设备型号与安卓版本
- AndroiPy 版本
- 复现步骤与预期/实际表现
- 相关日志（终端输出、崩溃信息）

## 目录结构概览

```
lib/
  app/            应用入口、主题、路由、用户模式
  core/           数据模型、原生桥接
  editor/         代码编辑器、补全、运行控制
  terminal/       内置终端 (xterm + 原生 pty)
  lsp/            pylsp 语言服务客户端
  python_runtime/ 运行环境 bootstrap 与 Python 进程管理
  git/            Git / GitHub 集成
  files/          文件浏览器与工作区
  preview/        Web 服务预览 (WebView)
  examples/       示例库与新手引导
android/          Android 原生工程 (Kotlin 插件: pty / bootstrap)
web/              项目介绍静态网页
```

再次感谢你的参与！
