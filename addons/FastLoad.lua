local a="https://raw.githubusercontent.com/luojunjun43-del/1/refs/heads/main/QuickGame.json"

return function(b,c)
local function getService(d)
local e=game:GetService(d)
if type(cloneref)=="function"then
local f,g=pcall(cloneref,e)
if f and g then
return g
end
end
return e
end

local d=getService"HttpService"
local e=getService"TeleportService"
local f=getService"Players"
local g=f.LocalPlayer

assert(b and b.ft,"未找到Tab")
assert(c,"未传入 Library")

local h,i=pcall(function()
return request{
Url=a,
Method="GET",
}
end)

if not h or not i or type(i.Body)~="string"then
warn("[快速跳转] JSON 请求失败：",i)
return
end

if i.StatusCode and(i.StatusCode<200 or i.StatusCode>=300)then
warn("[快速跳转] HTTP 状态码：",i.StatusCode)
return
end

local j,k=pcall(function()
return d:JSONDecode(i.Body)
end)

if not j or type(k)~="table"then
warn("[快速跳转] JSON 解析失败：",k)
return
end

local function DirectTeleport(l)
while true do
local m=pcall(function()
e:Teleport(l,g)
end)
if m then
break
end
task.wait(2)
end
end

local l=b.ft:AddGroupbox{
Side="Full",
Name="快速跳转",
Columns=2,
}

local m=0

for n,o in ipairs(k)do
if type(o)~="table"then
warn("[快速跳转] 第 "..n.." 项不是对象")
continue
end

local p=o.Name
local q=tonumber(o.PlaceId)
local r=tonumber(o.GameId)

if type(p)~="string"or p==""then
warn("[快速跳转] 第 "..n.." 项缺少 Name")
continue
end

if not q or q<=0 or q%1~=0 then
warn("[快速跳转] "..p.." 的 PlaceId 无效")
continue
end

if not r or r<=0 or r%1~=0 then
warn("[快速跳转] "..p.." 的 GameId 无效")
continue
end

m+=1

local s=l:AddCard()

local t,u=pcall(function()
s:AddImage("游戏图标"..n,{
GameIcon=true,
GameId=r,
Height=180,
ScaleType=Enum.ScaleType.Fit,
BackgroundTransparency=1,
})
end)

if not t then
warn("[快速跳转] "..p.." 的图片创建失败：",u)
end

s:AddButton("快速跳转"..n,{
Text="快速跳转",
Func=function()
DirectTeleport(q)
end,
})
end
end
