# 声轨 iOS 壳工程

把本机跑的「声轨」网页播放器装到 iPhone 上的外壳工程。用 WKWebView 加载电脑端的
`http://<局域网IP>:5000`，所以播放能力仍由电脑上的 Python 服务（musicdl）提供。

## 怎么出 ipa

推代码到 `main` 会自动跑 GitHub Actions（macos-14），产物两块：

- Actions 页面里的 `ShengGui-ipa` artifact
- Releases 里自动生成的 `ShengGui.ipa`

## 怎么装

1. Windows 装 iTunes（或 Apple Devices）+ Sideloadly
2. iPhone 连电脑，把 ipa 拖进 Sideloadly，填 Apple ID，Start
3. 手机上「设置 → 通用 → VPN与设备管理」信任开发者证书
4. iOS 16+ 还需要「设置 → 隐私与安全性 → 开发者模式」打开并重启

免费个人签名 7 天过期，到期用同样步骤重签。

## 使用

- 首次打开会让你填电脑地址，默认 `172.20.10.10:5000`
- 连不上时：长按屏幕 1.5 秒 → 修改电脑地址 / 刷新
- 电脑上的 `start.bat` 必须开着，手机和电脑同一个 Wi-Fi
