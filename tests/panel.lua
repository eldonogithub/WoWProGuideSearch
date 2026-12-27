-- Mock the Current Guide widgets to test filtering, clearing, and click targets.
local widgets = {}

-- Return a stand-in for a game widget. It remembers what the tests check, and
-- ignores every other call.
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
        -- Is there a text handler to call?
        if self.scripts.OnTextChanged then
            self.scripts.OnTextChanged(self)
        end
    end
    function w:GetText() return self.text end
    function w:CreateFontString() return Widget() end
    return w
end

-- Stand-ins for the game functions the panel calls
function CreateFrame(kind)
    local w=Widget()
    widgets[#widgets+1]=w
    return w
end
function UnitClass() return "Hunter","HUNTER" end
function UnitRace() return "Human","Human" end
function IsShiftKeyDown() return false end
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
-- Find keeps neighboring steps and jumps to the next match from the tracker.
WoWProDB.char.currentguide="guide1"
WoWPro.UpdateCurrentGuidePanel()
WoWPro.rows={{index=2}}
WoWPro.note={"route start","route middle","route finish"}
search:SetText("route")
widgets[3].scripts.OnClick() -- Filter -> Find
assert(frame.scrollbar:GetValue()==1 and frame.rows[1].index==2)
widgets[5].scripts.OnClick() -- Next -> step 3
assert(frame.scrollbar:GetValue()==2 and frame.rows[1].index==3)
widgets[5].scripts.OnClick() -- Wrap to step 1; surrounding step 2 stays visible.
assert(frame.scrollbar:GetValue()==0 and frame.rows[1].index==1 and frame.rows[2].index==2)
widgets[4].scripts.OnClick() -- Previous wraps to step 3.
assert(frame.rows[1].index==3)
frame.scrollbar:SetValue(0)
WoWPro.UpdateCurrentGuidePanel() -- Ordinary scrolling does not jump back.
assert(frame.rows[1].index==1)
search:SetText("no match")
assert(frame.rows[1].index==1 and frame.rows[2].index==2)
search:SetText("22")
assert(frame.rows[1].index==2)
frame.rows[1].check.scripts.OnClick(nil,"LeftButton",false)
assert(clickedIndex==2 and not WoWProCharDB.Guide.guide1.completion)
print("Panel tests passed: rendering, empty results, original checkbox index, clearing, and guide changes.")
print("Find tests passed: current-step selection, navigation, wraparound, context, scrolling, and unchanged progress.")
