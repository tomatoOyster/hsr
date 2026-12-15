// Copyright (c) 2026 Zavier.
// Licensed under CC BY-NC 4.0. See LICENSE-DART in the repository root.

import 'package:material_ui/material_ui.dart';

const int kAgreementVersion = 2;

const String kAgreementText = '''
生效日期：2026年12月16日
开发者：Zavier

欢迎使用 HSR（Android 包名：com.tomatooyster.hsr，以下简称“本软件”）。本协议是你与开发者之间关于安装、使用本软件官方 Android 版本的约定。安装、启动或使用本软件，即表示你已阅读并同意本协议；如不同意，请停止使用并卸载。

1. 软件说明

本软件是一款在本地运行的 ASCII 高铁动画展示与播放工具，主要用于娱乐和视觉效果展示。

本软件不是任何铁路运营方的官方产品，与铁路运营方无关联，也不提供列车时刻、票务、导航、列车控制或安全信息。本软件不得用于驾驶、调度、运营或其他安全关键用途。“HSR”名称仅用于标识本软件。

2. 官方渠道

本软件的官方发布渠道为：
官方网站：https://hfsdr.cn
官方仓库：https://github.com/tomatoOyster/hsr
Release 发布页：https://github.com/tomatoOyster/hsr/releases

请从上述官方渠道获取本软件。第三方修改版、非官方渠道版本或从其他来源获得的安装包，其功能和安全性不在开发者控制范围内，开发者不对其负责。

3. 授权与开源

本软件的 C++ 实现及其相关构建文件依据 MIT License 提供。Dart 实现和 Flutter Android 应用依据 Creative Commons Attribution-NonCommercial 4.0 International（CC BY-NC 4.0）提供；分发或修改这些内容时，请遵守相应的署名、非商业使用和许可声明要求。两种许可证的适用范围见仓库中的 LICENSING.md。

官方 APK 可免费安装和使用；除适用法律允许的情形外，不得将本软件或其改编材料用于商业目的。当前版本没有账号、广告和内购功能。

第三方组件、字体、图标及音效分别适用其自身许可证。当前音效为 Joseph Sardin / BigSoundBank 的 “High-speed train (passage) #2”，采用 CC0 1.0 授权。

4. 使用规则

使用本软件时，你应当：
- 遵守适用法律法规，不得利用本软件从事违法活动或侵害他人合法权益；
- 不得冒充铁路运营方、开发者或本软件的官方版本；
- 不得将本软件用于要求高可靠性的安全关键场景；
- 不得通过篡改、伪造或误导性方式声称自己是本软件的官方发布者。

5. 数据与隐私

当前官方版本：
- 不需要注册账号，不采集姓名、手机号、邮箱等个人身份信息；
- 不包含广告、统计或第三方追踪 SDK；
- 不向服务器上传使用数据；
- 不申请网络权限，不需要联网即可使用。

本软件只会在你的设备本地保存应用设置，例如主题、控制栏位置、声音开关、车型、速度等。你可以在系统设置中清除应用数据，或卸载本软件来删除这些本地设置。

如果未来版本增加联网、账号或其他数据处理功能，开发者会相应更新本协议和隐私说明。

6. 知识产权

本软件的 C++ 实现适用 MIT License；Dart 实现和 Flutter Android 应用适用 CC BY-NC 4.0。音效及其他第三方素材适用各自的许可证。除开源代码和第三方素材外，本软件的界面、文字及相关内容的相关权利归开发者或相应权利人所有。

本协议不授予你使用开发者名称、商标或标识的权利，但为说明本软件来源而进行合理、真实的说明除外。

7. 更新与协议变更

开发者可能发布功能更新、修复版本或新的用户协议版本。当前版本不会强制自动更新。

如本协议发生重要变更，开发者应通过应用内说明、更新日志或其他合理方式提示。变更后的协议自其标明的生效日期起适用。

8. 免责声明与责任限制

本软件按“现状”提供。开发者不保证本软件在所有设备、系统版本或分辨率下都能无中断、无错误地运行，也不保证声音效果、动画显示在每台设备上完全相同。

因你主动清除应用数据、卸载软件、更换设备、系统升级或删除本地文件造成的设置丢失，开发者不承担责任；法律另有规定的除外。

在法律允许的最大范围内，开发者不对因使用或无法使用本软件产生的间接损失、数据损失或设备问题承担责任。因开发者故意、重大过失、人身损害，或法律规定不得限制的责任，不适用上述限制。

如你所在地区的消费者保护法律赋予你不可排除的权利，该等权利不受本协议影响。

9. 适用法律与争议

本协议适用中华人民共和国大陆地区法律。

因本协议产生的争议，双方应先友好协商；协商不成的，可向开发者住所地有管辖权的人民法院寻求解决。

10. 联系方式

如你对本软件或本协议有疑问，可以通过以下方式联系开发者：
官方网站：https://hfsdr.cn
GitHub Issues：https://github.com/tomatoOyster/hsr/issues
''';

Future<bool?> showHsrAgreementDialog(
  BuildContext context, {
  bool firstRun = false,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: !firstRun,
    builder: (BuildContext dialogContext) {
      final dialog = AlertDialog(
        title: const Text('HSR 用户协议'),
        scrollable: true,
        content: const Text(kAgreementText),
        actions: <Widget>[
          if (firstRun) ...<Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('不同意'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('同意并继续'),
            ),
          ] else
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('关闭'),
            ),
        ],
      );
      if (!firstRun) {
        return dialog;
      }
      return PopScope(canPop: false, child: dialog);
    },
  );
}
