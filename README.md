# Codex Windows Skin Builder

把角色图片、截图、网页或视觉简报制作成真正可交互、可热更新、可验证、可恢复的 Windows Codex 桌面皮肤。

这是一个 Codex Skill，不是整窗截图覆盖工具。生成的皮肤保留 Codex 原生侧边栏、建议卡、项目选择器、输入框、任务内容、菜单和文档预览交互。

> 非 OpenAI 官方项目，不修改、替换、解包或重签官方 Codex，也不修改 `app.asar`。

## 这版解决了什么

- Windows 商店版 Codex 的 MSIX/AUMID 激活。
- 仅绑定 `127.0.0.1` 的 CDP 注入。
- CDP 已开启时无重启热更新，避免反复重启丢失主题。
- 可选的登录守护会修复从普通 Codex 图标启动后丢失的主题，但不会在用户主动关闭 Codex 后自行打开应用。
- 不需要常驻守护时，可把安装器生成的“Codex 派蒙星愿主题”开始菜单入口固定到任务栏；本地短时启动器只在点击时运行，主题生效后立即退出。
- 启动／修复与关闭／恢复原版使用含义明确的独立快捷方式；安装时会删除旧版易混淆入口，关闭前还会二次确认。
- 启动锁记录所属进程，并自动回收无主的过期锁，避免快捷方式永久失效。
- 高清背景、独立透明人物层与动画 WebP。
- 人物越出主视觉边框的立体效果。
- 四张原生建议卡的透明度、对齐、图标圆心和标签间距控制。
- 深色主题中的标题栏、关闭按钮、项目操作、菜单和文档预览可读性。
- 慢速但更醒目的星光/粒子动效。
- 独立桌宠窗口保持透明，不占用桌面。
- 完整安装、验证、禁用、恢复、卸载和 ZIP 发布流程。

## 安装 Builder Skill

```powershell
git clone https://github.com/chenyijing131-art/codex-skin-builder-windows.git
cd codex-skin-builder-windows
powershell -ExecutionPolicy Bypass -File .\install-skill.ps1
```

也可以手动把 `skill\codex-skin-builder` 整个目录复制到：

```text
%USERPROFILE%\.codex\skills\codex-skin-builder
```

新建一个 Codex 任务后，使用：

```text
$codex-skin-builder
```

示例提示词：

```text
请使用 $codex-skin-builder，把我上传的角色参考图制作成深色星际主题。
附件只用于确认人物身份，不要直接作为皮肤素材。请生成高清背景、透明人物层和动画，
全程优先无重启热更新，完成后打包成可分享的 Windows Codex 皮肤 Skill。
```

## 仓库结构

```text
codex-skin-builder/
├── README.md
├── LICENSE
├── NOTICE.md
├── install-skill.ps1
└── skill/
    └── codex-skin-builder/
        ├── SKILL.md
        ├── agents/openai.yaml
        ├── scripts/
        ├── references/
        └── assets/reference-skin/
```

`assets/reference-skin/` 是本项目实机迭代得到的 Windows 参考运行时。脚手架会重命名所有主题标识，并强制替换背景、透明人物层和动画，不会让新主题与参考主题共享运行状态。

## 发布到 GitHub

确认仓库中没有私人截图、用户名、任务名称、聊天内容或本机绝对路径后执行：

```powershell
git init
git add .
git commit -m "Release Codex Windows Skin Builder"
git branch -M main
git remote add origin https://github.com/chenyijing131-art/codex-skin-builder-windows.git
git push -u origin main
```

也可以使用 GitHub CLI：

```powershell
gh repo create codex-skin-builder --public --source . --remote origin --push
```

## 安全边界

- 调试端口只能绑定 `127.0.0.1`。
- 未经明确同意不要结束或重启用户正在使用的 Codex。
- 装饰节点必须保持 `pointer-events: none`。
- 主题必须提供实时禁用与完整恢复路径。
- 发布第三方角色、品牌、图片或字体前，应自行确认相应授权。

## License

代码采用 MIT License。第三方角色、商标、图片、字体和展示素材不因 MIT License 获得授权，详见 [NOTICE.md](NOTICE.md)。
