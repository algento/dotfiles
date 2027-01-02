#!/usr/bin/python3
"""Apply the Ubuntu desktop keyboard setup in the logged-in user's GNOME session."""

import os
from pathlib import Path
import shlex
import shutil
import sys


WORKSPACES = ("work", "note", "code", "research", "develop")
MEDIA_KEYS = "org.gnome.settings-daemon.plugins.media-keys"
CUSTOM_KEY = f"{MEDIA_KEYS}.custom-keybinding"
CUSTOM_PATH = "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/"
EXTENSIONS = {
    "24.04": ("forge@jmmaranan.com", "org.gnome.shell.extensions.forge.keybindings",
              "window-focus-{}", "window-move-{}", "con-stacked-layout-toggle", "kitty"),
    "26.04": ("o-tiling@oliwebd.github.com", "org.gnome.shell.extensions.o-tiling",
              "focus-{}", "tile-move-{}-global", "toggle-stacking-global", "ghostty"),
}


def tiling_shortcuts(focus_key, move_key, stack_key):
    for direction, letter in zip(("left", "down", "up", "right"), "hjkl"):
        yield focus_key.format(direction), f"<Alt>{letter}"
        yield move_key.format(direction), f"<Alt><Shift>{letter}"
    yield stack_key, "<Alt>comma"


def add_binding(settings, key, shortcut):
    bindings = settings.get_strv(key)
    if shortcut not in bindings:
        settings.set_strv(key, [*bindings, shortcut])


def extension_settings(gio, glib, uuid, schema_id):
    default = gio.SettingsSchemaSource.get_default()
    for root in [glib.get_user_data_dir(), *glib.get_system_data_dirs()]:
        schemas = Path(root) / "gnome-shell" / "extensions" / uuid / "schemas"
        if (schemas / "gschemas.compiled").is_file():
            source = gio.SettingsSchemaSource.new_from_directory(str(schemas), default, False)
            schema = source.lookup(schema_id, False)
            if schema is not None:
                return gio.Settings.new_full(schema, None, None)
    schema = default.lookup(schema_id, True)
    if schema is None:
        raise RuntimeError(f"{uuid} 설정을 찾을 수 없습니다. GNOME 확장 설치 상태를 확인하세요.")
    return gio.Settings.new_full(schema, None, None)


def configure_workspace_keys(gio):
    preferences = gio.Settings.new("org.gnome.desktop.wm.preferences")
    if preferences.get_int("num-workspaces") < len(WORKSPACES):
        preferences.set_int("num-workspaces", len(WORKSPACES))
    mutter = gio.Settings.new("org.gnome.mutter")
    if mutter.get_boolean("dynamic-workspaces"):
        mutter.set_boolean("dynamic-workspaces", False)

    names = preferences.get_strv("workspace-names")
    updated_names = list(names)
    updated_names.extend([""] * (len(WORKSPACES) - len(names)))
    for index, name in enumerate(WORKSPACES):
        if not updated_names[index]:
            updated_names[index] = name
    if names != updated_names:
        preferences.set_strv("workspace-names", updated_names)

    keys = gio.Settings.new("org.gnome.desktop.wm.keybindings")
    for number in range(1, len(WORKSPACES) + 1):
        add_binding(keys, f"switch-to-workspace-{number}", f"<Alt>{number}")
        add_binding(keys, f"move-to-workspace-{number}", f"<Alt><Shift>{number}")


def configure_launchers(gio, terminal):
    media = gio.Settings.new(MEDIA_KEYS)
    paths = media.get_strv("custom-keybindings")
    reserved = {gio.Settings.new_with_path(CUSTOM_KEY, path).get_string("binding")
                for path in paths if not path.startswith(f"{CUSTOM_PATH}dotfiles-")}
    brew = shutil.which("brew")
    default_prefix = Path(brew).parent.parent if brew else Path("/home/linuxbrew/.linuxbrew")
    brew_kitty = Path(os.environ.get("HOMEBREW_PREFIX", default_prefix)) / "bin/kitty"
    user_kitty = Path.home() / ".local/kitty.app/bin/kitty"
    for command, letter, name in ((terminal, "t", "Terminal"),
                                  ("obsidian", "o", "Obsidian"), ("code", "v", "VS Code")):
        path = f"{CUSTOM_PATH}dotfiles-{letter}/"
        shortcut = f"<Alt>{letter}"
        if shortcut in reserved:
            print(f"기존 {shortcut} 사용자 단축키를 유지합니다.", file=sys.stderr)
            continue
        launcher = gio.Settings.new_with_path(CUSTOM_KEY, path)
        snap_command = f"/snap/bin/{command}"
        if command == "kitty" and os.access(brew_kitty, os.X_OK):
            executable = shlex.quote(str(brew_kitty))
        elif command == "kitty" and os.access(user_kitty, os.X_OK):
            executable = shlex.quote(str(user_kitty))
        else:
            executable = snap_command if os.access(snap_command, os.X_OK) else command
        launcher.set_string("name", name)
        launcher.set_string("command", executable)
        launcher.set_string("binding", shortcut)
        if path not in paths:
            paths.append(path)
    media.set_strv("custom-keybindings", paths)


def configure_hangul(gio, glib):
    keyboard = gio.Settings.new("org.gnome.desktop.input-sources")
    sources = keyboard.get_value("sources").unpack()
    if ("ibus", "hangul") not in sources:
        keyboard.set_value("sources", glib.Variant("a(ss)",
                           [*(sources or [("xkb", "us")]), ("ibus", "hangul")]))


def main(version):
    from gi.repository import Gio, GLib

    uuid, schema, focus, move, stack, terminal = EXTENSIONS[version]
    extension = extension_settings(Gio, GLib, uuid, schema)
    shortcuts = list(tiling_shortcuts(focus, move, stack))
    settings_schema = extension.props.settings_schema
    for key, _ in shortcuts:
        # Validate compatibility before writing any GNOME preferences.
        if not settings_schema.has_key(key):
            raise RuntimeError(f"{uuid}에 필요한 단축키 설정이 없습니다: {key}")
    for key, shortcut in shortcuts:
        add_binding(extension, key, shortcut)
    configure_workspace_keys(Gio)
    configure_launchers(Gio, terminal)
    configure_hangul(Gio, GLib)
    Gio.Settings.sync()
    print(f"Ubuntu {version} 창 관리, 앱 실행 단축키, 한글 입력 설정을 적용했습니다.")


if __name__ == "__main__":
    try:
        main(sys.argv[1])
    except (KeyError, IndexError, RuntimeError) as error:
        sys.exit(str(error))
