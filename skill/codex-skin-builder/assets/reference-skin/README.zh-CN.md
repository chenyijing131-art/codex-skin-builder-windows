# Codex 派蒙星愿主题（Windows）

一套以派蒙、星愿天穹与深色工作台为视觉核心的 Codex Windows 桌面皮肤。主视觉使用 1890×832、约 24 FPS 的高质量循环 WebP，放大派蒙主体并让四张浅色玻璃建议卡叠放在主视觉下缘；侧边栏、项目选择器、输入框和任务内容仍保留 Codex 原生 DOM 与交互。主题不会向 Codex 的独立桌宠叠层铺设背景，避免方形背景占用桌面空间。

皮肤通过仅监听 `127.0.0.1` 的 Chromium DevTools Protocol 注入，不修改 Microsoft Store/MSIX 安装目录，也不修改或解包 app.asar。商店稳定版不开放主窗口开发者工具，因此启用时需要重启一次。

## 系统要求

- Windows 10/11。
- Windows PowerShell 5.1 或更高版本。
- Node.js 18 或更高版本。安装器会依次检查显式环境变量、系统 PATH 与 Codex 工作区运行时缓存。
- 已安装并至少运行过一次 Codex Windows 桌面版。

## 安装

最简单的方式是双击：

~~~text
install-windows.cmd
~~~

也可以在 PowerShell 中执行：

~~~powershell
Set-ExecutionPolicy -Scope Process Bypass -Force
.\scripts\install-paimon-starlight-skin.ps1
~~~

安装器会：

- 将完整主题复制到 %USERPROFILE%\.codex\skills\codex-paimon-starlight-skin。
- 备份并写入本主题负责的 Codex 外观配置键。
- 在桌面创建 Codex 派蒙星愿主题.lnk 与 Codex 派蒙星愿主题 - Restore.lnk。
- 不自动关闭或重启当前 Codex。

## 启用

保存当前工作后，双击桌面的 Codex 派蒙星愿主题。脚本会在明确使用 `-RestartExisting` 的情况下结束当前 Codex，通过 Windows 商店应用 AUMID 激活器重新启动，并仅在 `127.0.0.1:9347` 开放调试端口。注入器会在页面切换与渲染器刷新后重新应用主题。

手动启用：

~~~powershell
& "$HOME\.codex\skills\codex-paimon-starlight-skin\scripts\start-paimon-starlight-skin.ps1" -RestartExisting
~~~

## 验证

~~~powershell
& "$HOME\.codex\skills\codex-paimon-starlight-skin\scripts\verify-paimon-starlight-skin.ps1" -Screenshot "$HOME\Desktop\paimon-starlight-check.png"
~~~

## 恢复与卸载

双击桌面的 Restore 快捷方式会停止注入器并从当前窗口移除主题。完整恢复与卸载：

~~~powershell
& "$HOME\.codex\skills\codex-paimon-starlight-skin\scripts\restore-paimon-starlight-skin.ps1" -RestoreBaseTheme -Uninstall
~~~

完整恢复会移除两个快捷方式和已安装的主题目录，恢复安装前由皮肤管理的外观键，同时保留其他无关配置。

## 视觉设计

- 午夜蓝、星雾蓝与桃金色深色主题，匹配 Windows 深色外观。
- 首页右侧为派蒙星空工作台，左侧保留原生欢迎文案空间。
- 星光漂浮、光环呼吸与轻微镜头漂移动效。
- 系统启用“减少动态效果”时自动使用静态 PNG。
- 任务页与输入区采用低眩光深色界面，适合长时间使用。

## 使用说明

本包为个人定制主题，不隶属于或代表 OpenAI、HoYoverse 或《原神》官方。公开分发或商业使用前，请自行确认角色形象、商标与相关素材的授权范围。
