#!/usr/bin/env python3
"""Instala o addon Jolt Kit em outro projeto Godot preservando project.godot."""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
ADDON_SOURCE = REPO_ROOT / "addons" / "jolt_kit"
PLUGIN_RES = "res://addons/jolt_kit/plugin.cfg"
ENGINE_SETTING = "physics/3d/physics_engine"
ENGINE_VALUE = "Jolt Physics"


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def write_text(path: Path, text: str) -> None:
    path.write_text(text, encoding="utf-8", newline="")


def format_value(value: object) -> str:
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return str(value)
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False)
    raise TypeError(f"tipo não suportado: {type(value)!r}")


def get_value(text: str, setting: str) -> str | None:
    section, key = setting.split("/", 1)
    in_section = False
    for line in text.splitlines():
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            in_section = stripped[1:-1] == section
            continue
        if in_section and stripped.startswith(key + "="):
            return stripped[len(key) + 1 :]
    return None


def set_value(text: str, setting: str, literal: str) -> str:
    newline = "\r\n" if "\r\n" in text else "\n"
    ended_with_newline = text.endswith("\n")
    lines = [line.rstrip("\r") for line in text.split("\n")]
    section, key = setting.split("/", 1)

    section_index = -1
    next_section_index = len(lines)
    for index, line in enumerate(lines):
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            if section_index == -1:
                if stripped[1:-1] == section:
                    section_index = index
            else:
                next_section_index = index
                break

    if section_index == -1:
        while lines and not lines[-1].strip():
            lines.pop()
        if lines:
            lines.append("")
        lines.extend([f"[{section}]", "", f"{key}={literal}", ""])
    else:
        key_index = -1
        for index in range(section_index + 1, next_section_index):
            if lines[index].strip().startswith(key + "="):
                key_index = index
                break
        if key_index != -1:
            lines[key_index] = f"{key}={literal}"
        else:
            insert_at = next_section_index
            while insert_at > section_index + 1 and not lines[insert_at - 1].strip():
                insert_at -= 1
            lines.insert(insert_at, f"{key}={literal}")

    output = newline.join(lines)
    if ended_with_newline and not output.endswith(newline):
        output += newline
    return output


def enable_plugin(text: str) -> str:
    current = get_value(text, "editor_plugins/enabled")
    entries = re.findall(r'"([^"]*)"', current) if current else []
    if PLUGIN_RES not in entries:
        entries.append(PLUGIN_RES)
    literal = "PackedStringArray(" + ", ".join(format_value(entry) for entry in entries) + ")"
    return set_value(text, "editor_plugins/enabled", literal)


def fail(message: str) -> None:
    print(f"ERRO: {message}", file=sys.stderr)
    raise SystemExit(1)


def main() -> None:
    parser = argparse.ArgumentParser(description="Instala o addon Jolt Kit em um projeto Godot.")
    parser.add_argument("target", help="diretório raiz do projeto Godot de destino")
    parser.add_argument("--link", action="store_true", help="cria um symlink do addon em vez de copiar")
    parser.add_argument("--force", action="store_true", help="substitui um addons/jolt_kit existente")
    parser.add_argument("--keep-engine", action="store_true", help="não altera o motor de física do projeto")
    args = parser.parse_args()

    target = Path(args.target).expanduser().resolve()
    project_file = target / "project.godot"
    if not project_file.is_file():
        fail(f"{project_file} não existe; aponte para a raiz de um projeto Godot.")
    text = read_text(project_file)
    if "config_version=" not in text:
        fail("project.godot não parece um projeto Godot válido.")

    addon_dest = target / "addons" / "jolt_kit"
    if addon_dest.exists() or addon_dest.is_symlink():
        if not args.force:
            fail(f"{addon_dest} já existe. Use --force para substituir.")
        if addon_dest.is_symlink() or addon_dest.is_file():
            addon_dest.unlink()
        else:
            shutil.rmtree(addon_dest)

    addon_dest.parent.mkdir(parents=True, exist_ok=True)
    if args.link:
        os.symlink(ADDON_SOURCE, addon_dest, target_is_directory=True)
    else:
        shutil.copytree(
            ADDON_SOURCE,
            addon_dest,
            ignore=shutil.ignore_patterns("__pycache__", ".DS_Store"),
        )

    if args.keep_engine:
        print("Motor de física mantido (--keep-engine).")
    else:
        current = get_value(text, ENGINE_SETTING)
        if current == format_value(ENGINE_VALUE):
            print("Jolt Physics já estava configurado em project.godot.")
        else:
            text = set_value(text, ENGINE_SETTING, format_value(ENGINE_VALUE))
            print("Motor de física 3D definido como Jolt Physics.")

    text = enable_plugin(text)
    write_text(project_file, text)

    final_text = read_text(project_file)
    if PLUGIN_RES not in final_text:
        fail("o plugin não apareceu em [editor_plugins] após a instalação.")
    if not args.keep_engine and format_value(ENGINE_VALUE) not in final_text:
        fail("o motor Jolt não apareceu em project.godot após a instalação.")

    print(f"Addon instalado em {addon_dest}")
    print("Plugin habilitado em project.godot.")
    print("Abra o projeto no Godot; se ele já estava aberto, feche sem salvar e reabra.")


if __name__ == "__main__":
    main()
