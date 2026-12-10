-- Mock the Current Guide widgets to test filtering, clearing, and click targets.
local widgets = {}
local function Widget()
    local w={scripts={}, value=0, visible=true, text=""}
    setmetatable(w,{__index=function(_,key)
        return function() end
    end})
    function w:SetScript(key, fn) self.scripts[key]=fn end
    function w:HookScript(key, fn) self.scripts[key]=fn end
    function w:IsVisible() return self.visible end
    function w:GetWidth() return 600 end
    function w:GetHeight() return 300 end
    function w:GetValue() return self.value end
    function w:SetValue(v) self.value=v end
    function w:SetText(text)
        self.text=text
        if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
    end
    function w:GetText() return self.text end
    function w:CreateFontString() return Widget() end
    return w
end
function CreateFrame(kind)
    local w=Widget(); widgets[#widgets+1]=w; return w
end
function UnitClass() return "Hunter","HUNTER" end
function UnitRace() return "Human","Human" end
function geterrorhandler() return error end
local frame=Widget()
frame.box=Widget(); frame.scrollbar=Widget(); frame.subtitle=Widget()
frame.rows={}
for i=1,2 do
    local row=Widget()
    row.step=Widget(); row.note=Widget(); row.check=Widget()
    row.iconTexture={tooltip={}}
    frame.rows[i]=row
end
local originalCalls=0
WoWPro={CurrentGuideFrame=frame,step={"Alpha","Beta","Gamma"},
    note={"Start","Middle","Finish"},QID={11,22,33},
    playerclass={},playerrace={},active={},available={},optional={},rank={},
    UpdateCurrentGuidePanel=function() originalCalls=originalCalls+1 end,
    SetActionTexture=function() end,
    QIDsInTable=function() return false end,
    CheckFunction=function(_,row) _G.clickedIndex=row.index end}
WoWProDB={char={currentguide="guide1"}}
WoWProCharDB={Guide={guide1={}},skippedQIDs={}}
local addon={}
assert(loadfile("Search.lua"))("test",addon)
assert(loadfile("WoWProGuideSearch.lua"))("test",addon)
local search=widgets[1]
search:SetText("22")
assert(frame.rows[1].index==2 and rawget(frame.rows[2],"index")==nil)
frame.rows[1].check.scripts.OnClick(nil,"LeftButton",false)
assert(clickedIndex==2)
search:SetText("no match")
assert(rawget(frame.rows[1],"index")==nil and rawget(frame.rows[2],"index")==nil)
local before=originalCalls
search.scripts.OnEscapePressed(search)
assert(search:GetText()=="" and originalCalls>before)
search:SetText("alpha")
WoWProDB.char.currentguide="guide2"
WoWPro.UpdateCurrentGuidePanel()
assert(search:GetText()=="")
print("Panel tests passed: rendering, empty results, original checkbox index, clearing, and guide changes.")
