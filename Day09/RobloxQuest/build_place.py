"""Generate deterministic Roblox XML place files from original scene and Luau sources."""
from pathlib import Path
import argparse
from copy import deepcopy
import json
import subprocess
from tempfile import TemporaryDirectory
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "src"

class Place:
    def __init__(self):
        self.root = ET.Element("roblox", {
            "xmlns:xmime": "http://www.w3.org/2005/05/xmlmime",
            "xmlns:xsi": "http://www.w3.org/2001/XMLSchema-instance",
            "version": "4",
        })
        ET.SubElement(self.root, "External").text = "null"
        ET.SubElement(self.root, "External").text = "nil"
        self.counter = 0

    def item(self, parent, cls, name):
        self.counter += 1
        e = ET.SubElement(parent, "Item", {"class": cls, "referent": f"RBX{self.counter:032x}"})
        ET.SubElement(e, "Properties")
        self.value(e, "string", "Name", name)
        return e

    @staticmethod
    def value(e, kind, name, value):
        p = ET.SubElement(e.find("Properties"), kind, {"name": name})
        p.text = str(value).lower() if isinstance(value, bool) else str(value)
        return p

    @staticmethod
    def compound(e, kind, name, **values):
        p = ET.SubElement(e.find("Properties"), kind, {"name": name})
        for axis, value in values.items():
            ET.SubElement(p, axis).text = str(value)
        return p

    def vec3(self, e, name, value):
        self.compound(e, "Vector3", name, **dict(zip(("X", "Y", "Z"), value)))

    def vec2(self, e, name, value):
        self.compound(e, "Vector2", name, **dict(zip(("X", "Y"), value)))

    def cframe(self, e, name, pos):
        self.compound(e, "CoordinateFrame", name,
                      X=pos[0], Y=pos[1], Z=pos[2], R00=1, R01=0, R02=0,
                      R10=0, R11=1, R12=0, R20=0, R21=0, R22=1)

    def rgb(self, e, name, rgb):
        self.compound(e, "Color3", name, R=rgb[0]/255, G=rgb[1]/255, B=rgb[2]/255)

    def ref(self, e, name, target):
        self.value(e, "Ref", name, target.get("referent"))

    def part(self, parent, name, size, pos, color, *, cls="Part", anchored=True,
             collide=True, touch=True, material=272, shape=1, transparency=0):
        e = self.item(parent, cls, name)
        self.vec3(e, "size", size)
        self.cframe(e, "CFrame", pos)
        self.value(e, "bool", "Anchored", anchored)
        self.value(e, "bool", "CanCollide", collide)
        self.value(e, "bool", "CanTouch", touch)
        self.value(e, "float", "Transparency", transparency)
        self.value(e, "token", "Material", material)
        self.value(e, "Color3uint8", "Color3uint8", 0xFF000000 | color[0] << 16 | color[1] << 8 | color[2])
        self.value(e, "token", "shape", shape)
        # Smooth surfaces.
        for face in ("Top", "Bottom", "Left", "Right", "Front", "Back"):
            self.value(e, "token", face+"Surface", 0)
        return e

    def script(self, parent, subdir, filename):
        source = SRC / subdir / filename
        if filename.endswith(".server.lua"):
            cls, name = "Script", filename.removesuffix(".server.lua")
        elif filename.endswith(".client.lua"):
            cls, name = "LocalScript", filename.removesuffix(".client.lua")
        else:
            cls, name = "ModuleScript", filename.removesuffix(".lua")
        obj = self.item(parent, cls, name)
        if cls != "ModuleScript":
            self.value(obj, "bool", "Disabled", False)
        self.value(obj, "ProtectedString", "Source", source.read_text(encoding="utf-8"))

    def udim2(self, obj, name, xscale, xoff, yscale, yoff):
        self.compound(obj, "UDim2", name, XS=xscale, XO=xoff, YS=yscale, YO=yoff)

    def corner(self, obj, radius):
        c = self.item(obj, "UICorner", "Rounded")
        self.compound(c, "UDim", "CornerRadius", S=0, O=radius)

    def frame(self, p, name, size, position, anchor, color, transparency=0):
        frame = self.item(p, "Frame", name)
        self.udim2(frame, "Size", *size)
        self.udim2(frame, "Position", *position)
        self.vec2(frame, "AnchorPoint", anchor)
        self.rgb(frame, "BackgroundColor3", color)
        self.value(frame, "float", "BackgroundTransparency", transparency)
        self.value(frame, "int", "BorderSizePixel", 0)
        return frame

    def text(self, p, cls, name, text, size, pos, color, back, *, visible=True, font_size=15, transparency=0.15):
        e = self.item(p, cls, name)
        self.udim2(e, "Size", *size)
        self.udim2(e, "Position", *pos)
        self.rgb(e, "TextColor3", color)
        self.value(e, "string", "Text", text)
        self.value(e, "bool", "TextScaled", False)
        self.value(e, "float", "TextSize", font_size)
        self.value(e, "bool", "Visible", visible)
        self.value(e, "int", "BorderSizePixel", 0)
        self.value(e, "token", "Font", 18)
        self.value(e, "float", "BackgroundTransparency", 1 if back is None else transparency)
        if back:
            self.rgb(e, "BackgroundColor3", back)
            self.corner(e, 8)
        return e

    def npc(self, world):
        npc = self.item(world, "Model", "NPC")
        position = {
            "HumanoidRootPart": (-23, 3, -15), "Torso": (-23, 3, -15),
            "Head": (-23, 4.5, -15), "Right Arm": (-21.5, 3, -15),
            "Left Arm": (-24.5, 3, -15), "Right Leg": (-22.5, 1, -15),
            "Left Leg": (-23.5, 1, -15),
        }
        sizes = {"HumanoidRootPart": (2,2,1), "Torso": (2,2,1), "Head": (2,1,1)}
        parts = {}
        for name, pos in position.items():
            parts[name] = self.part(npc, name, sizes.get(name, (1,2,1)), pos,
                (249,125,94) if name=="Head" else (51,85,110), anchored=False,
                collide=name in ("Torso","Head"), touch=False,
                transparency=1 if name=="HumanoidRootPart" else 0)
        self.ref(npc, "PrimaryPart", parts["HumanoidRootPart"])
        hum = self.item(npc, "Humanoid", "Humanoid")
        self.value(hum, "token", "RigType", 0)  # R6
        self.value(hum, "float", "WalkSpeed", 8)
        self.value(hum, "float", "Health", 100)
        self.value(hum, "float", "MaxHealth", 100)
        self.value(hum, "bool", "RequiresNeck", False)
        self.value(hum, "string", "DisplayName", "Страж")
        for joint, a, b, offset_a, offset_b in [
            ("RootJoint","HumanoidRootPart","Torso",(0,0,0),(0,0,0)),
            ("Neck","Torso","Head",(0,1,0),(0,-.5,0)),
            ("Right Shoulder","Torso","Right Arm",(1,.5,0),(-.5,.5,0)),
            ("Left Shoulder","Torso","Left Arm",(-1,.5,0),(.5,.5,0)),
            ("Right Hip","Torso","Right Leg",(.5,-1,0),(0,1,0)),
            ("Left Hip","Torso","Left Leg",(-.5,-1,0),(0,1,0)),
        ]:
            m = self.item(parts[a], "Motor6D", joint)
            self.ref(m, "Part0", parts[a])
            self.ref(m, "Part1", parts[b])
            self.cframe(m, "C0", offset_a)
            self.cframe(m, "C1", offset_b)

    def limit_size(self, obj, width, height):
        constraint = self.item(obj, "UISizeConstraint", "MaxSize")
        self.vec2(constraint, "MaxSize", (width, height))

    def hud(self, gui):
        hud = self.item(gui, "ScreenGui", "HUD")
        self.value(hud, "bool", "ResetOnSpawn", False)
        self.value(hud, "bool", "Enabled", True)
        # Cap widths on desktop, fit smaller clients, and keep the view center free.
        top = self.frame(hud, "TopBar", (.92,0,0,34), (1,-12,0,10), (1,0), (22,34,52), .13)
        self.limit_size(top, 326, 34)
        self.corner(top, 8)
        for i, (name, label) in enumerate([("CoinsLabel","Монеты: 0"),("ScoreLabel","Счёт: 0"),("TimeLabel","02:00")]):
            self.text(top, "TextLabel", name, label, (1/3,-4,1,-6), (i/3,2,0,3), (232,247,247), None, font_size=14)
        toast = self.text(hud, "TextLabel", "Toast", "", (.86,0,0,38), (1,-12,0,50),
                          (255,245,206), (41,67,84), visible=False, font_size=14, transparency=.19)
        self.vec2(toast, "AnchorPoint", (1,0))
        self.limit_size(toast, 300, 38)
        self.value(toast, "bool", "TextWrapped", True)
        controls = self.frame(hud, "Controls", (.88,0,0,38), (.5,0,1,-14), (.5,1), (0,0,0), 1)
        self.limit_size(controls, 384, 38)
        for i, (name, text, color) in enumerate([
            ("Color1","E · Блок 1", (38,113,139)), ("Color2","Q · Блок 2", (103,85,168)),
            ("BuyUpgrade","Буст 50", (38,139,112)),
        ]):
            self.text(controls, "TextButton", name, text, (1/3,-6,1,0), (i/3,3,0,0),
                      (255,255,255), color, font_size=14, transparency=.12)
        hint = self.text(hud, "TextLabel", "Hint", "Shift — рывок  ·  Собирайте монеты",
                  (.86,0,0,22), (.5,0,1,-58), (220,233,245), (33,49,66), font_size=13, transparency=.3)
        self.vec2(hint, "AnchorPoint", (.5,1))
        self.limit_size(hint, 300, 22)

    def build(self, day):
        world = self.item(self.root, "Workspace", "Workspace")
        self.value(world, "bool", "StreamingEnabled", day == 9)
        self.part(world, "Baseplate", (92,1,92), (0,-.5,-9), (33,53,70))
        spawn = self.part(world, "SpawnLocation", (8,1,8), (0,.5,18), (49,179,161), cls="SpawnLocation")
        self.value(spawn, "int", "Duration", 0)
        self.value(spawn, "bool", "Neutral", True)
        level = self.item(world, "Model", "Level")
        p1 = self.part(level, "Platform1", (14,1,10), (0,1,-3), (64,113,152))
        self.ref(level, "PrimaryPart", p1)
        self.part(level, "Platform2", (14,1,10), (0,3,-15), (90,97,163))
        self.part(level, "Platform3", (14,1,10), (0,5,-27), (50,152,146))
        for i in range(3):
            self.part(level, f"Stair{i+1}", (5,1,2), (0,1.5+i*.6,-8-i*2), (99,146,176))
        for i in range(3):
            self.part(level, f"UpperStep{i+1}", (5,1,2), (0,3.5+i*.6,-20-i*2), (96,174,166))
        self.part(world, "ColorBlock", (4,4,4), (-4,5.5,-15), (255,116,87), material=288)
        self.part(world, "ColorBlock2", (4,4,4), (4,7.5,-27), (72,152,255), material=288)
        # Geometric scenery. The scene uses no borrowed meshes or audio.
        for i, (x,z) in enumerate([(-40,31),(40,31),(-40,-49),(40,-49)]):
            self.part(level, f"Beacon{i+1}", (2,10,2), (x,5,z), (48,199,192), material=288)
        for i,(x,z) in enumerate([(-11,-9), (10,-11), (-15,-22), (14,-26)]):
            self.part(level, f"Obstacle{i+1}", (4,4,7), (x,2,z), (82,112,130))
        for i,(x,z,sx,sz) in enumerate([(0,36,92,2),(0,-54,92,2),(-45,-9,2,90),(45,-9,2,90)]):
            self.part(level, f"Boundary{i+1}", (sx,2,sz), (x,1,z), (57,83,106))

        replicated = self.item(self.root, "ReplicatedStorage", "ReplicatedStorage")
        for name in ["ChangeColor", "ChangeColor2"] + (["BuyUpgrade", "Notify", "RequestDash"] if day == 9 else []):
            self.item(replicated, "RemoteEvent", name)
        self.item(replicated, "RemoteFunction", "GetCoins")
        self.script(replicated, "ReplicatedStorage", "GameConfig.lua")
        server = self.item(self.root, "ServerScriptService", "ServerScriptService")
        for filename in ["ColorService.lua", "ColorServer.server.lua"]:
            self.script(server, "ServerScriptService", filename)
        starter = self.item(self.root, "StarterPlayer", "StarterPlayer")
        scripts = self.item(starter, "StarterPlayerScripts", "StarterPlayerScripts")
        self.script(scripts, "StarterPlayerScripts", "ColorClient.client.lua")
        gui = self.item(self.root, "StarterGui", "StarterGui")
        lighting = self.item(self.root, "Lighting", "Lighting")
        self.rgb(lighting, "Ambient", (95,111,135))
        self.rgb(lighting, "OutdoorAmbient", (130,146,156))
        self.value(lighting, "float", "Brightness", 2)
        self.value(lighting, "string", "TimeOfDay", "14:00:00")
        if day == 9:
            coins = self.item(world, "Folder", "Coins")
            locations = [(-10,1,14),(10,1,14),(-8,1,7),(8,1,7),
                         (-18,1,1),(18,1,1),(-23,1,-6),(23,1,-6),
                         (-30,1,-20),(29,1,-23),(-18,1,-35),(18,1,-35),
                         (3,2.5,-3),(-4,2.5,-4),(4,4.5,-14),
                         (-4,6.5,-27),(0,6.5,-30)]
            for i, pos in enumerate(locations,1):
                self.part(coins, f"Coin{i:02}", (1.7,1.7,1.7), pos,
                         (255,214,78), collide=False, shape=0, material=288)
            self.npc(world)
            self.hud(gui)
            for filename in ["PlayerData.server.lua", "PickupService.server.lua",
                             "ShopServer.server.lua", "NpcController.server.lua", "DashServer.server.lua", "NetworkRules.lua"]:
                self.script(server, "ServerScriptService", filename)
            self.script(scripts, "StarterPlayerScripts", "HudClient.client.lua")
            self.script(scripts, "StarterPlayerScripts", "DashClient.client.lua")
        ET.indent(self.root, "  ")
        return ET.ElementTree(self.root)


