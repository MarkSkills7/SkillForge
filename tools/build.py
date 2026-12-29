"""Turns src/ into Roblox files.

    python tools/build.py

  dist/SkillForge.rbxmx        the kit, drag it into Studio
  dist/SkillForgePlugin.rbxmx  the Studio plugin
  build/DevPlace.rbxlx         a place with the kit installed, for testing changes
  build/PluginTest.rbxlx       a place with the plugin source in ServerStorage
"""
from itertools import count
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "src"
ids = count()


def item(cls, name, children="", props=""):
    return (f'<Item class="{cls}" referent="RBX{next(ids)}"><Properties><string name="Name">{escape(name)}</string>'
            f"{props}</Properties>{children}</Item>\n")


def script(path, cls, off=False):
    src = path.read_text(encoding="utf-8").replace("]]>", "]] >")
    props = f'<ProtectedString name="Source"><![CDATA[{src}]]></ProtectedString>'
    if off:
        props += '<bool name="Disabled">true</bool>'
    return item(cls, path.name.split(".")[0], "", props)


def tree(folder, off=False):
    out = ""
    for p in sorted(folder.iterdir()):
        if p.is_dir():
            out += item("Folder", p.name, tree(p, off))
        elif p.name.endswith(".server.luau"):
            out += script(p, "Script", off)
        elif p.name.endswith(".client.luau"):
            out += script(p, "LocalScript", off)
        elif p.suffix == ".luau":
            out += script(p, "ModuleScript")
    return out


def write(path, body):
    path.parent.mkdir(exist_ok=True)
    path.write_text(f'<roblox version="4">\n{body}</roblox>\n', encoding="utf-8")
    print(f"{path.relative_to(ROOT)}  {path.stat().st_size / 1024:.0f} KB")


def kit():
    return item("Folder", "SkillForge", tree(SRC / "SkillForge"))


def plugin():
    # scripts inside a plugin run on their own, so the ones meant for the game are switched off here
    install = kit() + item("Folder", "Server", tree(SRC / "Server", off=True)) + item("Folder", "Client", tree(SRC / "Client", off=True))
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
