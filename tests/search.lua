local addon = {}
assert(loadfile("Search.lua"))("WoWProGuideSearch", addon)
assert(addon.Matches("|cffff0000Elune's Tear|r", "Talk to Pelturas", "1033", "tear pelturas"))
assert(addon.Matches("A quest", "Collect 5 [things]", "64^65", "[things]"))
assert(addon.Matches("A quest", "Notes", "64^65", "65"))
assert(not addon.Matches("A quest", "Notes", "64", "missing"))
assert(not addon.Matches("|Tfake-icon|tA quest", "", "64", "fake-icon"))
local wp = {
    step={"Alpha", "Beta", "Alpha other class", "Hidden", "Alpha undead"},
    note={"Find Pelturas", "Find a lake"}, QID={64, 65, 66, 67, 68},
    playerclass={[3]="MAGE"}, playerrace={[5]="Undead"}, active={}, available={},
    CurrentGuideQIDVisibility={[67]=false},
    SemiMatch=function(filter, value) return filter==value end,
}
local ids,total=addon.FindSteps(wp,"alpha","HUNTER","Human")
assert(total==2 and #ids==1 and ids[1]==1)
ids,total=addon.FindSteps(wp,"","HUNTER","Forsaken")
assert(total==3 and ids[3]==5)
ids,total=addon.FindSteps(wp,"65","HUNTER","Human")
assert(#ids==1 and ids[1]==2)
wp.QID[2]="64^67"
ids=addon.FindSteps(wp,"beta","HUNTER","Human")
assert(#ids==1)
wp.QID[2]="64&67"
ids=addon.FindSteps(wp,"beta","HUNTER","Human")
assert(#ids==0)
assert(wp.step[1]=="Alpha" and wp.QID[2]=="64&67")
print("Search tests passed: text, literal characters, IDs, visibility, class, race, and stable indices.")
