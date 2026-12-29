"""Turns src/ into Roblox files.

    python tools/build.py

  dist/SkillForge.rbxmx        the kit, drag it into Studio
  dist/SkillForgePlugin.rbxmx  the Studio plugin
  build/DevPlace.rbxlx         a place with the kit installed, for testing changes
  build/PluginTest.rbxlx       a place with the plugin source in ServerStorage
  skills/skillforge/assets     the same kit as JSON, which the skill installs into Studio
"""
import json
from itertools import count
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
ids = count()


def item(cls, name, children="", props=""):
    return (f'<Item class="{cls}" referent="RBX{next(ids)}"><Properties><string name="Name">{escape(name)}</string>'
            f"{props}</Properties>{children}</Item>\n")


def script(path, cls, off=False, context=None):
    src = path.read_text(encoding="utf-8").replace("]]>", "]] >")
    props = f'<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>'
    if off:
        props += '<bool name="Disabled">true</bool>'
    if context is not None:
        props += f'<token name="RunContext">{context}</token>'
    return item(cls, path.name.split(".")[0], "", props)


def tree(folder, off=False):
    out = ""
    for p in sorted(folder.iterdir()):
        if p.is_dir():
            out += item("Folder", p.name, tree(p, off))
        elif p.name.endswith(".server.luau"):
            out += script(p, "Script", off)
        elif p.name.endswith(".runclient.luau"):
            out += script(p, "Script", off, context=2)  # runs on every client, also from ReplicatedStorage
        elif p.name.endswith(".client.luau"):
            out += script(p, "LocalScript", off)
        elif p.suffix == ".luau":
            out += script(p, "ModuleScript")
    return out


def as_json(folder, off=False):
    """The same as tree(), as { name, class, source, children } for the skill."""
    out = []
    for p in sorted(folder.iterdir()):
        name = p.name.split(".")[0]
        if p.is_dir():
            out.append({"name": p.name, "class": "Folder", "children": as_json(p, off)})
        elif p.suffix == ".luau":
            node = {"name": name, "class": "ModuleScript", "source": p.read_text(encoding="utf-8")}
            if p.name.endswith((".server.luau", ".runclient.luau", ".client.luau")):
                node["class"] = "LocalScript" if p.name.endswith(".client.luau") else "Script"
                node["off"] = off
                if p.name.endswith(".runclient.luau"):
                    node["context"] = "Client"
            out.append(node)
    return out


def write(path, body):
    path.parent.mkdir(exist_ok=True)
    path.write_text(f'<roblox version="4">\n{body}</roblox>\n', encoding="utf-8")
    print(f"{path.relative_to(ROOT)}  {path.stat().st_size / 1024:.0f} KB")


def kit(off=False):
    return item("Folder", "SkillForge", tree(SRC / "SkillForge", off))


def plugin():
    # scripts inside a plugin run on their own, so the ones meant for the game are switched off here
    install = kit(off=True) + item("Folder", "Server", tree(SRC / "Server", off=True)) + item("Folder", "Client", tree(SRC / "Client", off=True))
    return item("Folder", "SkillForge", tree(SRC / "Plugin") + item("Folder", "Install", install))


write(ROOT / "dist" / "SkillForge.rbxmx", kit())
write(ROOT / "dist" / "SkillForgePlugin.rbxmx", plugin())
write(ROOT / "build" / "PluginTest.rbxlx", item("Workspace", "Workspace") + item("ServerStorage", "ServerStorage", plugin()))

write(ROOT / "build" / "DevPlace.rbxlx", "".join([
    item("Workspace", "Workspace", props='<bool name="StreamingEnabled">false</bool>'),
    item("Lighting", "Lighting"),
    item("TextChatService", "TextChatService", props='<token name="ChatVersion">1</token>'),
    item("ReplicatedStorage", "ReplicatedStorage", kit()),
    item("ServerScriptService", "ServerScriptService", tree(SRC / "Server")),
    item("StarterPlayer", "StarterPlayer", item("StarterPlayerScripts", "StarterPlayerScripts", tree(SRC / "Client"))),
]))

skill = ROOT / "skills" / "skillforge" / "assets" / "kit.json"
skill.parent.mkdir(parents=True, exist_ok=True)
folders = [{"name": n, "class": "Folder", "children": as_json(SRC / n, True)} for n in ("SkillForge", "Server", "Client")]
installer = {"name": "Installer", "class": "ModuleScript", "source": (SRC / "Plugin" / "Installer.luau").read_text(encoding="utf-8")}
skill.write_text(json.dumps([installer, {"name": "Install", "class": "Folder", "children": folders}], ensure_ascii=False), encoding="utf-8")
print(f"{skill.relative_to(ROOT)}  {skill.stat().st_size / 1024:.0f} KB")
