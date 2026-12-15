# hsr

`hsr` 是一列在终端中飞驰而过的微型 ASCII 高铁。它是对经典 `sl` 玩笑的现代、零依赖演绎：输入 `hsr`，看一列子弹头列车驶过，然后回到你的 shell。

![hsr 在终端中运行](screenshot.png)

## HSR 3

HSR 3 同时提供终端实现和 Flutter Android 应用：

- C++11 终端版（`hsr.cpp`、`hsr.exe`）
- Dart 终端版（`hsr.dart`）
- Flutter Android 应用（GitHub Release 中提供按 ABI 拆分的 APK）
- C++/Dart 命令行版：新增车厢长度 `-cl`、列车细节和隐藏的 `-Z186` 彩蛋
- Android 应用：设置持久化、5 种主题、液态玻璃设置页、横屏模式、列车高度位置、
  连续点击 10 次“重来”的彩蛋和可选的 CC0 列车音效

终端版本暂时没有声音；音效只包含在 Android 应用中。

最后一趟列车驶过后 `hsr` 会自动退出。按 `Ctrl+C` 可提前停止；无论哪种方式，终端都会被恢复。

## 版本号

版本号使用纯整数：`1`、`2`、`3`……每次发布版本号加一，与更新大小无关。当前版本为 `3`。

## 车型

这些车型是受真实高铁启发的 ASCII 演绎，并非精确比例图。

![hsr 的各种车型](screenshot-styles.png)

| `-y` | 车型 | 特点 |
| --- | --- | --- |
| `1` | 流线型（默认） | 原有列车，现在带有受电弓和架空接触网 |
| `2` | CR400AF 风格 | 更尖的车头、更大的驾驶室玻璃、醒目的下部涂装带 |
| `3` | CRH380A / E5 风格 | 超长低矮车头；车窗位置更靠后 |
| `4` | TGV Duplex 风格 | 高大的双层车身，两排车窗 |

车型 1 是默认车型。车型 1 是唯一带有受电弓和接触网叠加层的车型。

## 特性

- 纯 C++11，无第三方库或头文件
- 仅使用 ASCII 字符
- 列车长度随终端宽度自适应
- 通过 `-y` 选择四种列车轮廓
- 车型 1 带受电弓、架空电线和电线杆
- `-z` 会镜像列车和速度线
- 使用 `-x` 循环播放动画
- 使用 `-c` 添加客车车厢，使用 `-hc` 添加货车车厢
- 使用 `-d` 调整速度
- 可在 Termux、Linux、macOS 和 Windows 上运行
- 退出或中断时恢复光标、屏幕和终端模式
- 在可用时使用 ANSI 转义序列，旧版 Windows 控制台回退到 Win32 控制台绘制

## 构建

### Termux

```sh
pkg install clang make
cd hsr
make CXX=clang++
./hsr
```

安装到 Termux 的 `$PREFIX/bin`：

```sh
make CXX=clang++ install
hsr
```

或者使用便捷脚本，一步完成编译和安装：

```sh
bash termux/build.sh
hsr
```

### Linux / macOS

```sh
make
./hsr
sudo make install
```

在 macOS 或未配置 `c++` 的系统上，使用 `make CXX=clang++`。

`PREFIX` 默认是 `/usr/local`。在 Termux 中，环境已将 `PREFIX` 设置为 `$PREFIX`，因此 `make install` 会安装到 `$PREFIX/bin`。

### Windows

使用 MSYS2/MinGW-w64：

```powershell
g++ -std=c++11 -O2 hsr.cpp -o hsr.exe
.\hsr.exe
```

或者从 MinGW 环境使用 Makefile：

```powershell
mingw32-make
.\hsr.exe
```

推荐 Windows 10 或更高版本（Windows Terminal 或启用了 VT 的控制台）。如果无法使用 VT 序列，`hsr` 会回退到直接控制台绘制。

## 用法

```sh
hsr             # 车型 1，从右往左
hsr -y 2        # CR400AF 风格
hsr -y 3        # 长车头风格
hsr -y 4        # 双层风格
hsr -z -y 2     # 任意车型，从左往右
hsr -x 5        # 循环 5 次
hsr -c 5 -hc 5  # 加 5 节客车和 5 节货车
hsr -d 10       # 使用速度等级 10
hsr -g          # 静音开关
```

默认情况下，列车从右侧进入，从左侧驶出。`-z` 会镜像整列车和速度线，并让列车反向行驶：

![hsr -z 在终端中运行](screenshot-z.png)

### 选项

