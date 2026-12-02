# AndroiPy

> 运行在安卓上的开源 Python IDE —— 内置自包含 Python 环境，手机/平板都能写 Python。

AndroiPy 是一个基于 Flutter 开发的安卓应用，让用户直接在手机或平板上编写、运行 Python 代码。
它内置了 Termux 风格的 Python 运行环境（无需 root、无需额外安装 Termux），并提供了编辑器、终端、文件管理、包管理、Web 预览与 Git 集成等能力。

English: AndroiPy is an open-source Python IDE for Android, shipping a self-contained Termux-style Python runtime so you can write and run Python code on your phone or tablet without root or a separate Termux install.

---

## 特性 (Features)

- **自包含 Python 环境**：通过 Chaquopy 在 APK 中嵌入 CPython 3.11，不依赖 Termux 或解压外部 Linux rootfs。
- **代码编辑器**：语法高亮、行号、主题切换、软键盘符号栏、实时语法检查（pylsp）。
- **智能补全**：通过 LSP（pylsp）提供自动补全与函数签名提示。
- **内置终端**：xterm 风格 Python REPL；当前不是完整 Linux/bash shell。
- **Python 依赖**：兼容依赖可通过 Chaquopy 构建配置打包进 APK；运行时 `pip install` 尚未启用。
- **多文件工作区**：文件树、跨文件 import、真实目录结构。
- **Web 预览**：在应用内 WebView 预览 Flask / FastAPI 等本地服务。
- **Git 集成**：克隆仓库、提交、推送（配合 GitHub token）。
- **示例与引导**：按用户模式分组的示例库 + 新手引导。
- **响应式布局**：同时适配手机与平板。

> 当前 Python 环境提供 CPython 与标准库。需要额外第三方包时，须在构建配置中声明并重新编译 APK；这不是完整的 Termux 或 Linux 环境。

## 用户模式 (User Modes)

可在设置中切换，影响默认示例与界面提示：

| 模式 | 适用人群 |
| --- | --- |
| 初学者 / 学生 | 从零开始，循序渐进学习 Python |
| 移动开发 / 运维 | 随时随地编写脚本、跑命令、管理文件 |
| 数据科学 / AI | 使用 numpy / pandas / matplotlib 做分析 |
| 通用全功能 | 面向所有 Python 用户，功能全面 |

## 架构 (Architecture)

```
Flutter (Dart)  UI 层
   │
   ├─ 编辑器 / 终端 / 文件 / 预览 / Git  (lib/)
   │
   └─ Platform Channel  ──►  Android (Kotlin) 原生插件
                                ├─ PtyPlugin      调用嵌入式 Python / 桥接进程输出
                                └─ BootstrapPlugin 启动 Chaquopy CPython 3.11
                                       │
                                       ▼
                             APK 内的 libpython 与 Python 标准库
```

- **原生桥接**：`PtyPlugin` 将 Python 请求交给 Chaquopy，并把输出传回 Dart 层；其他进程桥接仍由 `ProcessBuilder` 处理。
- **运行环境**：`BootstrapManager` 准备 App 私有工作区；Chaquopy 在安装时提供 CPython 3.11，不再依赖 `usr.tar`。
- **LSP**：`LspClient` 以 stdio JSON-RPC 与 `pylsp` 通信，提供补全与诊断。

## 快速开始 (Getting Started)

### 环境要求

- Flutter **3.47.x**
- JDK **17**
- 主机端 Python **3.11**（供 Chaquopy 构建 Python 扩展）
- Android SDK（minSdk 24 / Android 7.0+）
- 一台安卓设备（手机或平板）或模拟器

### 本地运行

```bash
git clone https://github.com/<your-username>/AndroiPy.git
cd AndroiPy
flutter pub get
flutter run
```

### 构建 APK

```bash
# Debug 包
flutter build apk --debug

# Release 包（需自行配置签名，见下方说明）
flutter build apk --release
```

产物位于 `build/app/outputs/flutter-apk/`。

### 关于构建环境

本项目使用 Gradle Wrapper（官方 `gradle-8.14.2`），首次构建会自动下载。
国内网络较慢时，可在 `~/.gradle/init.gradle` 配置阿里云镜像：

```groovy
allprojects {
    repositories {
        maven { url 'https://maven.aliyun.com/repository/public' }
        maven { url 'https://maven.aliyun.com/repository/google' }
    }
}
```

## Release 签名

1. 生成 keystore：

   ```bash
   keytool -genkey -v -keystore android/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. 创建 `android/key.properties`（已加入 `.gitignore`，请勿提交）：

   ```properties
   storePassword=YOUR_STORE_PASSWORD
   keyPassword=YOUR_KEY_PASSWORD
   keyAlias=upload
   storeFile=upload-keystore.jks
   ```

3. 在 `android/app/build.gradle` 的 `android { }` 块中引用该签名配置，再执行 `flutter build apk --release`。

## CI

仓库内置 GitHub Actions 工作流（`.github/workflows/build-apk.yml`）：每次推送到 `main` 会自动构建 Release APK 并作为 artifact 上传，可直接下载测试。

## 路线图 (Roadmap)

- [ ] 断点调试（变量查看）
- [ ] 内置更多示例模板
- [ ] iOS / 桌面端探索（当前仅安卓）
- [ ] 更完善的 LSP 诊断与重构

## 许可证 (License)

[MIT](LICENSE) © 2026 AndroiPy Contributors
