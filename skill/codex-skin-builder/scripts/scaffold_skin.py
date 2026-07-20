#!/usr/bin/env python3
"""Scaffold a distributable Windows Codex skin from the bundled runtime."""

from __future__ import annotations

import argparse
import json
import re
import shutil
from pathlib import Path


TEXT_SUFFIXES = {
    ".md", ".json", ".yaml", ".yml", ".ps1", ".cmd", ".mjs", ".js",
    ".cjs", ".css", ".toml",
}


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--name", required=True, help="User-facing theme name")
    parser.add_argument("--slug", required=True, help="Lowercase hyphen-case skill id")
    parser.add_argument("--description", required=True, help="One-line theme description")
    parser.add_argument("--background", required=True, type=Path, help="Wide PNG background")
    parser.add_argument("--cutout", required=True, type=Path, help="Transparent PNG subject layer")
    parser.add_argument("--animated", required=True, type=Path, help="Looped animated WebP")
    parser.add_argument("--brand", required=True, help="Short top-left theme brand")
    parser.add_argument("--signature", required=True, help="Top-right signature text")
    parser.add_argument("--ribbon", required=True, help="Short composer guidance label")
    parser.add_argument("--output", required=True, type=Path, help="New output directory")
    parser.add_argument("--author", default="Community", help="Manifest author")
    parser.add_argument("--port", type=int, default=9347, help="Loopback CDP port")
    return parser.parse_args()


def fail(message: str) -> None:
    raise SystemExit(message)


def key_from_slug(slug: str) -> str:
    key = re.sub(r"^codex-", "", slug)
    key = re.sub(r"-skin$", "", key)
    return key or "custom"


def pascal(value: str) -> str:
    return "".join(part.capitalize() for part in value.split("-") if part)


def lower_camel(value: str) -> str:
    value = pascal(value)
    return value[:1].lower() + value[1:]


def rename_tree(root: Path, replacements: list[tuple[str, str]]) -> None:
    paths = sorted(root.rglob("*"), key=lambda item: len(item.parts), reverse=True)
    for path in paths:
        new_name = path.name
        for old, new in replacements:
            new_name = new_name.replace(old, new)
        if new_name != path.name:
            path.rename(path.with_name(new_name))


def replace_text(root: Path, replacements: list[tuple[str, str]]) -> None:
    for path in root.rglob("*"):
        if not path.is_file() or path.suffix.lower() not in TEXT_SUFFIXES:
            continue
        text = path.read_text(encoding="utf-8")
        updated = text
        for old, new in replacements:
            updated = updated.replace(old, new)
        if updated != text:
            path.write_text(updated, encoding="utf-8")


def require_file(path: Path, suffix: str, label: str) -> None:
    if not path.is_file() or path.suffix.lower() != suffix:
        fail(f"{label} must be an existing {suffix} file: {path}")