| 选项 | 说明 | 默认值 |
| --- | --- | --- |
| `-y STYLE` | 车型，`1` 到 `4` | `1` |
| `-z` | 镜像列车，改为从左往右行驶 | 关闭 |
| `-x COUNT` | 循环行驶 `COUNT` 次（`1`–`1000000000`） | `1` |
| `-c COUNT` | 在车头后添加 `COUNT` 节客车（`0`–`999`） | `0` |
| `-hc COUNT` | 在车头后添加 `COUNT` 节货车（`0`–`999`） | `0` |
| `-cl LENGTH` | 车厢长度（`8`–`999` 列） | `28` |
| `-d SPEED` | 速度等级 `1`–`10`；`5` 是原来的默认速度 | `5` |
| `-g` | 静音开关；当前版本还没有实现声音输出 | 关闭 |
| `-Z186` | 隐藏彩蛋：把 `[HSR]` 标识换成 `[Z186]` | 关闭 |

客车会先添加，然后添加货车。车厢接在主列车后面；车厢足够多时，列车会比终端还长，但会继续穿过终端。速度等级 `10` 约为默认速度的两倍，等级 `1` 约为默认速度的五分之一。

C++/Dart 终端版暂时还没有实现声音，因此 `-g` 会被接受并保留为静音开关，但暂时不会改变任何可听输出。Android 应用包含本地列车音效和自己的静音控制。

有效车型为 `1` 到 `4`。无效或缺失的参数会打印简短用法信息。最后一趟结束后程序退出。终端对于所选车型来说太小时，会切换成紧凑的单行列车。

## 实现原理

`hsr` 通过一小组车型参数程序化构建每列列车：车头长度、车窗行数、涂装图案、车身高度和车轮符号。车窗数量根据当前终端宽度选择，因此列车既能适应手机大小的 Termux 窗口，也能适应大型桌面终端。车型 1 还会绘制受电弓、接触网导线和简单的电线杆。使用 `-z` 时，列车几何结构会被镜像，而车窗、车轮和标识等可读字形会在镜像后恢复。`-c` 和 `-hc` 会在主列车后面追加独立车厢，`-x` 会重新开始每一趟动画。速度等级 `5` 保持原来的节奏；其他等级会同时缩放列车移动速度和速度线的滚动速度。

每一帧都渲染到内存中的字符画布，并作为一次屏幕更新写出。在 POSIX 系统上，程序使用 `termios` 和 `ioctl`；在 Windows 上使用控制台 API，并在可用时使用虚拟终端处理。信号处理器只设置停止标志；实际的终端恢复由主循环完成。

## Dart 命令行版与 Android 应用

Dart 命令行版使用相同的参数：

```sh
dart run hsr.dart
dart run hsr.dart -y 2 -x 3 -c 2 -hc 2 -cl 40 -d 8 -z
```

Flutter Android 源码位于 `flutter_app/`。按 ABI 构建：

```sh
cd flutter_app
flutter pub get
flutter build apk --release --split-per-abi
```

应用功能说明见 [`flutter_app/README.md`](flutter_app/README.md)。

## Termux 打包

`hsr` 尚未进入 Termux 官方仓库。`termux/build.sh` 是本地构建/安装辅助脚本，不是官方的 `termux-packages` 配方。

这个程序很适合将来打包：它没有运行时依赖，使用 `clang++` 构建，并安装为单个可执行文件 `$PREFIX/bin/hsr`。提交时需要在 [termux/termux-packages](https://github.com/termux/termux-packages) 中添加配方，包含源码归档 URL、校验和、维护者和 MIT 许可证元数据。

## 项目结构

```text
hsr/
├── hsr.cpp          # C++ 终端实现（MIT）
├── hsr.dart         # Dart 终端实现（CC BY-NC 4.0）
├── Makefile         # C++ 构建和安装
├── LICENSE          # C++ 实现的 MIT 许可证
├── LICENSE-DART     # Dart 和 Flutter 应用的 CC BY-NC 4.0
├── LICENSING.md     # 许可证范围和第三方声明
├── README.md
├── READMECN.md
├── screenshot.png
├── screenshot-z.png
├── screenshot-styles.png
├── flutter_app/     # Flutter Android 应用源码和测试
└── termux/
    └── build.sh     # Termux 本地构建/安装辅助脚本
```

## 许可证

C++ 实现使用 MIT 许可证，见 [LICENSE](LICENSE)。

Dart 实现和 Flutter Android 应用使用 Creative Commons
Attribution-NonCommercial 4.0 International（CC BY-NC 4.0）许可证，见
[LICENSE-DART](LICENSE-DART) 和 [LICENSING.md](LICENSING.md)。
