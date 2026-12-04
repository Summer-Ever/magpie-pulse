# Magpie 看板

Flutter 写的手机看板，连接 Magpie 自带的 web 服务，随时查看路由与用量。

## 功能

- 概览：今日调用 / 积分 / 花费 / 重试 / 取消，按小时柱状图，模型与代理排行
- 路由：最近请求列表，含代理、供应商账号、模型、首字延迟、耗时、积分，点开看详情
- 额度：按供应商分组的额度窗口、进度、重置时间与账户余额
- 设置：地址与密钥、刷新间隔（1–10 秒）、连接测试；连接后自动轮询
- 深浅色跟随系统，Android 8+ 自适应图标（含单色图层）

## 使用

电脑上启动 Magpie web 服务（局域网可见）：

```sh
set MAGPIE_WEB_KEY=你的密钥
magpie web --lan --no-open --addr 0.0.0.0:8100
```

手机安装 APK，在「设置」里填地址（如 `http://192.168.1.8:8100`）和上一步的密钥，点「保存并连接」。

> 注意：Magpie web 是明文 HTTP、同一 Wi-Fi 内可访问，只在可信网络里使用。

## 构建

```sh
flutter pub get
flutter test
flutter build apk --release
```

APK 输出在 `build/app/outputs/flutter-apk/app-release.apk`。

应用图标由 `tool/make_icons.py` 从 `assets/icon/` 下的原图生成，重新生成：

```sh
python tool/make_icons.py
```

`tool/api_smoke.dart` 是桌面端的接口冒烟脚本：

```sh
dart run tool/api_smoke.dart http://127.0.0.1:8100 <密钥>
```