def write_metadata(root: Path, args: argparse.Namespace, key: str) -> None:
    manifest_path = root / "skin.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    manifest.update({
        "id": args.slug,
        "name": args.name,
        "version": "1.0.0",
        "author": args.author,
        "description": args.description,
        "preview": f"assets/{key}-source.png",
        "animatedHero": f"assets/{key}-hero.webp",
    })
    manifest["requirements"]["defaultPort"] = args.port
    manifest_path.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )

    (root / "agents" / "openai.yaml").write_text(
        "interface:\n"
        f"  display_name: {json.dumps(args.name, ensure_ascii=False)}\n"
        f"  short_description: {json.dumps(args.description[:64], ensure_ascii=False)}\n"
        f"  default_prompt: {json.dumps(f'Use ${args.slug} to install, activate, verify, update, or restore this Windows Codex skin.', ensure_ascii=False)}\n",
        encoding="utf-8",
    )

    (root / "SKILL.md").write_text(
        "---\n"
        f"name: {args.slug}\n"
        f"description: Install, activate, hot-update, verify, or restore {args.name}, a packaged Windows Codex desktop skin using loopback-only CDP and MSIX/AUMID activation fallback without modifying the installed app or app.asar.\n"
        "---\n\n"
        f"# {args.name}\n\n"
        "Use the packaged scripts for installation, hot activation, verification, disable, and restore. "
        "Read `references/runtime-notes.md` before changing CDP or launcher behavior and "
        "`references/qa-inventory.md` before release. Prefer no-restart injection when CDP is already active, "
        "preserve native Codex interactions, keep avatar-overlay transparent, and never expose the debug port beyond 127.0.0.1.\n",
        encoding="utf-8",
    )

    install_script = f"install-{key}-skin.ps1"
    start_script = f"start-{key}-skin.ps1"
    verify_script = f"verify-{key}-skin.ps1"
    restore_script = f"restore-{key}-skin.ps1"
    (root / "README.zh-CN.md").write_text(
        f"# {args.name}（Windows）\n\n{args.description}。本主题保留 Codex 原生 DOM 与交互，"
        "通过仅监听 127.0.0.1 的 CDP 动态注入，不修改官方程序或 app.asar。\n\n"
        "## 安装\n\n```powershell\n"
        f"powershell -ExecutionPolicy Bypass -File .\\scripts\\{install_script}\n```\n\n"
        "## 已开启 CDP 时无重启热更新\n\n```powershell\n"
        f"powershell -ExecutionPolicy Bypass -File .\\scripts\\{start_script} -Port {args.port}\n```\n\n"
        "只有当前 Codex 没有调试端口时，才在保存工作并明确同意后使用 `-RestartExisting`。\n\n"
        "## 验证与恢复\n\n```powershell\n"
        f"powershell -ExecutionPolicy Bypass -File .\\scripts\\{verify_script}\n"
        f"powershell -ExecutionPolicy Bypass -File .\\scripts\\{restore_script} -RestoreBaseTheme -Uninstall\n```\n",
        encoding="utf-8",
    )

    build = {
        "schemaVersion": 1,
        "sourceTemplate": "windows-reference-skin 1.8.8",
        "slug": args.slug,
        "key": key,
        "brand": args.brand,
        "signature": args.signature,
        "ribbon": args.ribbon,
        "port": args.port,
        "assets": {
            "background": f"assets/{key}-background.png",
            "cutout": f"assets/{key}-cutout.png",
            "animated": f"assets/{key}-hero.webp",
        },
    }
    (root / "theme-build.json").write_text(
        json.dumps(build, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def main() -> None:
    args = parse_args()
    if not re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", args.slug):
        fail("--slug must use lowercase letters, digits, and hyphens only")
    if not 1024 <= args.port <= 65535:
        fail("--port must be between 1024 and 65535")
    if args.output.exists():
        fail(f"output already exists: {args.output}")

    require_file(args.background, ".png", "--background")
    require_file(args.cutout, ".png", "--cutout")
    require_file(args.animated, ".webp", "--animated")

    skill_root = Path(__file__).resolve().parents[1]
    template = skill_root / "assets" / "reference-skin"
    if not (template / "skin.json").is_file():
        fail(f"reference skin is incomplete: {template}")

    key = key_from_slug(args.slug)
    upper = key.replace("-", "_").upper()
    pascal_key = pascal(key)
    camel_key = lower_camel(key)
    tagline = f"{key.replace('-', ' ').upper()} · CODEX"
    replacements = [
        ("codex-paimon-starlight-skin", args.slug),
        ("paimon-popout-cropped", f"{key}-cutout"),
        ("paimon-no-restart-payload", f"{key}-no-restart-payload"),
        ("__PAIMON_SHARED_ART__", f"__{upper}_SHARED_ART__"),
        ("Codex Paimon Starlight", f"Codex {args.name}"),
        ("派蒙主题清理代码已复制到剪贴板。", f"{args.name}清理代码已复制到剪贴板。"),
        ("派蒙主题代码已复制到剪贴板", f"{args.name}代码已复制到剪贴板"),
        ("星光已经点亮，派蒙陪你把今天的任务完成", f"{args.ribbon}，把今天的任务完成"),
        ("PAIMON_STARLIGHT", upper),
        ("PaimonStarlight", pascal_key),
        ("paimonStarlight", camel_key),
        ("paimon-starlight", key),
        ("paimon-caption", f"{key}-caption"),
        ("Codex 派蒙星愿主题", args.name),
        ("派蒙 · 星愿导航", args.brand),
        ("PAIMON · STARLIGHT · CODEX", tagline),
        ("向着星辰与深渊，欢迎来到冒险家协会", args.signature),
        ("派蒙正在为你导航", args.ribbon),
        ("Paimon", pascal_key),
        ("1.8.8", "1.0.0"),
        ("9347", str(args.port)),
    ]

    shutil.copytree(template, args.output)
    rename_tree(args.output, replacements)
    replace_text(args.output, replacements)

    assets = args.output / "assets"
    shutil.copy2(args.background, assets / f"{key}-background.png")
    shutil.copy2(args.cutout, assets / f"{key}-cutout.png")
    shutil.copy2(args.animated, assets / f"{key}-hero.webp")
    shutil.copy2(args.background, assets / f"{key}-source.png")
    write_metadata(args.output, args, key)

    print(json.dumps({
        "output": str(args.output.resolve()),
        "slug": args.slug,
        "name": args.name,
        "key": key,
        "port": args.port,
        "background": str((assets / f"{key}-background.png").resolve()),
        "cutout": str((assets / f"{key}-cutout.png").resolve()),
        "animated": str((assets / f"{key}-hero.webp").resolve()),
    }, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
