"""Structural artifact verification; optional real Luau compilation and mock behavior checks."""
import argparse
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"

def name(obj):
    return obj.find("Properties/string[@name='Name']").text

def child(node, n):
    return next(i for i in node.findall("Item") if name(i) == n)

def value(node, n):
    return node.find(f"Properties/*[@name='{n}']").text

def check(day):
    root = ET.parse(ROOT.parent / f"Day{day:02d}" / f"RobloxQuest-Day{day}.rbxlx").getroot()
    world = child(root, "Workspace")
    level = child(world, "Level")
    assert set(name(i) for i in level.findall("Item")) >= {"Platform1", "Platform2", "Platform3", "Stair1", "Stair2", "Stair3"}
    assert all(value(i, "Anchored") == "true" for i in level.findall("Item"))
    assert value(child(world, "ColorBlock"), "Anchored") == "true"
    for n in ("ChangeColor", "ChangeColor2"):
        assert child(child(root, "ReplicatedStorage"), n).get("class") == "RemoteEvent"
    scripts = {name(i): i for i in root.iter("Item") if i.get("class") in ("Script","LocalScript","ModuleScript")}
    assert len(scripts) == (4 if day == 6 else 9)
    for source in SRC.rglob("*.lua"):
        n = source.name.split(".")[0]
        if n in scripts:
            assert value(scripts[n], "Source") == source.read_text(encoding="utf-8")
    referents = {i.get("referent") for i in root.iter("Item")}
    assert len(referents) == len(list(root.iter("Item")))
    assert all(r.text in referents for r in root.iter("Ref"))
    assert (ROOT.parent / f"Day{day:02d}" / f"RobloxQuest-Day{day}.rbxl").read_bytes().startswith(b"<roblox!")
    if day == 7:
        coins = child(world, "Coins")
        assert len(coins.findall("Item")) == 17
        for c in coins.findall("Item"):
            assert value(c, "Anchored") == "true"
            assert value(c, "CanCollide") == "false"
            assert value(c, "CanTouch") == "true"
        npc = child(world, "NPC")
        assert child(npc, "Humanoid").get("class") == "Humanoid"
        assert value(child(npc, "HumanoidRootPart"), "Anchored") == "false"
        assert len([i for i in npc.iter("Item") if i.get("class") == "Motor6D"]) == 6
        gui = child(child(root,"StarterGui"), "HUD")
        assert value(gui, "ResetOnSpawn") == "false"
        assert child(child(gui,"Controls"), "BuySpeed").get("class") == "TextButton"
        assert len(child(gui, "TopBar").findall("Item")) == 4  # 3 labels + UICorner
    print(f"Day {day}: scene, object references, scripts, binary header OK")

def mock_test(luau):
    config = (SRC / "ReplicatedStorage/GameConfig.lua").read_text()
    color = (SRC / "ServerScriptService/ColorService.lua").read_text()
    shop = (SRC / "ServerScriptService/ShopServer.server.lua").read_text()
    prefix = '''
local Color3 = { fromRGB = function(r,g,b) return {r,g,b} end }
local Config = (function()
'''
    harness = prefix + config + '''
end)()
assert(Config.formatTime(120) == "02:00")
assert(Config.formatTime(9) == "00:09")
local t = 0
local os = { clock = function() return t end }
local function signal()
    local callbacks = {}
    return {
        Connect = function(self, cb) table.insert(callbacks, cb) end,
        Fire = function(self, ...) for _, cb in callbacks do cb(...) end end
    }
end
local notifications = {}
local purchase = {OnServerEvent=signal()}
local notify = {FireClient=function(self, player, text) table.insert(notifications,{player,text}) end}
local removed = signal()
local services = {
    Players = {PlayerRemoving=removed},
    ReplicatedStorage = {WaitForChild=function(self, name)
        return name=="BuySpeed" and purchase or name=="Notify" and notify or Config
    end}
}
local game = {GetService=function(self,name) return services[name] end}
local require = function(_) return Config end
local ColorService = (function()
''' + color + '''
end)()
local a = {OnServerEvent=signal()}
local b = {OnServerEvent=signal()}
local block1 = {Name="ColorBlock"}
local block2 = {Name="ColorBlock2"}
ColorService.bind(a,block1,1)
ColorService.bind(b,block2,3)
local player = {Name="Tester"}
a.OnServerEvent:Fire(player)
assert(block1.Color == Config.COLOURS[2])
t=0.1
a.OnServerEvent:Fire(player)
assert(block1.Color == Config.COLOURS[2], "cooldown")
b.OnServerEvent:Fire(player)
assert(block2.Color == Config.COLOURS[4], "independent second block")
t=0.6
a.OnServerEvent:Fire(player)
assert(block1.Color == Config.COLOURS[3], "after cooldown")
local planned={}
local task = {delay=function(seconds, cb) table.insert(planned, {seconds,cb}) end}
local humanoid={WalkSpeed=16, Health=100, Parent=true}
local stats={Coins={Value=40},Time={Value=120}}
player.Character={FindFirstChildOfClass=function(self,name) return humanoid end}
player.FindFirstChild=function(self,name) return stats end
(function()
''' + shop + '''
end)()
t=5
purchase.OnServerEvent:Fire(player)
assert(stats.Coins.Value == 40 and humanoid.WalkSpeed == 16)
stats.Coins.Value=60
t=7
purchase.OnServerEvent:Fire(player)
assert(stats.Coins.Value == 10 and humanoid.WalkSpeed == 32)
assert(#planned == 1 and planned[1][1] == 5)
t=9
purchase.OnServerEvent:Fire(player)
assert(stats.Coins.Value == 10 and #planned == 1, "cannot buy during active boost")
planned[1][2]()
assert(humanoid.WalkSpeed == 16, "speed restored")
stats.Coins.Value=60
stats.Time.Value=0
t=13
purchase.OnServerEvent:Fire(player)
assert(stats.Coins.Value == 60 and humanoid.WalkSpeed == 16, "time expired")
print("Luau mocks: formatting, independent colour blocks, cooldown, purchase, boost restoration, timeout OK")
'''
    with TemporaryDirectory() as temp:
        path = Path(temp) / "mock.luau"
        path.write_text(harness, encoding="utf-8")
        subprocess.run([luau, str(path)], check=True)

if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--luau")
    parser.add_argument("--luau-compile")
    args=parser.parse_args()
    for day in (6,7):
        check(day)
    if args.luau_compile:
        for path in sorted(SRC.rglob("*.lua")):
            subprocess.run([args.luau_compile,str(path)],check=True,stdout=subprocess.DEVNULL)
        print("All 9 Luau sources compiled")
    if args.luau:
        mock_test(args.luau)
