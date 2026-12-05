# Magpie 看板

Flutter 写的手机看板，直连 Magpie 自带的局域网网关（默认 `:3425`），随时查看路由与用量，不需要另开 web 服务。

## 功能

- 概览：今日调用 / 积分 / 花费 / 重试 / 取消，按小时柱状图，模型与代理排行
- 模型行标注「供应商 · 账号」，账号名默认明文，右上角眼睛按钮可一键全部打码（记忆开关状态）
- 路由：最近请求列表，含代理、供应商账号、模型、首字延迟、耗时、积分，点开看详情
- 额度：按供应商分组的额度窗口、进度、重置时间与账户余额；可拖拽排序、隐藏与恢复
- 设置：网关地址与密钥、刷新间隔（1–10 秒）、连接测试；连接后自动轮询
- 深浅色跟随系统，Android 8+ 自适应图标（含单色图层）

## 使用

电脑上打开 Magpie 的局域网共享（只监听，不新开服务）：

```sh
magpie lan on
```

也可以在 Magpie 窗口里打开 设置 › 网络与共享 › 在局域网共享。

取网关密钥：

```sh
magpie gateway-key list
```

手机安装 APK，在「设置」里填地址（如 `http://192.168.1.8:3425`，不写端口默认 3425）和网关密钥，点「保存并连接」。手机和电脑需在同一个 Wi-Fi。

## 主备地址

设置页有两个地址，共用一条网关密钥：

- **主用 · 内网地址**：如 `http://192.168.1.8:3425`，平时走这条，最快
- **备用 · 公网地址**（可留空）：如 Cloudflare 隧道的 `https://magpie.ai77.top`

主用连不上（超时、拒绝、5xx、隧道 530）时自动改用备用；之后每 30 秒在后台探测主用，一旦恢复立即切回，探测失败继续留在备用。密钥错误（401/403）不会切换地址。顶部状态会显示「已连接 · 内网」或「已连接 · 公网备用」。

用 Cloudflare 隧道时，`~/.cloudflared/config.yml` 增加一条：

```yaml
ingress:
  - hostname: astrbot.ai77.top
    service: http://localhost:6185
  - hostname: magpie.ai77.top
    service: http://localhost:3425
  - service: http_status:404
```

然后 `cloudflared tunnel route dns <隧道ID> magpie.ai77.top` 并启动隧道。

> 只读更稳妥：`magpie gateway-key add 手机 --read-only` 建一条只能读用量的密钥。
> 网关走明文 HTTP，只在可信局域网里使用。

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
dart run tool/api_smoke.dart http://127.0.0.1:3425 <密钥>
```
