local _,W=...
local U=W.UI
local columns={
    {key="name",title="Item",x=0,width=228},
    {key="cost",title="Cost",x=230,width=114},
    {key="profit",title="Profit",x=346,width=122},
    {key="roi",title="ROI",x=470,width=78}
}
local visible=12

function U.slider(parent,x,y,height,change)
    local slider=U.place(CreateFrame("Slider",nil,parent),parent,x,y,13,height)
    slider:SetOrientation("VERTICAL")
    slider:SetMinMaxValues(0,1)
    slider:SetValueStep(1)
    U.fill(slider,5,0,3,height,.48,.38,.22,.45)
    slider:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    slider:GetThumbTexture():SetSize(19,28)
    slider:SetScript("OnValueChanged",function(self,value)
        if not self.syncing then change(math.floor(value+.5)) end
    end)
    return slider
end
function U.syncSlider(slider,limit,value)
    slider.syncing=true
    slider:SetMinMaxValues(0,math.max(1,limit))
    slider:SetValue(value)
    slider:SetShown(limit>0)
    slider.syncing=false
end

local function selectRow(line)
    if line.row then
        if U.selected~=line.row.id then U.crafts,U.materialOffset=1,0 end
        U.selected=line.row.id
        U.drawRows()
        U.drawDetails()
    end
end
local function cell(line,x,width,column)
    local b=U.place(CreateFrame("Button",nil,line),line,x,0,width,26)
    b:SetScript("OnClick",function() selectRow(line) end)
    U.tip(b,function() return U.explain(line.row,column) end)
    return U.label(b,2,0,width-5,26,"","GameFontHighlight",column=="name" and "LEFT" or "RIGHT")
end
local function makeRow(parent,index)
    local line=U.place(CreateFrame("Frame",nil,parent),parent,0,(index-1)*26,548,26)
    if index%2==0 then U.fill(line,0,0,548,26,.55,.62,.73,.075) end
    line.chosen=U.fill(line,0,0,548,26,.93,.62,.12,.26)
    line.hover=U.fill(line,0,0,548,26,1,.88,.54,.12)
    line.hover:Hide()
    local icon=U.place(CreateFrame("Button",nil,line),line,0,0,25,26)
    line.icon=U.icon(icon,2,3,20)
    U.itemTip(icon,function()
        if line.row then return line.row.recipe.output.itemID,line.row.product end
    end,function() selectRow(line) end)
    line.name=cell(line,25,203,"name")
    for i=2,#columns do
        local c=columns[i]
        line[c.key]=cell(line,c.x,c.width,c.key)
    end
    for _,b in ipairs({line:GetChildren()}) do
        b:HookScript("OnEnter",function() line.hover:Show() end)
        b:HookScript("OnLeave",function() line.hover:Hide() end)
    end
    return line
end
function U.drawRows()
    local limit=math.max(0,#U.list-visible)
    U.offset=math.max(0,math.min(limit,U.offset))
    U.syncSlider(U.scroll,limit,U.offset)
    for _,c in ipairs(columns) do
        U.arrowTitle(c.button,c.title,W.filters.sort==c.key,W.filters.descending)
    end
    for i,line in ipairs(U.lines) do
        local row=U.list[U.offset+i]
        line.row=row
        line:SetShown(row~=nil)
        if row then
            U.setIcon(line.icon,row.product)
            local warning=U.notice(row,row.result)~="" and U.warn.."! |r" or ""
            local marker=row.recipe.unlearned and U.gold.."[U] |r" or ""
            line.name:SetText(marker..warning..U.itemName(row.product,row.name))
            line.cost:SetText(U.money(row.cost))
            line.profit:SetText(U.money(row.profit,true))
            line.roi:SetText(U.percent(row.roi,true))
            line.chosen:SetShown(row.id==U.selected)
        end
    end
end
function U.createList(parent)
    U.lines={}
    U.listArea=U.place(CreateFrame("Frame",nil,parent),parent,18,122,564,312)
    for _,c in ipairs(columns) do
        local key=c.key
        c.button=U.button(parent,18+c.x,96,c.width,23,c.title,function()
            local f=W.filters
            if f.sort==key then f.descending=not f.descending else f.descending=key~="name" end
            f.sort=key
            U.apply(true)
        end)
    end
    for i=1,visible do U.lines[i]=makeRow(U.listArea,i) end
    U.scroll=U.slider(U.listArea,552,0,312,function(n) U.offset=n U.drawRows() end)
    U.listArea:EnableMouseWheel(true)
    U.listArea:SetScript("OnMouseWheel",function(_,delta)
        U.offset=U.offset-delta*3
        U.drawRows()
    end)
end