def build_binary(xml_path, rojo):
    # One service per .rbxmx lets Rojo validate Roblox property types and references.
    with TemporaryDirectory() as work:
        temp = Path(work)
        root = ET.parse(xml_path).getroot()
        tree = {"$className": "DataModel"}
        for service in root.findall("Item"):
            name = service.find('Properties/string[@name="Name"]').text
            single = ET.Element("roblox",root.attrib)
            for child in root.findall("External"):
                single.append(deepcopy(child))
            single.append(deepcopy(service))
            ET.ElementTree(single).write(temp / f"{name}.rbxmx", encoding="utf-8", xml_declaration=True)
            tree[name] = {"$path": f"{name}.rbxmx"}
        project = temp / "default.project.json"
        project.write_text(json.dumps({"name": xml_path.stem, "tree":tree}), encoding="utf-8")
        subprocess.run([rojo, "build", str(project), "--output", str(xml_path.with_suffix(".rbxl"))], check=True)

if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--rojo", help="Path to Rojo executable; also build binary .rbxl")
    options = cli.parse_args()
    for d in (9,):
        name = ROOT / f"RobloxQuest-Day{d}.rbxlx"
        Place().build(d).write(name, encoding="utf-8", xml_declaration=True)
        print(name.name)
        if options.rojo:
            build_binary(name, options.rojo)
