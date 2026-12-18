((getgenv and getgenv()) or _G).DxZ_NoIntro = true
local DEFAULT_DISPLAYNAME = "Player"
local DEFAULT_USERNAME = "username"
local DEFAULT_AVATAR = "rbxasset://textures/face.png"

do
	local DXZ_CACHE_VER = "v7e"
	local env = (getgenv and getgenv()) or _G
	local mem = env.DxZ_ImgMem or {}
	env.DxZ_ImgMem = mem
	local state, queued = {}, {}
	local function validImg(b) return type(b) == "string" and #b > 64 and (b:sub(1, 4) == "\137PNG" or b:sub(1, 2) == "\255\216") end
	local function cacheFile(name) return "DxZ_c_" .. DXZ_CACHE_VER .. "_" .. name end
	local function fetch(name)
		if mem[name] then return mem[name] end
		local cf = cacheFile(name)
		local okc, d = pcall(function() if isfile and readfile and isfile(cf) then return readfile(cf) end end)
		if okc and validImg(d) then mem[name] = d return d end
		local body = game:HttpGet(DXZ_BASE .. name)
		if validImg(body) then
			mem[name] = body
			pcall(function() if writefile then writefile(cf, body) end end)
		end
		return body
	end
	function DxZImg(name)
		if mem[name] then return mem[name] end
		if state[name] == "busy" then
			local w0 = os.clock()
			while state[name] == "busy" and os.clock() - w0 < 25 do task.wait() end
			if mem[name] then return mem[name] end
		end
		return fetch(name)
	end
	function DxZPrefetch(list, workers)
		local q, qi = {}, 0
		for _, n in ipairs(list) do if not mem[n] and not queued[n] then queued[n] = true; q[#q + 1] = n end end
		for _ = 1, workers or 4 do
			task.spawn(function()
				while true do
					qi = qi + 1
					local n = q[qi]
					if not n then return end
					if not mem[n] then
						state[n] = "busy"
						pcall(fetch, n)
						state[n] = "done"
					end
					task.wait()
				end
			end)
		end
	end
end

local AutoFarm = true
local AutoRetry = true
local AutoReload = true
local AutoRefill = true
local MultiHit = true
local Noclip = true
local AutoSkip = true
local MultiHitCount = 9

local Config = {
	NapeScale = 0.5,
	Height = 300,
	Speed = 500,
	OrbitRadius = 50,
	OrbitSpeed = 200,
	ClickDelay = 0,
	ClickRange = 60,
		SkipKey = Enum.KeyCode.E,
	HeadName = "Head",
	TargetTimeout = 0,
	TargetSkip = 0,

	MissionPath = "",

	BossBarPath = "",
}

Config.CannonImpactCount = 10
Config.BossLeadDist = 120
Config.WaveLeadDist = 160
Config.BossLureDown = 30
Config.BossLureHold = 1
Config.BossNearRefill = 250
Config.RemoteSlashGap = 0.9
Config.RemoteRange = 300
Config.HardenAttrs = { "Hardened", "Hardening", "IsHardened", "IsHardening", "Crystallized", "Invulnerable", "Invincible", "Immune", "Blocking", "IFrames" }
Config.HardenEffectNames = { "harden", "crystal" }
Config.HardenMaxHold = 3
Config.ThunderHeight = 150
Config.ExplodeArg = 2.5
Config.CannonRestSeconds = 4
Config.CannonHoverHeight = 15
Config.CannonOscSpeed = 500
Config.CannonOscAmp = 10
Config.CannonSkillSlots = { [2] = true, [3] = true }
Config.ThunderCannonMin = 5
Config.ThunderCannonP1Min = 4
Config.ThunderLastSpearTitans = true
Config.ThunderBossSpears = 7
Config.ThunderBossGap = 1.5
Config.ColossalSkillCd = 80
Config.ThunderCannonDeep = 50
Config.ThunderCannonHits = 8
Config.ThunderCannonGap = 0.5
Config.CannonShootCD = 5
Config.StartDelay = 0
Config.AutoDetectMission = false

local Mode = { weapon = "Blades", remote = false, modifyNapes = true }
function Mode.slice() end
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

local Library, ThemeManager, SaveManager
 do
	local DxUI = (function()

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local lp = Players.LocalPlayer

local UI_NAME = "DxZ_UI"
local genv = (getgenv and getgenv()) or _G

do
	if genv.DxZ_UI_Destroy then pcall(genv.DxZ_UI_Destroy) end
end

local WHITE = Color3.new(1, 1, 1)
local TXT = Color3.fromRGB(244, 247, 255)
local DIM = Color3.fromRGB(150, 156, 172)
local FONT, FONTB = Enum.Font.GothamBold, Enum.Font.GothamBlack
local QUINT = Enum.EasingStyle.Quint

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(parent, r)
	return new("UICorner", { CornerRadius = (r >= 99) and UDim.new(1, 0) or UDim.new(0, r) }, parent)
end
local function stroke(parent, thick, transp)
	return new("UIStroke", { Thickness = thick, Transparency = transp, Color = Color3.fromRGB(196, 199, 206), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end
local function tw(obj, t, props, style)
	local tween = TweenService:Create(obj, TweenInfo.new(t, style or QUINT, Enum.EasingDirection.Out), props)
	tween:Play()
	return tween
end
local function seq2(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end
local function glass(parent, x, y, w, h, r)
	local f = new("Frame", {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0, BorderSizePixel = 0,
	}, parent)
	corner(f, r or 16)
	stroke(f, 1.5, 0.7)
	new("UIGradient", { Rotation = 90, Transparency = seq2(0.88, 0.97) }, f)
	return f
end
local function frost(f)
	f.BackgroundColor3 = Color3.fromRGB(24, 24, 27)
	local g = f:FindFirstChildOfClass("UIGradient")
	if g then g.Transparency = seq2(0.28, 0.42) end
end
local function label(parent, text, size, font, x, y, w, h, align)
	return new("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextSize = size, Font = font or FONT, TextColor3 = TXT,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		TextXAlignment = align or Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
	}, parent)
end
local function makePill(parent, z)
	local f = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = z or 3 }, parent)
	corner(f, 99)
	new("UIGradient", { Rotation = 90, Transparency = seq2(0.62, 0.9) }, f)
	local st = stroke(f, 1, 0.3)
	return f, st
end
local function isPress(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function v2(pos) return Vector2.new(pos.X, pos.Y) end
local function setGlow(lbl, on, offColor)
	local g = lbl:FindFirstChild("Glow")
	if on then
		lbl.TextColor3 = WHITE
		if not g then
			g = new("UIStroke", { Name = "Glow", Color = WHITE, Thickness = 1.4, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, lbl)
			TweenService:Create(g, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.85 }):Play()
		end
	else
		lbl.TextColor3 = offColor or TXT
		if g then g:Destroy() end
	end
end

local owners = {}
local function ikey(i)
	if i.UserInputType == Enum.UserInputType.Touch then return i end
	return "mouse"
end
local function claim(input)
	local k = ikey(input)
	local t = owners[k]
	if t and os.clock() - t < 60 then return false end
	owners[k] = os.clock()
	return true
end

local function track(startInput, onMove, onEnd)
	local isTouch = startInput.UserInputType == Enum.UserInputType.Touch
	local conns, finished = {}, false
	local lastPos = v2(startInput.Position)
	local function finish()
		if finished then return end
		finished = true
		for _, c in ipairs(conns) do c:Disconnect() end
		owners[ikey(startInput)] = nil
		onEnd(lastPos)
	end
	conns[#conns + 1] = UIS.InputChanged:Connect(function(i)
		local ok
		if isTouch then ok = (i == startInput) else ok = (i.UserInputType == Enum.UserInputType.MouseMovement) end
		if ok then lastPos = v2(i.Position); onMove(i.Position) end
	end)
	conns[#conns + 1] = UIS.InputEnded:Connect(function(i)
		if i == startInput or ((not isTouch) and i.UserInputType == Enum.UserInputType.MouseButton1) then finish() end
	end)
end

local gui = new("ScreenGui", {
	Name = UI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
do
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
	local parent
	local ok = pcall(function() parent = (gethui and gethui()) or game:GetService("CoreGui") end)
	if not ok or not parent then parent = lp:WaitForChild("PlayerGui") end
	local old = parent:FindFirstChild(UI_NAME)
	if old then old:Destroy() end
	local okSet = pcall(function() gui.Parent = parent end)
	if not okSet then gui.Parent = lp:WaitForChild("PlayerGui") end
end

local conns = {}
local active = {}
local openDD = nil
local ddLock = nil
local changedHook = nil
local tabUpdate, tabWheel = nil, nil
local floatSync = nil
local expanding = false
local winDirty, rimFrame = false, nil
local function closeDD() if openDD then openDD.close() end end

local BW, BH = 846, 476
local shell = new("Frame", {
	Name = "shell", AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromOffset(BW, BH),
	BackgroundTransparency = 1, BorderSizePixel = 0,
}, gui)
local uiScale = new("UIScale", { Scale = 1 }, shell)
local bg = new("Frame", { Name = "bg", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Active = true }, shell)
local bgCorner = corner(bg, 30)
local bgStroke = stroke(bg, 1.5, 0.3)
new("UIGradient", {
	Rotation = 55,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 37, 46)),
		ColorSequenceKeypoint.new(0.62, Color3.fromRGB(10, 11, 14)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 9, 12)),
	}),
}, bg)
local flat = new("Frame", { Name = "flat", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, shell)
local win = new("CanvasGroup", { Name = "win", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, shell)
local content = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset((BW - 732) / 2, 14), Size = UDim2.fromOffset(732, 432) }, flat)

local winX, winY, curScale = 0, 0, 1
local INTRO = not genv.DxZ_NoIntro
local blurFx, erenBaseAsset = nil, nil
local introDone = not INTRO
local minimized, busy = INTRO, INTRO
shell.Visible = not INTRO
local function vp()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end
local function maxScaleFor()
	local v = vp()
	return math.max(0.4, math.min(1.6, v.X / BW, v.Y / BH))
end
local function clampPos()
	local v = vp()
	local w = BW * curScale
	winX = math.clamp(winX, 70 - w, v.X - 70)
	winY = math.clamp(winY, 0, v.Y - 50)
end
local function applyWin()
	uiScale.Scale = curScale
	shell.Position = UDim2.fromOffset(winX, winY)
	if floatSync then floatSync() end
end
do
	local v = vp()
	curScale = math.clamp(math.min(v.X / (BW + 40), v.Y / (BH + 40)), 0.3, 1.5)
	winX = (v.X - BW * curScale) / 2
	winY = (v.Y - BH * curScale) / 2
	applyWin()
end

local uiWind = { w = 0, v = 0, pull = 0 }
do
	local DATA = {
		base = { "jpg", "bg_base.jpg" },
		blink1 = { "png", "bg_blink1.png" },
		blink2 = { "png", "bg_blink2.png" },
		blink3 = { "png", "bg_blink3.png" },
		flare = { "png", "bg_flare.png" },
		jaw = { "png", "bg_jaw.png" },
		hair = { "png", "bg_hair.png" },
		glow = { "png", "bg_glow.png" },
		shard1 = { "png", [==[
iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAQAAAAAYLlVAAAFRElEQVR42u3ZW2wcdxkF8N/8Z2xvnHgTxyGm8EDz0LRUgMQlvFBRJCpE+8IDl7RSS7mIIiKB
qqoV4gGpXKQgQGmRUJW3AAFxqyhqkYpqc1OUUqDQlIgSKkgTO0pCjYVrcFN758KDd33bsb2zjsiLZx9G2pHmnPOd833z7Ww048oewSaBjR+x6MoSyBTdUwiX
Qf+NBhRXhkCMd/u1p72u23tthECkkPgGUneJ6caIsKEA5+5ynXH3u8Z75d3cLWwIftgXFb7rP46707C8eg3Chgw4aMgJT6n7m3M+rah+v9B1/DI3uMOsI3Kp
Hr+01y2yqncMXavv84DEY07pleJlI+5QrzoTQtf+7/c25/1ITSrV0OuvJnyqqg2hS/2DDsodNSloyORSsUe93Tuq2RC61P8Fr3HSqK1mZXKZVGTK4w7YXmUi
hC7gM2/xSXPN+OVN+Eyqz+9M+FiViRC6MCB2SK+f+6NaE3ieRiqV+KkbvKlzG6oSSGRuc6N/+ZY+DZlswYJMKnbOE+7W16kNoaL6XN3nccQFiXQZfC43Z4sR
l3y8UxtC5fjda68TftaMX7ZQg0UakSNucn1nNoSK8HvdJ/Vts/Il8NmSJDQkzhp1QOjEhlCx/x9UM+KY/gX/l1ZhvgYNWz2i5tZObAiVpv8H3GzKYb3Stgos
WpDJzTnsg/asb0PoWD29vowjzurRaAZwJYl5Gg1bPG/UPevbECqMn3tc6zk/ttVcU2nZJ5WLRAY9artb1rMhdBy/PT6Lh8wolhiQtwWxECRiPQo/8JH11pTQ
cfwO2mHUMf3mlvm9UnssEQsYcNJJd6/9fAwdxu8m+037Js0n3+LwXSRQCGKxWBBLROp+4uq115TQkfr53feov6g122/p9JuH1wRvwceCHqlHfHitNSV05P8n
XO+0Iwaa0y9va71oAT6WSARBItjmOecdWN2G0AH8sC8pfN00pZ3fil1cUoOg32P2rb6mhI7iN+S4Uf3mSlsuKYFfPNf81xOrrymho933FV9VlMz+du3tVWDA
n035aPlECOvuvockvuOZFdN/ecuFEgKLSYht8Qvv9MYyG8I6/n/IPmcdXvHwbW+5uIRE60qkZsrTPqPWbkPoYPd9wEVhYftbreXK4FvnYMAzEne22xDW1H+/
1/q9h9Wbz/+1Wm6tKgRBr1+5uX1NiWZWh3+z34rs9wdbmtM/p6mo9YlFzW+iFVda11vnxIx9aj4nY/GFRlhz9+3z/YXlY/2WW1mDRI9EpJCaM2fQi97qfcuH
UnkFEqnbHXXRe0w1/V/UHpUobVUhbl6DQiGx1Q47bdcvNWnMcWdEixVI1tx9v2bcoFnFuoVuUSOVS/Sr22lIXWHaBc8ac8bLTYRiqdby5eNeez3pe+pmFSV+
xwuq51/SNRSCmrqdrlIXu2TCSaecM71EWpAvf6HVbkFQuMazErcaUZeXhCoWixRyhUivbV5tt0E1DS/5u9PGTS6DLZqWlLhdZsCDan7ocUOyJlhrpkXIZQqJ
HXbZbZdtIpPOedK4CY0lUiKFQiFbY9zOtE//93vYpHf5p9pCrCjkcj22GTJst0GJaeedNe6imRLYDn/rle++h5wxLJNreEWi35BhVxnW45IJp4x5oRQ2r/pj
c2X87nOdP3lIr2k1OwzbY5d+qX+74JhxL61wt6AqbLkFQeH1fmOH2z3vDV6lLjLjtBeMmegsVFWPZJn+1G12+YdrXW3cU8a8aK5aqDZCIBP5isyIE5fD3eoW
LI9jqJLly1OB1kMov9xlrkKgkG7+Z7RJYJPAJoFNAv/f439kNnu3v7/xlgAAAABJRU5ErkJggg==]==] },
		shard2 = { "png", "bg_shard2.png" },
		shard3 = { "png", [==[
iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAQAAAAAYLlVAAADuElEQVR42u3XzW8UdRzH8ddvZrbPhYIUSUUkStC7T9FEIh7wrGA8ePHgX2BiOJgYH+pFE5VI
MJgQD0aJF+MJ4wEPcvApxhNcNBqICDVVSunj7s6Mh522u3S33dYELzOTPc5+39/37/v5zW/CrP/3ipQAJUAJUAKUACVACVAClACbvYJEEP4rQLLJ52KpegHS
aCNHLr8VBiKR1JhxdxqRy6VSmUyOIBKLRN35STYsPlbH88bd4YAvkZkw5aoZV92w2GJhXT9hdqPiecgbDuFzp/xpRK/temw3oGJBZNq0Sxb8Yda1VQ0EoRmn
e4BIkNrqRS+L/eJdZ/VKLEotytRFgkF9dug1asQWmapgwpQrhZ/qZg0k6njWq+4z55SPzRhSk8plcqlcKlNTU5ULIgMqtht2uz6jhR+um3Ze7DeTgrwbgIb4
/V7xHL7xjgu2oFaUzpbvVI64GMOG7FwmEvToMWTYNrEnjTjqvCBbD6AxdBUvOWqLi044I+hXlcrksiaAtOi8UXwpC3EB1EjPvF6Hxd5zqTELybri654w7hF8
6gOThmUWVhVvhDAqSq5gxMtxjMXm7HfYD45bKEZxjRmIkBnzmhfwnRN+NCC5qfcVjFCUX4KIWnaEilzVQQ865StEsrWGcCXtbxpzzYdOSw2qrVrxJYxQlGpX
PFaxqN8zIm/7XdS8IyQdt9mHve4QvnDSRUNYbBG+BJGxXGz1EjRmYNY+h33vuGox0h1j2Jr2Xx1zVp+em3pvHbu4RX4rRtJJfXuA1rR/5BM3DKmrF0OWrtP7
zQiJRQOOtFO/GqA17eccc96woL5q3DpHrrV8bM4+T7dX387AStpPOiPoU2tbfK3ILd1L6h/opL4VIIgcMO5RfOakSYOyQny64cjFElUDjgid1TenIJZ6zNe4
4C3n9KuYL16iebHy3UYukojMu2c99c0GAvqdNudn/RIT/vaXSTNqxQYa5IWRfM3IRSoyNY+vr75TDHfaba8dduqzYNqEyybMmJdJVPRIis01aoOxNPVdqF8N
EEQtskbsNuouu/Sru+6Ky667YVGQ6FORLO/0zVP/VHfqOxkIxasja2Ifss0ee+0yIDFn0jWTpiwIYj16JBKpmoPu71b9+geSBkhoQWHUHnvdZqd+VXP+MWlK
VdVWhzeifiMnolDg5C1dNZZojzHDWHSvn7zfvfrNHUrbL9Ggre6W+nYj6jcLsNYSheL4fUu+jJpP+aH4ZZv5m80DNKNsovPy87wEKAFKgBKgBCgBSoCl61+4
Z8rNm2fkmgAAAABJRU5ErkJggg==]==] },
	}
	local EW, EH = 1024, 576
	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local map = {}
	for i = 1, 64 do map[B64:byte(i)] = i - 1 end
	local function decode(str)
		if #str < 200 then return DxZImg(str) end
		local out, buf, bits = {}, 0, 0
		for i = 1, #str do
			local v = map[str:byte(i)]
			if v then
				buf, bits = buf * 64 + v, bits + 6
				if bits >= 8 then
					bits = bits - 8
					local d = 2 ^ bits
					out[#out + 1] = string.char(math.floor(buf / d))
					buf = buf % d
				end
			end
		end
		return table.concat(out)
	end
	local assets = {}
	local function asset(name)
		if assets[name] ~= nil then return assets[name] end
		local ok, id = pcall(function()
			local get = getcustomasset or getsynasset
			local file = "DxZ_eren3_" .. name .. "." .. DATA[name][1]
			writefile(file, decode(DATA[name][2]))
			return get(file)
		end)
		assets[name] = (ok and id) or false
		if not ok then warn("[DxZ] không nạp được ảnh nền " .. name .. ": " .. tostring(id)) end
		return assets[name]
	end

	local art = new("CanvasGroup", { Name = "art", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1 }, bg)
	uiWind.artCorner = corner(art, 30)
	local ZOOM = 1.16
	local camW, camH = BW * ZOOM, BH * ZOOM
	local cam = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(BW / 2, BH / 2), Size = UDim2.fromOffset(camW, camH) }, art)
	local TONE = Color3.fromRGB(150, 150, 150)
	local function img(name, parent, props)
		props.BackgroundTransparency, props.BorderSizePixel = 1, 0
		props.ImageColor3 = props.ImageColor3 or TONE
		props.Image = asset(name) or ""
		return new("ImageLabel", props, parent)
	end

	local stage = new("Frame", { Name = "stage", AnchorPoint = Vector2.new(590 / EW, 390 / EH), Size = UDim2.fromOffset(EW, EH), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 1, Active = false }, art)
	local stageScale = new("UIScale", { Scale = camW / EW }, stage)
	uiWind.stageG = new("Frame", { Name = "stageG", AnchorPoint = Vector2.new(590 / EW, 390 / EH), Size = UDim2.fromOffset(EW, EH), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 10, Active = false }, art)
	uiWind.stageGScale = new("UIScale", { Scale = camW / EW }, uiWind.stageG)
	local half = Vector2.new(0.5, 0.5)
	local function lay(name, x, y, w, h, z, tint)
		return new("ImageLabel", {
			BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset(name) or "", ImageColor3 = tint or WHITE,
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z, Active = false,
		}, stage)
	end
	local baseI = lay("base", 0, 0, EW, EH, 1)
	local lids = {}
	for i = 1, 3 do
		lids[i] = lay("blink" .. i, 351, 0, 418, 251, 2)
		lids[i].ImageTransparency = 1
	end
	local mouthI = lay("jaw", 0, 0, EW, EH, 3, Color3.fromRGB(16, 11, 11))
	mouthI.Visible = false
	local jawP = new("Frame", { AnchorPoint = half, Position = UDim2.fromOffset(756, 270), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 4, Visible = false }, stage)
	local jawI = new("ImageLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("jaw") or "", Position = UDim2.fromOffset(1 - 756, 1 - 270), Size = UDim2.fromOffset(EW, EH), ZIndex = 4, Active = false }, jawP)
	local hairI = lay("hair", 0, 0, EW, EH, 5)
	hairI.Visible = false
	local shade = new("Frame", { Size = UDim2.fromOffset(EW, EH), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.58, BorderSizePixel = 0, ZIndex = 6, Active = false }, stage)
	local GL = Color3.fromRGB(238, 246, 255)
	local function glowImg(z)
		local f = new("ImageLabel", { AnchorPoint = half, BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("glow") or "", ImageColor3 = GL, ImageTransparency = 1, ZIndex = z, Active = false }, uiWind.stageG)
		return f
	end
	local g1, g2, g3 = glowImg(7), glowImg(7), glowImg(7)
	local fl1 = new("ImageLabel", { AnchorPoint = half, BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("flare") or "", ImageColor3 = GL, ImageTransparency = 1, Size = UDim2.fromOffset(460, 90), ZIndex = 7, Active = false }, uiWind.stageG)
	local fl2 = new("ImageLabel", { AnchorPoint = half, BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("flare") or "", ImageColor3 = GL, ImageTransparency = 1, Position = UDim2.fromOffset(305, 212.5), Size = UDim2.fromOffset(270, 105), ZIndex = 7, Active = false }, uiWind.stageG)

	uiWind.ring = function(parent, pos, d0, d1, z)
		if true then return end
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Active = false, ZIndex = z, Position = pos, Size = UDim2.fromOffset(d0, d0) }, parent)
		corner(f, 99)
		local st = new("UIStroke", { Thickness = 2, Color = WHITE, Transparency = 1 - 0.55 * 0.9 }, f)
		local info = TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(f, info, { Size = UDim2.fromOffset(d1, d1) }):Play()
		TweenService:Create(st, info, { Transparency = 1 }):Play()
		task.delay(1.4, function() pcall(function() f:Destroy() end) end)
	end
	uiWind.roarStart = function()
		if (not minimized) and not busy then
			for i = 0, 2 do
				task.delay(i * 0.22, function()
					if (not minimized) and not busy then pcall(uiWind.ring, cam, UDim2.fromScale(0.526, 0.68), camW * 0.04, camW * 0.84, 8) end
				end)
			end
		end
		if uiWind.onRoar then pcall(uiWind.onRoar) end
	end

	local veil = new("Frame", { Name = "veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9, Active = false }, art)
	local vigs = {}
	for i, d in ipairs({ { 0, 0, 0.34, 1, 0 }, { 0.66, 0, 0.34, 1, 180 }, { 0, 0, 1, 0.34, 90 }, { 0, 0.66, 1, 0.34, 270 } }) do
		local f = new("Frame", { Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(d[3], d[4]), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 9, Active = false, Visible = false }, art)
		new("UIGradient", { Rotation = d[5], Transparency = NumberSequence.new(1, 1) }, f)
		vigs[i] = f
	end
	uiWind.veilSet = function(a, vg)
		uiWind.vg = vg
		veil.BackgroundTransparency = 1 - math.clamp(a, 0, 1)
		for _, f in ipairs(vigs) do
			f.Visible = vg > 0.01
			if f.Visible then f:FindFirstChildOfClass("UIGradient").Transparency = NumberSequence.new(1 - math.clamp(vg, 0, 1), 1) end
		end
	end

	local layer = new("Frame", { Name = "shards", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }, bg)
	local list = {}
	for i = 1, 20 do
		local size = (i <= 4) and math.random(46, 74) or math.random(16, 38)
		local f = img("shard" .. (i % 3 + 1), layer, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size) })
		list[i] = {
			f = f, depth = 0.35 + math.random() * 0.65, x = math.random(0, BW), y = math.random(0, BH),
			vx = math.random(-10, 10), vy = -math.random(4, 18), r = math.random(0, 359), vr = math.random(-25, 25),
		}
	end

	local function ease(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
	local function rnd(a, b) return a + math.random() * (b - a) end
	local t, blAt, nextBlink = 0, -9, 1.5
	local rt, rp, nr = -1e9, 1, 9
	local exh = -1e9
	local mo, acc, lastForce = 0, 0, nil
	local steam, freeP = {}, {}
	uiWind.openEyes = function() uiWind.shut = false; blAt = t - 0.19; nextBlink = t + 3 end
	uiWind.exhale = function() exh = os.clock(); nr = t + 20 end
	local function puff()
		local f = table.remove(freeP)
		if not f then
			f = new("ImageLabel", { AnchorPoint = half, BackgroundTransparency = 1, BorderSizePixel = 0, Image = asset("glow") or "", ImageColor3 = Color3.fromRGB(223, 232, 230), ZIndex = 8, Active = false }, stage)
		end
		f.Visible = true
		return f
	end
	local function spawnPuff(big)
		if #steam >= 70 then return end
		local m = math.random() < 0.7
		local x = m and rnd(470, 580) or (math.random() < 0.5 and rnd(180, 330) or rnd(780, 960))
		local y = m and rnd(370, 430) or rnd(500, 590)
		steam[#steam + 1] = { f = puff(), x = x, y = y, vx = (m and -rnd(15, 70) or rnd(-15, 15)) * (1 + big * 2), vy = -rnd(18, 55) + (m and 20 or 0), s = rnd(30, 70), age = 0, life = rnd(1.6, 3.2), a = big > 0 and 1 or 0.6 }
	end
	local function doRoar(p)
		rt, rp = os.clock(), p
		uiWind.roarStart()
		if p < 1 then return end
		uiWind.w = uiWind.w + 0.2
		for _ = 1, 10 do spawnPuff(1) end
		for _, o in ipairs(list) do
			local dx, dy = o.x - 530 * BW / 1024, o.y - 330 * BH / 576
			local d = math.sqrt(dx * dx + dy * dy)
			if d < 1 then d = 1 end
			o.kx, o.ky = dx / d * 900 * o.depth, dy / d * 900 * o.depth
		end
	end
	conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
		if not gui.Enabled then return end
		dt = math.min(dt, 0.05)
		t = t + dt
		local now = os.clock()
		local vis = (not minimized) or busy
		layer.Visible, art.Visible = (not minimized) and not busy, vis
		local fr = uiWind.force
		if fr and fr.name == "roar" and fr ~= lastForce then
			lastForce = fr
			doRoar(1)
		elseif not fr and t > nr then
			doRoar(0.55)
			nr = t + rnd(14, 20)
		end
		local rs = now - rt
		local roar = (rs < 0 or rs > 2.6) and 0 or rp * ease(rs / 0.09) * (1 - ease((rs - 1.95) / 0.65))
		local rj = rs < 0 and 0 or ease(rs / 0.16) * (1 - ease((rs - 2.05) / 0.55)) * (rp < 1 and 0.7 or 1)
		local es = now - exh
		local eh = (es > 0 and es < 5) and ease(es / 0.5) * (1 - ease((es - 4) / 1)) or 0
		uiWind.I = roar * (rp < 1 and 0.6 or 1)
		if not vis then return end

		local W = uiWind
		W.v = W.v + (36 * (W.pull - W.w) - 12 * W.v) * dt
		W.w = W.w + W.v * dt

		local ph = t * 1.45
		local br = math.sin(ph)
		local ex = math.max(0, -math.cos(ph))
		local want = math.max(rj * (1 + 0.07 * math.sin(t * 47)), eh * (0.45 + 0.08 * math.sin(t * 5)), ex * 0.07)
		mo = mo + (want - mo) * math.min(1, dt * 14)

		if t > nextBlink then blAt = t; nextBlink = t + rnd(2.8, 5.5) end
		local a = t - blAt
		local b
		if a < 0.11 then b = a / 0.11 elseif a < 0.19 then b = 1 elseif a < 0.43 then b = 1 - (a - 0.19) / 0.24 else b = 0 end
		if uiWind.shut then b = 1 end
		local f = (b > 0.82 and 2) or (b > 0.5 and 1) or (b > 0.15 and 0) or -1
		for i = 1, 3 do lids[i].ImageTransparency = (f == i - 1) and 0 or 1 end

		local F = (rp < 1) and 0 or roar
		local bk = uiWind.vg or 0
		local Z = (1.16 - 0.14 * F) * (1 - bk) + (1.17 - 0.25 * F + (F > 0 and math.sin(t * 38) * 0.012 * F or 0)) * bk
		local zs = BW * Z / EW
		stageScale.Scale = zs * (1 + 0.008 * br + 0.025 * roar)
		stage.Position = UDim2.fromOffset(BW / 2 + (590 - EW / 2) * zs, BH / 2 + (390 - EH / 2) * zs + (-br * 7) * zs)
		uiWind.stageG.Position, uiWind.stageGScale.Scale = stage.Position, stageScale.Scale
		shade.BackgroundTransparency = 1 - (0.42 - 0.18 * roar) * (1 - bk)

		local open = mo > 0.01
		mouthI.Visible, jawP.Visible, hairI.Visible = open, open, open
		if open then
			jawP.Position = UDim2.fromOffset(756, 270 + 14 * mo)
			jawP.Rotation = math.deg(-0.13 * mo)
		end

		local open1 = 1 - b
		local eY = 148
		local function setG(g, r, al)
			g.Position = UDim2.fromOffset(601, eY)
			g.Size = UDim2.fromOffset(r * 2, r * 2)
			g.ImageTransparency = 1 - math.clamp(al, 0, 1)
		end
		setG(g1, 62 + 10 * br + 30 * roar, (0.6 + 0.15 * br + 0.4 * roar) * open1)
		setG(g2, 220 + 60 * roar, (0.1 + 0.1 * roar) * open1)
		setG(g3, 14, open1)
		local fa = math.clamp(0.25 + 0.15 * br + roar, 0, 1) * open1
		fl1.Position = UDim2.fromOffset(601, eY)
		fl1.ImageTransparency = 1 - fa
		fl2.ImageTransparency = 1 - fa

		acc = acc + dt * (5 + ex * 26)
		while acc > 1 do acc = acc - 1; spawnPuff(0) end
		if eh > 0 and math.random() < 0.5 and #steam < 70 then
			steam[#steam + 1] = { f = puff(), x = rnd(470, 590), y = rnd(375, 430), vx = -rnd(60, 230), vy = rnd(-35, 60), s = rnd(34, 70), age = 0, life = rnd(1.2, 2.4), a = eh * 0.7 }
		end
		local i = 1
		while i <= #steam do
			local p = steam[i]
			p.age = p.age + dt
			if p.age >= p.life then
				p.f.Visible = false
				freeP[#freeP + 1] = p.f
				table.remove(steam, i)
			else
				p.x = p.x + (p.vx + W.w * 200) * dt
				p.y = p.y + p.vy * dt
				p.vx = p.vx * (1 - dt)
				local q = p.age / p.life
				local s = p.s * (1 + q * 2.6)
				p.f.Position = UDim2.fromOffset(p.x, p.y)
				p.f.Size = UDim2.fromOffset(s, s)
				p.f.ImageTransparency = 1 - math.clamp(p.a * math.sin(math.pi * q) * 0.45, 0, 1)
				i = i + 1
			end
		end

		for _, o in ipairs(list) do
			o.x = (o.x + (o.vx + W.w * 650 * o.depth) * dt + 60) % (BW + 120) - 60
			o.y = (o.y + o.vy * dt + 60) % (BH + 120) - 60
			if o.kx then
				o.x, o.y = o.x + o.kx * dt, o.y + o.ky * dt
				o.kx, o.ky = o.kx * (1 - dt * 3), o.ky * (1 - dt * 3)
			end
			o.r = o.r + (o.vr + W.w * 280 * o.depth) * dt
			o.f.Position = UDim2.fromOffset(o.x, o.y)
			o.f.Rotation = o.r
			local gleam = math.max(0, math.sin(o.r * 0.035 + t * 0.7)) ^ 6
			o.f.ImageTransparency = math.clamp(0.55 - 0.3 * o.depth - 0.3 * gleam, 0, 1)
		end
	end)

end

local Pill = {}
Pill.__index = Pill
function Pill.new(frame, vertical, o)
	o = o or {}
	return setmetatable({
		f = frame, v = vertical,
		a = { x = 0, v = 0, t = 0 }, b = { x = 0, v = 0, t = 0 },
		ka = 200, kb = 200,
		base = o.base or 0, thick = o.thick or 0,
		pump = 0, pumpT = 0, pumpV = 0, pumpSize = o.pumpSize or 0,
		stroke = o.stroke, cb = o.cb, on = false,
	}, Pill)
end
function Pill:wake()
	if not self.on then self.on = true; active[#active + 1] = self end
end
function Pill:to(s, e, snap, m)
	m = m or 1
	local fwd = e > self.b.t or s > self.a.t
	self.a.t, self.b.t = s, e
	self.ka = (fwd and 150 or 320) * m
	self.kb = (fwd and 320 or 150) * m
	if snap then
		self.a.x, self.b.x, self.a.v, self.b.v = s, e, 0, 0
		self:draw()
		return
	end
	self:wake()
end
function Pill:draw()
	local w = math.max(4, self.b.x - self.a.x)
	local ext = w - (self.b.t - self.a.t)
	local grow = 1 + math.min(0.16, math.max(0, ext) / 260)
	local thick = self.thick * grow + self.pump * self.pumpSize
	local base = self.base - (thick - self.thick) / 2
	local k1, k2, k3, k4 = math.floor(base * 8), math.floor(self.a.x * 8), math.floor(thick * 8), math.floor(w * 8)
	if k1 ~= self.c1 or k2 ~= self.c2 or k3 ~= self.c3 or k4 ~= self.c4 then
		self.c1, self.c2, self.c3, self.c4 = k1, k2, k3, k4
		if self.v then
			self.f.Position = UDim2.fromOffset(base, self.a.x)
			self.f.Size = UDim2.fromOffset(thick, w)
		else
			self.f.Position = UDim2.fromOffset(self.a.x, base)
			self.f.Size = UDim2.fromOffset(w, thick)
		end
	end
	if self.stroke then
		local sv = math.floor((0.3 - 0.25 * math.clamp(self.pump, 0, 1)) * 200)
		if sv ~= self.cs then
			self.cs = sv
			self.stroke.Transparency = sv / 200
		end
	end
	if self.cb then self.cb(self) end
end
function Pill:step(dt)
	local done = true
	local o, k = self.a, self.ka
	for n = 1, 2 do
		o.v = o.v + (k * (o.t - o.x) - 2 * math.sqrt(k) * 0.6 * o.v) * dt
		o.x = o.x + o.v * dt
		if math.abs(o.t - o.x) > 0.2 or math.abs(o.v) > 3 then done = false end
		o, k = self.b, self.kb
	end
	local K = 260
	self.pumpV = self.pumpV + (K * (self.pumpT - self.pump) - 2 * math.sqrt(K) * 0.75 * self.pumpV) * dt
	self.pump = self.pump + self.pumpV * dt
	if math.abs(self.pumpT - self.pump) > 0.003 or math.abs(self.pumpV) > 0.02 then done = false end
	if done then
		self.a.x, self.b.x, self.pump, self.pumpV = self.a.t, self.b.t, self.pumpT, 0
	end
	self:draw()
	return done
end
conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
	dt = math.min(dt, 0.03)
	local i = 1
	while i <= #active do
		local p = active[i]
		if p:step(dt) then p.on = false; table.remove(active, i) else i = i + 1 end
	end
	if winDirty then winDirty = false; applyWin() end
	if rimFrame then rimFrame() end
	if openDD and openDD.update then openDD.update(dt) end
	if tabUpdate then tabUpdate(dt) end
end)

local function darkBox(parent, w, h, r)
	local f = new("Frame", { Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromRGB(16, 18, 24), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, parent)
	corner(f, r)
	stroke(f, 1.5, 0.5)
	return f
end
local toast = darkBox(gui, 10, 36, 18)
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 1, -18)
toast.Visible = false
toast.ZIndex = 50
local toastTxt = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT, TextSize = 15, TextColor3 = TXT, Text = "", ZIndex = 51 }, toast)
local toastId = 0
local function notify(text, dur)
	toastId = toastId + 1
	local id = toastId
	toastTxt.Text = text
	local w = TextService:GetTextSize(text, 15, FONT, Vector2.new(1000, 40)).X + 36
	toast.Size = UDim2.fromOffset(math.min(w, 640), 36)
	toast.Visible = true
	toastTxt.TextTransparency = 0
	task.delay(dur or 1.6, function()
		if id ~= toastId then return end
		tw(toastTxt, 0.4, { TextTransparency = 1 })
		task.delay(0.4, function() if id == toastId then toast.Visible = false end end)
	end)
end

local function destroy()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	if blurFx then pcall(function() blurFx:Destroy() end) end
	if gui then gui:Destroy() end
end
genv.DxZ_UI_Destroy = destroy

local LOGO = 84
local lcx, lcy = LOGO / 2 + 18, vp().Y - LOGO / 2 - 18
local logo = new("Frame", {
	Name = "logo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(lcx, lcy), Size = UDim2.fromOffset(LOGO, LOGO),
	BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Active = true,
}, gui)
local logoScale = new("UIScale", { Scale = 1 }, logo)
local logoImg = new("ImageLabel", {
	BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit,
}, logo)
do
	local FALLBACK = "rbxassetid://131372525588132"
	local DATA = "logo.png"
	local function decode(str)
		do return DxZImg(str) end
		local abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local map = {}
		for i = 1, 64 do map[abc:byte(i)] = i - 1 end
		local out, acc, bits = {}, 0, 0
		for i = 1, #str do
			local v = map[str:byte(i)]
			if v then
				acc, bits = acc * 64 + v, bits + 6
				if bits >= 8 then
					bits = bits - 8
					out[#out + 1] = string.char(math.floor(acc / 2 ^ bits))
					acc = acc % 2 ^ bits
				end
			end
		end
		return table.concat(out)
	end
	local ok, id = pcall(function()
		local asset = getcustomasset or getsynasset
		writefile("DxZ_logo.png", decode(DATA))
		return asset("DxZ_logo.png")
	end)
	logoImg.Image = (ok and id) or FALLBACK
end

local function clampLogo()
	local v = vp()
	lcx = math.clamp(lcx, LOGO / 2, v.X - LOGO / 2)
	lcy = math.clamp(lcy, LOGO / 2, v.Y - LOGO / 2)
end
local function fadeLogo(show, t)
	tw(logoImg, t, { ImageTransparency = show and 0 or 1 })
end

local chrome = new("Frame", { Name = "chrome", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10 }, shell)

local function collapse()
	if minimized or busy then return end
	busy, minimized = true, true
	closeDD()
	chrome.Visible = false
	content.Parent = win
	win.GroupTransparency = 0
	win.Visible = true
	clampLogo()
	tw(shell, 0.45, { Size = UDim2.fromOffset(BW, BW), Position = UDim2.fromOffset(lcx - LOGO / 2, lcy - LOGO / 2) })
	tw(uiScale, 0.45, { Scale = LOGO / BW })
	tw(bgCorner, 0.45, { CornerRadius = UDim.new(0, 200) })
	if uiWind.artCorner then tw(uiWind.artCorner, 0.45, { CornerRadius = UDim.new(0, 200) }) end
	tw(win, 0.18, { GroupTransparency = 1 })
	task.delay(0.22, function()
		logo.Position = UDim2.fromOffset(lcx, lcy)
		logoScale.Scale = 0.85
		logo.Visible = true
		fadeLogo(true, 0.18)
		tw(logoScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	task.delay(0.5, function()
		shell.Visible = false
		busy = false
	end)
end

local function expand()
	if (not minimized) or busy then return end
	busy, expanding = true, true
	closeDD()
	clampPos()
	shell.Size = UDim2.fromOffset(BW, BW)
	uiScale.Scale = LOGO / BW
	shell.Position = UDim2.fromOffset(lcx - LOGO / 2, lcy - LOGO / 2)
	bgCorner.CornerRadius = UDim.new(0, 200)
	if uiWind.artCorner then uiWind.artCorner.CornerRadius = UDim.new(0, 200) end
	win.GroupTransparency = 1
	win.Visible = true
	content.Parent = win
	shell.Visible = true
	fadeLogo(false, 0.12)
	task.delay(0.14, function() logo.Visible = false end)
	tw(shell, 0.5, { Size = UDim2.fromOffset(BW, BH), Position = UDim2.fromOffset(winX, winY) })
	tw(uiScale, 0.5, { Scale = curScale })
	tw(bgCorner, 0.5, { CornerRadius = UDim.new(0, 30) })
	if uiWind.artCorner then tw(uiWind.artCorner, 0.5, { CornerRadius = UDim.new(0, 30) }) end
	task.delay(0.2, function() tw(win, 0.3, { GroupTransparency = 0 }) end)
	task.delay(0.53, function()
		content.Parent = flat
		win.Visible = false
		win.GroupTransparency = 0
		chrome.Visible = true
		minimized, busy, expanding = false, false, false
		applyWin()
	end)
end

logo.InputBegan:Connect(function(input)
	if not isPress(input) then return end
	if not claim(input) then return end
	local p0 = v2(input.Position)
	local x0, y0 = lcx, lcy
	local moved = false
	tw(logoScale, 0.12, { Scale = 0.92 })
	track(input, function(pos)
		local d = v2(pos) - p0
		if (not moved) and d.Magnitude > 6 then moved = true end
		if moved then
			lcx, lcy = x0 + d.X, y0 + d.Y
			clampLogo()
			logo.Position = UDim2.fromOffset(lcx, lcy)
		end
	end, function()
		tw(logoScale, 0.25, { Scale = 1 })
		if not moved then expand() end
	end)
end)

do
	local shellOn, logoOn = false, false
	local function nz() return (math.random() - 0.5) * 1.3 + math.sin(os.clock() * 53) * 0.35 end
	uiWind.onRoar = function()
		if not (minimized and not busy and logo.Visible) then return end
		for i = 0, 2 do
			task.delay(i * 0.22, function()
				if minimized and (not busy) and logo.Visible then
					pcall(uiWind.ring, gui, UDim2.fromOffset(lcx, lcy), LOGO * 0.25, LOGO * 3.6, 0)
				end
			end)
		end
	end
	conns[#conns + 1] = RunService.RenderStepped:Connect(function()
		local I = uiWind.I or 0
		if I > 0.002 and gui.Enabled and (not minimized) and not busy then
			shellOn = true
			shell.Position = UDim2.fromOffset(winX + nz() * I * 3, winY + nz() * I * 2.2)
		elseif shellOn then
			shellOn = false
			if (not minimized) and not busy then shell.Position = UDim2.fromOffset(winX, winY) end
		end
		if I > 0.002 and gui.Enabled and minimized and (not busy) and logo.Visible then
			logoOn = true
			logo.Position = UDim2.fromOffset(lcx + nz() * I * 2.5, lcy + nz() * I * 2.5)
			logo.Rotation = nz() * I * 2.2
		elseif logoOn then
			logoOn = false
			logo.Rotation = 0
			if minimized and not busy then logo.Position = UDim2.fromOffset(lcx, lcy) end
		end
	end)
end

do
	local x = darkBox(chrome, 40, 40, 20)
	x.AnchorPoint = Vector2.new(0.5, 0.5)
	x.Position = UDim2.fromOffset(BW - 2, 2)
	x.ZIndex = 6
	local b = new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "X", TextSize = 20, Font = FONTB, TextColor3 = TXT, AutoButtonColor = false, ZIndex = 7 }, x)
	b.Activated:Connect(collapse)
end

do
local dimmer = new("Frame", {
	Name = "dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
	BorderSizePixel = 0, ZIndex = 0, Active = false,
}, gui)
pcall(function()
	blurFx = Instance.new("BlurEffect")
	blurFx.Name = "DxZ_Blur"
	blurFx.Size = 0
	blurFx.Parent = game:GetService("Lighting")
end)
local DIM_MAX, BLUR_MAX = 0.52, 14
local dimK, introDim = 0, nil
conns[#conns + 1] = RunService.RenderStepped:Connect(function(dt)
	local want = introDim
	if want == nil then want = (gui.Enabled and (expanding or not minimized)) and 1 or 0 end
	dimK = dimK + (want - dimK) * math.min(1, dt * 7)
	dimmer.BackgroundTransparency = 1 - (uiWind.black or (DIM_MAX * dimK))
	if blurFx then blurFx.Size = BLUR_MAX * dimK end
end)

local LD = {
	body = "ld_body.png",
	head = "ld_head.png",
	eBase = "intro_eBase.png",
	eHand = "intro_eHand.png",
	eHead = "intro_eHead.png",
}
local preloaded = false
task.spawn(function()
	pcall(function() game:GetService("ContentProvider"):PreloadAsync({ shell, logo }) end)
	preloaded = true
end)
local function runIntro()
	local LOADING = true
	local V = vp()
	local u = math.clamp(V.Y / 720, 0.6, 1.4)
	local k = math.min(V.X / 960, V.Y / 540)
	local ctr = Vector2.new(V.X / 2, V.Y / 2)
	local C = Vector2.new(LOGO / 2 + 18, V.Y - LOGO / 2 - 18)
	local CP = Vector2.new(V.X * 0.24, V.Y * 0.26)
	local function sm(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
	local function eo(x) x = math.clamp(x, 0, 1) return 1 - (1 - x) ^ 3 end
	local function backOut(x) x = math.clamp(x, 0, 1) - 1 return 1 + 2.70158 * x ^ 3 + 1.70158 * x ^ 2 end
	local function bez(p)
		local a, b, c = (1 - p) ^ 2, 2 * (1 - p) * p, p * p
		return ctr * a + CP * b + C * c
	end
	local function S2(x, y) return Vector2.new(ctr.X + (x - 480) * k, ctr.Y + (y - 270) * k) end

	local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local map = {}
	for i = 1, 64 do map[B64:byte(i)] = i - 1 end
	local function decode(str)
		do return DxZImg(str) end
		local out, buf, bits = {}, 0, 0
		for i = 1, #str do
			local v = map[str:byte(i)]
			if v then
				buf, bits = buf * 64 + v, bits + 6
				if bits >= 8 then
					bits = bits - 8
					local d = 2 ^ bits
					out[#out + 1] = string.char(math.floor(buf / d))
					buf = buf % d
				end
			end
		end
		return table.concat(out)
	end
	local function loadAsset(name)
		local ok, id = pcall(function()
			local get = getcustomasset or getsynasset
			local f = "DxZ_ld_" .. name .. ".png"
			local src = LD[name] or (name .. ".png")
			writefile(f, decode(src))
			return get(f)
		end)
		if not ok then warn("[DxZ] intro: không nạp được ảnh '" .. tostring(name) .. "' (" .. tostring(id) .. ")") end
		return ok and id or nil
	end

	local L = new("Frame", { Name = "intro", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 30, Active = false }, gui)
	local stage = new("Frame", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(ctr.X, ctr.Y),
		Size = UDim2.fromOffset(960, 540), ZIndex = 3,
	}, L)
	new("UIScale", { Scale = k }, stage)

	local function circle(z, parent)
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z, Active = false, BackgroundTransparency = 1 }, parent or L)
		corner(f, 99)
		return f
	end
	local glows = {}
	for i, s in ipairs({ 470, 360, 250 }) do
		local g = circle(1, stage)
		g.Position = UDim2.fromOffset(320, 300)
		g.Size = UDim2.fromOffset(s, s)
		glows[i] = g
	end

	local ch
	local parts = {}
	local bodyA = LOADING and loadAsset("eren_body") or nil
	if bodyA then
		ch = new("ImageLabel", {
			BackgroundTransparency = 1, Image = bodyA, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(281, 427),
			Size = UDim2.fromOffset(341, 352), ImageTransparency = 1, ZIndex = 2,
		}, stage)
		new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.78, 0), NumberSequenceKeypoint.new(1, 1),
		}) }, ch)
		for i, d in ipairs({
			{ "eren_head", 658.5, 163.5, 209, 271 },
			{ "eren_head_blink", 658.5, 163.5, 209, 271 },
			{ "eren_hair", 661.5, 125.0, 235, 202 },
			{ "eren_hair_tail", 811.5, 139.5, 83, 183 },
		}) do
			local f = new("ImageLabel", {
				BackgroundTransparency = 1, Image = loadAsset(d[1]) or "", AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(d[2] / 1235, d[3] / 1274), Size = UDim2.fromScale(d[4] / 1235, d[5] / 1274),
				ImageTransparency = 1, ZIndex = 2 + i,
			}, ch)
			parts[d[1]] = { f = f, x = d[2], y = d[3] }
		end
	end
	local IN = { { 0, -0.17 }, { 0.6, -0.17 }, { 1.45, 0.08 }, { 1.8, 0.08 }, { 2.4, -0.01 } }
	local LOOP = { { 0, -0.01 }, { 1.16, -0.01 }, { 1.95, -0.17 }, { 2.35, -0.17 }, { 3.15, 0.08 }, { 3.55, 0.08 }, { 4.2, -0.01 }, { 5, -0.01 } }
	local function erenPose(t, a)
		local k, u = IN, t
		if t >= 2.4 then k, u = LOOP, (t - 2.4) % 5 end
		local ang = k[#k][2]
		for i = 2, #k do
			if u <= k[i][1] then
				local p = (u - k[i - 1][1]) / (k[i][1] - k[i - 1][1])
				ang = k[i - 1][2] + (k[i][2] - k[i - 1][2]) * p * p * (3 - 2 * p)
				break
			end
		end
		local blink = t > 2.4 and (t - 2.4) % 5 < 0.22
		local dy = math.max(0, -ang) * 45
		local function rot(x, y, px, py, r)
			local dx, ey, c, s = x - px, y - py, math.cos(r), math.sin(r)
			return px + dx * c - ey * s, py + dx * s + ey * c
		end
		for name, q in pairs(parts) do
			local x, y, extra = q.x, q.y, 0
			if name == "eren_hair" then x = x + 2 + math.sin(t * 2.5) * 5 end
			if name == "eren_hair_tail" then
				extra = math.sin(t * 5) * 0.14 - 0.05
				x, y = rot(x, y, 775, 150, extra)
			end
			x, y = rot(x, y, 715, 235, ang)
			q.f.Position = UDim2.fromScale(x / 1235, (y + dy) / 1274)
			q.f.Rotation = math.deg(ang + extra)
			local shown = true
			if name == "eren_head_blink" then shown = blink end
			q.f.ImageTransparency = shown and 1 - a or 1
		end
	end

	local function T(text, size, font, x, y, w, h, col)
		return new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Text = text, TextSize = size,
			Font = font, TextColor3 = col or WHITE, TextTransparency = 1, RichText = true, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
		}, stage)
	end
	local title = T('DxZ <font color="rgb(160,163,172)">Hub</font>', 62, FONTB, 452, 172, 420, 74)
	local sub = T("L O A D I N G", 14, FONT, 452, 250, 420, 22, Color3.fromRGB(170, 173, 182))
	local track = new("Frame", { Position = UDim2.fromOffset(452, 298), Size = UDim2.fromOffset(360, 6), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3 }, stage)
	corner(track, 99)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4 }, track)
	corner(fill, 99)
	local msg = T("Khởi tạo", 13, FONT, 452, 312, 220, 20, Color3.fromRGB(150, 153, 162))
	local pct = T("0%", 15, FONTB, 712, 311, 100, 20)
	pct.TextXAlignment = Enum.TextXAlignment.Right

	local shards = {}
	local sbase = { { 150, 430, 26 }, { 120, 120, 24 }, { 430, 300, 28 }, { 560, 470, 24 }, { 820, 250, 30 } }
	for i = 1, 16 do
		local b = sbase[i] or { math.random(60, 900), math.random(50, 490), math.random(5, 11) }
		local a = math.atan2(b[2] - 270, b[1] - 480)
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Active = false }, L)
		local st = new("UIStroke", { Thickness = 1, Color = WHITE, Transparency = 1 }, f)
		shards[i] = {
			f = f, st = st, x = b[1], y = b[2], s = b[3], p = math.random() * 6.3, r = math.random(0, 359), vr = math.random(-20, 20),
			bx = math.cos(a) * (250 + math.random() * 270), by = math.sin(a) * (180 + math.random() * 200), wr = 0.6 + math.random() * 0.5,
		}
	end

	local BLACK = Color3.new(0, 0, 0)
	local BOLTC = Color3.fromRGB(150, 200, 255)
	local rnd = function(a, b) return a + math.random() * (b - a) end
	local M = math.max(V.X, V.Y)
	local EUP = 0
	local X0, Y0 = V.X / 2, V.Y * 0.52 - EUP
	local eBaseA, eHandA, eHeadA = loadAsset("eBase"), loadAsset("eHand"), loadAsset("eHead")
	local function loadFx(name)
		local ok, res = pcall(function()
			local body = DxZImg(name)
			if type(body) ~= "string" or #body < 64 or body:sub(1, 4) ~= "\137PNG" then return nil end
			writefile("DxZ_ld_" .. name, body)
			return (getcustomasset or getsynasset)("DxZ_ld_" .. name)
		end)
		if not (ok and res) then warn("[DxZ] không nạp được ảnh nổ " .. name .. " (dùng hiệu ứng code)") end
		return ok and res or nil
	end
	local fxA = loadFx("fx_explosion.png")
	local fxE = nil

	local skipped = false
	local skipBtn = new("TextButton", {
		Name = "DxZSkip", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(124, 40),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.3, BorderSizePixel = 0, AutoButtonColor = false, Text = "Bỏ qua  »",
		Font = FONTB, TextSize = 15, TextColor3 = WHITE, ZIndex = 70,
	}, gui)
	corner(skipBtn, 12)
	stroke(skipBtn, 1.5, 0.35)
	skipBtn.Activated:Connect(function() skipped = true end)

	local function setSeg(f, a, b, w)
		local d = b - a
		f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
		f.Size = UDim2.fromOffset(d.Magnitude + 1, w)
		f.Rotation = math.deg(math.atan2(d.Y, d.X))
	end
	local function seg(parent, a, b, w, col, tr, z)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = col, BackgroundTransparency = tr, BorderSizePixel = 0, Active = false, ZIndex = z or 1,
		}, parent)
		setSeg(f, a, b, w)
		return f
	end
	local function jag(a, b, r, n)
		local p = { a, b }
		for _ = 1, n do
			local m = { p[1] }
			for i = 2, #p do
				local u1, v1 = p[i - 1], p[i]
				local d = v1 - u1
				if d.Magnitude > 22 then
					local kk, f = (math.random() * 2 - 1) * r, 0.3 + 0.4 * math.random()
					m[#m + 1] = Vector2.new(u1.X + d.X * f - d.Y * kk, u1.Y + d.Y * f + d.X * kk)
				end
				m[#m + 1] = v1
			end
			p = m
		end
		return p
	end
	local function drawBolt(parent, p, w, d, tgt, glow)
		for i = 1, #p - 1 do
			if glow then seg(parent, p[i], p[i + 1], w * 3, BOLTC, 0.84) end
			seg(parent, p[i], p[i + 1], w, WHITE, 0)
		end
		if d > 0 then
			for _ = 1, d * 2 do
				local from = p[math.random(math.max(1, math.floor(#p * 0.1)), math.max(2, math.floor(#p * 0.85)))]
				local ang = math.atan2(tgt.Y - from.Y, tgt.X - from.X) + (math.random() < 0.5 and -1 or 1) * (0.5 + math.random() * 0.8)
				local len = 60 + math.random() * (90 * d + 20)
				drawBolt(parent, jag(from, from + Vector2.new(math.cos(ang), math.sin(ang)) * len, 0.32, 4), math.max(1.4, w * 0.4), d - 1, tgt, false)
			end
		end
	end
	local function boltSet(parent, W, H, X, Y, ring, z)
		local f = new("Frame", { Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Visible = false, ZIndex = z or 7, Active = false }, parent)
		if ring then
			for _ = 1, ring[1] do
				local a = math.random() * 6.283
				local b = a + (math.random() * 1.4 - 0.7)
				local r0, r1 = ring[2] * (1.05 + math.random() * 0.6), ring[2] * (0.5 + math.random() * 0.45)
				local p = jag(Vector2.new(X + math.cos(a) * r0, Y + math.sin(a) * r0 * 0.9), Vector2.new(X + math.cos(b) * r1, Y + math.sin(b) * r1 * 0.9), 0.3, 4)
				drawBolt(f, p, 2.5 + math.random() * 2.5, 1, Vector2.new(X, Y), true)
			end
		else
			drawBolt(f, jag(Vector2.new(X + (math.random() * 320 - 160), -30), Vector2.new(X, Y), 0.28, 5), 9, 2, Vector2.new(X, Y), true)
			drawBolt(f, jag(Vector2.new(X + (math.random() < 0.5 and -1 or 1) * (220 + math.random() * 180), -30), Vector2.new(X, Y), 0.3, 5), 4, 1, Vector2.new(X, Y), true)
		end
		return f
	end

	local ER = {}
	do
		local fw = math.floor(math.min(V.X * 0.92, V.Y * 0.84 * 1376 / 768))
		local fh = math.floor(fw * 768 / 1376)
		local fx, fy = math.floor((V.X - fw) / 2), math.floor((V.Y - fh) / 2 - EUP)
		local sc = fw / 1376
		local ef = new("CanvasGroup", {
			Name = "eren", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fx + fw / 2, fy + fh / 2), Size = UDim2.fromOffset(fw, fh),
			BackgroundTransparency = 1, GroupTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Visible = false,
		}, L)
		local popScale = new("UIScale", { Scale = 0.94 }, ef)
		corner(ef, math.max(8, math.floor(30 * fw / 846)))
		local edge = new("UIStroke", { Thickness = math.max(1.5, 1.5 * fw / 846), Color = WHITE, Transparency = 0.56, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ef)
		local art = new("Frame", { Name = "art", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, ef)
		new("UIGradient", {
			Rotation = 55,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 37, 46)),
				ColorSequenceKeypoint.new(0.62, Color3.fromRGB(10, 11, 14)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 9, 12)),
			}),
		}, art)
		local stage = new("Frame", { Name = "stage", Size = UDim2.fromOffset(1376, 768), BackgroundTransparency = 1, BorderSizePixel = 0 }, art)
		new("UIScale", { Scale = sc }, stage)
		local function im(id, props, parent)
			props.BackgroundTransparency, props.BorderSizePixel, props.Image = 1, 0, id or ""
			return new("ImageLabel", props, parent)
		end
		local half = Vector2.new(0.5, 0.5)
		if eBaseA then im(eBaseA, { Position = UDim2.fromOffset(504, 376), Size = UDim2.fromOffset(506, 392), ZIndex = 1 }, stage) end
		local headP = new("Frame", { AnchorPoint = half, Position = UDim2.fromOffset(730, 620), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 2 }, stage)
		if eHeadA then
			im(eHeadA, { AnchorPoint = half, Position = UDim2.fromOffset(1 + (506 + 270.5 - 730), 1 + (346 - 620)), Size = UDim2.fromOffset(541, 692), ZIndex = 2 }, headP)
		end
		local lids = {}
		for i, e in ipairs({ { 580, 346, 112, 46 }, { 780, 382, 116, 46 } }) do
			local w = new("Frame", {
				AnchorPoint = half, Position = UDim2.fromOffset(1 + (e[1] + e[3] / 2 - 730), 1 + (e[2] - 620)), Size = UDim2.fromOffset(2, 2),
				Rotation = 8, BackgroundTransparency = 1, ZIndex = 3,
			}, headP)
			local lid = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(1, 1), Size = UDim2.fromOffset(e[3], 1),
				BackgroundColor3 = Color3.fromRGB(150, 150, 150), BorderSizePixel = 0, Visible = false, ZIndex = 3,
			}, w)
			corner(lid, 22)
			new("UIStroke", { Color = Color3.fromRGB(10, 10, 10), Thickness = 3 }, lid)
			lids[i] = { f = lid, w = e[3], h = e[4] }
		end
		local handP = new("Frame", { AnchorPoint = half, Position = UDim2.fromOffset(300, 600), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, ZIndex = 4 }, stage)
		local handImg
		do
			local hs, ca, sa = 0.7872, math.cos(math.rad(5.1)), math.sin(math.rad(5.1))
			local hx, hy = hs * (406 + 302), hs * (109 + 329.5)
			local hcx, hcy = hx * ca - hy * sa - 228.6, hx * sa + hy * ca + 165.6
			if eHandA then
				handImg = im(eHandA, {
					AnchorPoint = half, Position = UDim2.fromOffset(1 + hcx - 300, 1 + hcy - 600), Size = UDim2.fromOffset(604 * hs, 659 * hs),
					Rotation = 5.1, ImageTransparency = 1, ZIndex = 4,
				}, handP)
			end
		end
		local blue = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(140, 195, 255), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 6, Active = false }, ef)

		local function bz(x1, y1, x2, y2)
			return function(p)
				if p <= 0 then return 0 end
				if p >= 1 then return 1 end
				local lo, hi, uu = 0, 1, p
				for _ = 1, 24 do
					uu = (lo + hi) / 2
					local xx = 3 * (1 - uu) * (1 - uu) * uu * x1 + 3 * (1 - uu) * uu * uu * x2 + uu * uu * uu
					if xx < p then lo = uu else hi = uu end
				end
				return 3 * (1 - uu) * (1 - uu) * uu * y1 + 3 * (1 - uu) * uu * uu * y2 + uu * uu * uu
			end
		end
		local erOut, erIo = bz(0.16, 1, 0.3, 1), bz(0.65, 0, 0.35, 1)
		local function erE(p) if p < 0.5 then return 4 * p * p * p end return 1 - (-2 * p + 2) ^ 3 / 2 end
		local function tilt(t)
			if t <= 0 then return 0 end
			if t < 900 then return -8 * erE(t / 900) end
			if t < 1900 then return -8 end
			if t >= 3000 then return 9 end
			return -8 + 17 * erE((t - 1900) / 1100)
		end
		local function handAt(t)
			if t < 850 then return -50, 110, -6, 0 end
			if t < 1700 then
				local p = erOut((t - 850) / 850)
				return -50 + 50 * p, 110 - 110 * p, -6 + 6 * p, p
			end
			if t < 1900 then return 0, 0, 0, 1 end
			local p = erIo(math.min(1, (t - 1900) / 1100))
			return -24 * p, 6 * p, -12 * p, 1
		end
		local function lidAt(t)
			local v = 0
			for _, b in ipairs({ 100, 1250, 2350 }) do
				local d = t - b
				if d >= 0 and d < 190 then
					if d < 70 then v = (d / 70) ^ 2 elseif d < 95 then v = 1 else v = (1 - (d - 95) / 95) ^ 2 end
				end
			end
			return v
		end
		local function glAt(ms)
		if ms < 850 then return 0 end
		local p = math.min(1, (ms - 850) / 2150)
		return 0.1 + 0.9 * p ^ 1.6
	end
	ER.fw, ER.fh, ER.fx, ER.fy, ER.ef, ER.art = fw, fh, fx, fy, ef, art
		ER.glAt = glAt
		ER.bolts = {}
		local lastSig = 0
		ER.update = function(ms, a, I)
			ef.Visible = a > 0.002
			ef.GroupTransparency = 1 - a
			popScale.Scale = 0.94 + 0.06 * math.min(1, a)
			headP.Rotation = tilt(ms)
			local hdx, hdy, hdr, hda = handAt(ms)
			handP.Position = UDim2.fromOffset(300 + hdx, 600 + hdy)
			handP.Rotation = hdr
			if handImg then handImg.ImageTransparency = 1 - hda end
			local lv = lidAt(ms)
			for _, l in ipairs(lids) do
				if lv > 0.01 then
					l.f.Visible = true
					l.f.Size = UDim2.fromOffset(l.w, math.max(1, l.h * lv))
				else
					l.f.Visible = false
				end
			end
			edge.Transparency = 1 - (0.44 + 0.45 * I)
			local nb = #ER.bolts
			if I > 0.01 and nb > 0 then
				local n = math.floor(ms / 85)
				local fl = 0.55 + 0.45 * math.abs(math.sin(ms * 0.037) * math.sin(ms * 0.011 + 1))
				local cnt = math.clamp(1 + math.floor(I * 4.4), 1, nb)
				local sig = n * 16 + cnt
				if sig ~= lastSig then
					lastSig = sig
					for i, f in ipairs(ER.bolts) do f.Visible = ((i - 1 + n * 2) % nb) < cnt end
				end
				blue.BackgroundTransparency = 1 - 0.36 * I * fl
			else
				blue.BackgroundTransparency = 1
				if lastSig ~= 0 then
					lastSig = 0
					for _, f in ipairs(ER.bolts) do f.Visible = false end
				end
			end
		end
		ER.tiles = nil
		ER.soft = nil
		ER.crack = function(b)
			if not ER.soft then
				ER.soft = {}
				local cols, rows = 8, 5
				local P = Vector2.new(X0 - fx, Y0 - fy)
				for i = 2, 5 do
					local x1, y1 = math.floor(i * fw / cols), 0
					local x2, y2 = math.floor((i + 1) * fw / cols), math.floor(fh / rows)
					local tw_, th_ = x2 - x1, y2 - y1
					local cx, cy = x1 + tw_ / 2, y1 + th_ / 2
					local dx, dy = cx - P.X, -math.abs(cy - P.Y)
					local d = math.max(1, math.sqrt(dx * dx + dy * dy))
					local tg = new("CanvasGroup", {
						AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fx + cx, fy + cy), Size = UDim2.fromOffset(tw_ + 1, th_ + 1),
						BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8,
					}, L)
					local cl_ = art:Clone()
					cl_.Position = UDim2.fromOffset(-x1, -y1)
					cl_.Size = UDim2.fromOffset(fw, fh)
					cl_.Parent = tg
					new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.4 }, tg)
					ER.soft[#ER.soft + 1] = { g = tg, cx = cx, cy = cy, ux = dx / d, uy = dy / d, rot = rnd(-1, 1), t0 = rnd(0, 0.45) }
				end
			end
			for _, o in ipairs(ER.soft) do
				local kk = sm((b - o.t0) / 0.5)
				local jx, jy = rnd(-1.5, 1.5) * kk, rnd(-1.5, 1.5) * kk
				o.g.Position = UDim2.fromOffset(fx + o.cx + o.ux * 16 * u * kk + jx, fy + o.cy + o.uy * 16 * u * kk + 22 * u * kk * kk + jy)
				o.g.Rotation = o.rot * 9 * kk
			end
		end
		ER.shatter = function(s)
			if ER.soft then
				for _, o in ipairs(ER.soft) do o.g:Destroy() end
				ER.soft = nil
			end
			if not ER.tiles then
				ER.tiles = {}
				ef.Visible = false
				local cols, rows = 8, 5
				local P = Vector2.new(X0 - fx, Y0 - fy)
				local D = math.sqrt(fw * fw + fh * fh)
				for i = 0, cols - 1 do
					for j = 0, rows - 1 do
						local x1, y1 = math.floor(i * fw / cols), math.floor(j * fh / rows)
						local x2, y2 = math.floor((i + 1) * fw / cols), math.floor((j + 1) * fh / rows)
						local tw_, th_ = x2 - x1, y2 - y1
						local cx, cy = x1 + tw_ / 2, y1 + th_ / 2
						local dx, dy = cx - P.X, cy - P.Y
						local d = math.sqrt(dx * dx + dy * dy)
						if d < 1 then d = 1 end
						local sp = (420 + 1300 * (1 - math.min(1, d / D))) * rnd(0.7, 1.3)
						local tg = new("CanvasGroup", {
							AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(fx + cx, fy + cy), Size = UDim2.fromOffset(tw_ + 1, th_ + 1),
							BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 8,
						}, L)
						local ts = new("UIScale", { Scale = 1 }, tg)
						local cl_ = art:Clone()
						cl_.Position = UDim2.fromOffset(-x1, -y1)
						cl_.Size = UDim2.fromOffset(fw, fh)
						cl_.Parent = tg
						new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.4 }, tg)
						ER.tiles[#ER.tiles + 1] = { g = tg, sc = ts, cx = cx, cy = cy, vx = dx / d * sp, vy = dy / d * sp - 90, rot = rnd(-5.5, 5.5) * (1.3 - math.min(1, d / D)) }
					end
				end
			end
			local al = 1 - sm((s - 0.4) / 1.3)
			for _, o in ipairs(ER.tiles) do
				if al <= 0 then
					o.g.Visible = false
				else
					o.g.Position = UDim2.fromOffset(fx + o.cx + o.vx * s, fy + o.cy + o.vy * s + 420 * s * s)
					o.g.Rotation = math.deg(o.rot * s)
					o.sc.Scale = 1 + 0.2 * s
					o.g.GroupTransparency = 1 - al
				end
			end
		end
		task.spawn(function()
			local specs = {
				{ fw * 0.53, fh * 0.4, { 5, fw * 0.2 } }, { fw * 0.27, fh * 0.7, { 4, fw * 0.16 } },
				{ fw * 0.72, fh * 0.4, { 4, fw * 0.16 } }, { fw * 0.53, fh * 0.42, nil },
					{ fw * 0.6, fh * 0.36, { 4, fw * 0.14 } }, { fw * 0.4, fh * 0.46, nil },
			}
			for _, sp in ipairs(specs) do
				if not ef.Parent then return end
				ER.bolts[#ER.bolts + 1] = boltSet(ef, fw, fh, sp[1], sp[2], sp[3], 7)
				task.wait()
			end
		end)
	end

	local flash = new("Frame", { Name = "flash", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 3, Active = false }, L)
	local blk = new("Frame", { Name = "blk", Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, Visible = false, ZIndex = 2, Active = false }, L)
	local bar = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 9, Active = false }, L)
	local BS, BR, ARC = {}, {}, {}
	for i = 1, 24 do BS[i] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 9, Active = false }, L) end
	for i = 1, 18 do
		BR[i] = {}
		for n = 1, 4 do BR[i][n] = seg(L, Vector2.new(0, 0), Vector2.new(10, 0), 3, WHITE, 0, 9); BR[i][n].Visible = false end
	end
	for i = 1, 9 do
		ARC[i] = {}
		for n = 1, 8 do ARC[i][n] = seg(L, Vector2.new(0, 0), Vector2.new(10, 0), 4, (n % 2 == 0) and WHITE or Color3.fromRGB(255, 236, 150), 0, 12); ARC[i][n].Visible = false end
	end
	local lastBr, lastArc, lastEdge = -1, -1, -1
	local bsN, bsW = {}, {}
	local bar2 = new("Frame", { AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = BOLTC, BackgroundTransparency = 0.65, BorderSizePixel = 0, Visible = false, ZIndex = 8, Active = false }, L)
	local starDisc = circle(4)
	starDisc.Visible = false
	starDisc.BackgroundTransparency = 0
	local spikes = {}
	for i = 1, 44 do spikes[i] = seg(L, Vector2.new(0, 0), Vector2.new(10, 0), 6, WHITE, 0, 4); spikes[i].Visible = false end
	local ink = {}
	for i = 1, 20 do
		local f = circle(5)
		f.BackgroundColor3 = BLACK
		f.BackgroundTransparency = 0
		f.Visible = false
		ink[i] = { f = f, a = rnd(0, 6.283), r = rnd(0.28, 0.75), s = rnd(0.03, 0.13), v = rnd(0.05, 0.3), asp = rnd(0.6, 1.6) }
	end
	local gold = new("CanvasGroup", { Name = "gold", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 6, Active = false }, L)
	local gc = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(X0, Y0), Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1, Active = false }, gold)
	local gcS = new("UIScale", { Scale = 1 }, gc)
	local discs = {}
	for i, d in ipairs({ { 0.78, Color3.fromRGB(122, 76, 0), 0.4 }, { 0.53, Color3.fromRGB(242, 194, 48), 0.05 }, { 0.36, Color3.fromRGB(255, 246, 184), 0 }, { 0.2, Color3.fromRGB(255, 254, 242), 0 } }) do
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(1, 1), Size = UDim2.fromOffset(d[1] * 2 * M, d[1] * 2 * M), BackgroundColor3 = d[2], BackgroundTransparency = d[3], BorderSizePixel = 0, ZIndex = i }, gc)
		corner(f, 99)
		discs[i] = f
	end
	local beam = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(1, 1), Size = UDim2.fromOffset(2, M * 4), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5 }, gc)
	new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.28, 0.6), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.72, 0.6), NumberSequenceKeypoint.new(1, 1) }) }, beam)
	local rays = {}
	for i = 1, 44 do
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 248, 208) or Color3.fromRGB(255, 210, 63), BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 6 }, gc)
		new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, f)
		rays[i] = { f = f, a = i / 44 * 6.283 + rnd(-0.03, 0.03), ph = rnd(0, 6), wd = 0.009 + 0.02 * math.abs(math.sin(i * 3)), L = M * (0.5 + 0.55 * math.abs(math.sin(i * 5))) }
	end
	local embers = {}
	for i = 1, 50 do
		embers[i] = { f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 243, 168), BorderSizePixel = 0, ZIndex = 7 }, gc), a = rnd(0, 6.283), v = rnd(0.2, 1), d = rnd(0, 1), s = rnd(2, 5) }
	end
	local inkG = {}
	for i = 1, 20 do
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(7, 4, 0), BorderSizePixel = 0, ZIndex = 4 }, gc)
		corner(f, 99)
		inkG[i] = { f = f, a = rnd(0, 6.283), r = rnd(0.28, 0.75), s = rnd(0.03, 0.13), v = rnd(0.05, 0.3), asp = rnd(0.6, 1.6) }
	end
	local core = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 8 }, gc)
	corner(core, 99)
	local fsets = {}
	for i = 1, 2 do
		local g = new("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 9, Active = false, GroupTransparency = 1 }, L)
		fsets[i] = g
	end
	task.spawn(function()
		for i = 1, 2 do
			if not L.Parent then return end
			local f = boltSet(fsets[i], V.X, V.Y, V.X / 2, V.Y * (i == 1 and 0.8 or 0.66), nil, 3)
			f.Visible = true
			task.wait()
		end
	end)
	local lines = {}
	for i = 1, 56 do lines[i] = seg(L, Vector2.new(0, 0), Vector2.new(10, 0), 3, WHITE, 1, 12); lines[i].Visible = false end
	local pts = {}
	for i = 1, 64 do
		local smoke = i % 3 == 0
		local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 14, Active = false }, L)
		if smoke then corner(f, 99) else new("UIStroke", { Color = WHITE, Thickness = 1, Transparency = 0.1 }, f) end
		pts[i] = { f = f, smoke = smoke }
	end

	local bare = false
	local function enterBare()
		bare = true
		local F = math.min(V.X / 540, V.Y / 476)
		pcall(function() uiWind.veilSet(0.95, 1) end)
		uiWind.shut = true
		uiWind.force = { name = "idle", t0 = os.clock(), dur = 999 }
		flat.Visible, chrome.Visible, win.Visible = false, false, false
		shell.Size = UDim2.fromOffset(BW, BH)
		uiScale.Scale = F
		shell.Position = UDim2.fromOffset(V.X / 2 - BW * F * 0.54, (V.Y - BH * F) / 2)
		bgStroke.Transparency = 1
		shell.Visible = true
		return F
	end
	local function settle()
		flat.Visible = true
		content.Parent = flat
		chrome.Parent = shell
		chrome.Visible = true
		win.Visible = false
		win.GroupTransparency = 0
		shell.Visible = true
		shell.Size = UDim2.fromOffset(BW, BH)
		uiScale.Scale = curScale
		shell.Position = UDim2.fromOffset(winX, winY)
		bgStroke.Transparency = 0.3
		bgCorner.CornerRadius = UDim.new(0, 30)
		if uiWind.artCorner then uiWind.artCorner.CornerRadius = UDim.new(0, 30) end
		pcall(function() uiWind.veilSet(0, 0) end)
		uiWind.force, uiWind.shut = nil, false
		minimized, busy, expanding = false, false, false
		applyWin()
	end

	local TL = LOADING and (5 + math.random() * 0.5) or 0
	local BOLT = 1.5
	local STRIKE = 0.8
	local TH = TL + 3 + BOLT - 0.35
	local msgs = { { 0, "Khởi tạo" }, { 25, "Nạp module" }, { 60, "Kết nối remote" }, { 85, "Gần xong" } }
	lcx, lcy = C.X, C.Y
	logo.Position = UDim2.fromOffset(C.X, C.Y)
	logo.Visible = false
	logoScale.Scale = 1
	logoImg.ImageTransparency = 1

	local T_EYES, T_LIT, T_ROAR, ROAR_GAP = 5.2, 5.8, 6.35, 1.15
	local PULL_T = T_ROAR + ROAR_GAP + 2.6
	local roar2At, waveDone = nil, {}
	local assembling, ASM0 = false, PULL_T + 0.62
	local ASM_LEN = 2.6
	local step, loadHidden = 0, false
	local roarAt = nil
	local F0 = 1
	local ptsInit = false
	do
		local list, done = { ER.ef }, false
		if ch then list[#list + 1] = ch end
		task.spawn(function()
			pcall(function() game:GetService("ContentProvider"):PreloadAsync(list) end)
			done = true
		end)
		local w0 = os.clock()
		while not done and os.clock() - w0 < 2.5 do task.wait() end
	end
	pcall(function() if genv.DxZBootKill then genv.DxZBootKill() end end)
	local t0 = os.clock()
	local lastStar, lastLines = -1, -1
	local glassShards, glassT0 = nil, 0
	while true do
		if not gui.Parent then return end
		if skipped then L.Position = UDim2.new(); break end
		local t = os.clock() - t0

		local pu = math.clamp((t - 0.3) / (TL - 0.3), 0, 1)
		local pg = 100 * (0.88 * pu + 0.12 * sm(pu))
		local al = sm(t / 0.5) * (1 - sm((t - TL) / 0.4))
		if LOADING and t < TL + 0.5 then
			title.TextTransparency = 1 - al
			sub.TextTransparency = 1 - 0.8 * al
			sub.Text = "L O A D I N G " .. string.rep(".", math.floor(t * 3) % 4)
			track.BackgroundTransparency = 1 - 0.18 * al
			fill.BackgroundTransparency = 1 - al
			fill.Size = UDim2.fromScale(pg / 100, 1)
			msg.TextTransparency = 1 - 0.8 * al
			pct.TextTransparency = 1 - al
			pct.Text = math.floor(pg) .. "%"
			for _, m in ipairs(msgs) do if pg >= m[1] then msg.Text = m[2] end end
			if pg >= 100 then msg.Text = "Hoàn tất" end
			for i, g in ipairs(glows) do g.BackgroundTransparency = 1 - (0.025 + 0.012 * i) * al end
			if ch then
				local a = eo(t) * (1 - sm((t - TL) / 0.4))
				local br = (1 - math.cos(t * 2.3)) / 2
				ch.Size = UDim2.fromOffset(341 * (1 + 0.016 * br), 352 * (1 + 0.038 * br))
				ch.Position = UDim2.fromOffset(281 - 40 * (1 - eo(t)), 427)
				ch.ImageTransparency = 1 - a
				erenPose(t, a)
			end
			for _, o in ipairs(shards) do
				local X, Y = o.x + math.sin(t * 0.7 + o.p) * 10, o.y + math.cos(t * 0.9 + o.p) * 8
				local d = math.sqrt(((X - 480) / 480) ^ 2 + ((Y - 270) / 270) ^ 2)
				local vis = math.clamp(1.25 - d, 0, 1) * sm(t / 0.8)
				if t >= TL then
					local s = t - TL
					X, Y = X + o.bx * eo(s / 0.5), Y + o.by * eo(s / 0.5)
					vis = vis * (1 - math.clamp(s / 0.5, 0, 1))
				end
				local f = o.f
				if vis <= 0.01 then
					f.BackgroundTransparency, o.st.Transparency = 1, 1
				else
					local p = S2(X, Y)
					local w = o.s * 2 * k
					f.Position = UDim2.fromOffset(p.X, p.Y)
					f.Size = UDim2.fromOffset(w, w * o.wr)
					f.Rotation = o.r + o.vr * t * 5
					f.BackgroundTransparency = 1 - 0.14 * vis
					o.st.Transparency = 1 - 0.75 * vis
				end
			end
		elseif not loadHidden then
			loadHidden = true
			stage.Visible = false
			for _, o in ipairs(shards) do o.f.Visible = false end
		end

		local s = t - TH
		if s >= 0.35 then
			if s < 0.35 + STRIKE then s = 0.35 + (s - 0.35) * (0.33 / STRIKE) else s = s + (0.33 - STRIKE) end
		end
		if s < 0 then
			uiWind.black = DIM_MAX * sm(t / 0.6)
			introDim = sm(t / 0.6)
		elseif not assembling then
			uiWind.black = DIM_MAX + (1 - DIM_MAX) * sm(s / 0.5)
			introDim = 1
		end

		if t >= TL and s < 0.35 then
			local ms = (t - TL) * 1000
			ER.update(ms, sm((t - TL) / 0.45), ER.glAt(ms))
		end
		local bt = t - (TL + 3)
		local function boltShake(b) return (5 + 10 * math.clamp(b / BOLT, 0, 1)) * u end
		if bt >= 0 and s < 0.35 then
			local grow = sm(bt / 0.12)
			local w = ER.fw * 1.08
			local bh = ER.fy + ER.fh + 12
			local sh = bh * grow / #BS
			for n, f in ipairs(BS) do
				if bt - lastEdge > 0.14 then bsN[n] = (math.random() < 0.18) and rnd(1.04, 1.16) or rnd(0.95, 1.0) end
				bsW[n] = (bsW[n] or 1) + ((bsN[n] or 1) - (bsW[n] or 1)) * 0.25
				local wi = w * bsW[n] * (1 + 0.012 * math.sin(bt * 14 + n))
				f.Visible = true
				f.BackgroundTransparency = 0
				f.BackgroundColor3 = WHITE:Lerp(Color3.fromRGB(205, 228, 255), 0.5 + 0.5 * math.sin(bt * 22))
				f.Position = UDim2.fromOffset(X0, (n - 1) * sh)
				f.Size = UDim2.fromOffset(wi, sh + 2)
			end
			if bt - lastEdge > 0.14 then lastEdge = bt end
			bar2.Visible = true
			bar2.BackgroundTransparency = 0.6 + 0.12 * math.sin(bt * 17)
			bar2.Position = UDim2.fromOffset(X0, 0)
			bar2.Size = UDim2.fromOffset(w * 1.3, bh * grow)
			if bt - lastBr > 0.16 then
				lastBr = bt
				for bi, br in ipairs(BR) do
					local side = (bi % 2 == 0) and -1 or 1
					if bi > 8 then for _, f in ipairs(br) do f.Visible = false end continue end
					local a0 = Vector2.new(X0 + side * w * 0.5 * rnd(0.8, 1.0), rnd(0, bh) * grow)
					local b0 = a0 + Vector2.new(side * V.X * rnd(0.12, 0.42), rnd(-0.12, 0.3) * V.Y)
					local pts = jag(a0, b0, 0.45, 2)
					for n, f in ipairs(br) do
						if pts[n + 1] then f.Visible = true setSeg(f, pts[n], pts[n + 1], rnd(3, 5)) else f.Visible = false end
					end
				end
			end
			if bt > 0.35 then ER.crack(math.clamp((bt - 0.35) / (BOLT - 0.35), 0, 1)) end
			local j = boltShake(bt)
			L.Position = UDim2.fromOffset(rnd(-j, j), rnd(-j, j))
		elseif bar2.Visible then
			bar2.Visible = false
			for _, f in ipairs(BS) do f.Visible = false end
			for _, br in ipairs(BR) do for _, f in ipairs(br) do f.Visible = false end end
		end
		if s >= 0 then
			if s >= 0.35 then bar.Visible = false end
			if s >= 0.35 and s < 4.5 then
				blk.Visible = true
				blk.BackgroundTransparency = s > 4.0 and sm((s - 4.0) / 0.4) or 0
			else
				blk.Visible = false
			end
			if s >= 0.35 and s < 0.68 then
				local fk = (s - 0.35) / 0.33
				local fwid = V.X * 0.04 + V.X * 1.1 * eo(fk)
				flash.Visible = true
				flash.AnchorPoint = Vector2.new(0.5, 0)
				flash.Position = UDim2.fromOffset(X0, 0)
				flash.Size = UDim2.fromOffset(fwid, V.Y)
				flash.BackgroundTransparency = math.clamp((fk - 0.6) / 0.4, 0, 1) * 0.85
			elseif flash.Visible then
				flash.Visible = false
			end
			if s >= 0.35 and s < 0.68 then
				local kk = (s - 0.35) / 0.33
				local R = M * (0.12 + 0.55 * kk)
				if s - lastStar > 0.085 then
					lastStar = s
					for i, sp in ipairs(spikes) do
						local a = i / #spikes * 6.283 + rnd(-0.05, 0.05)
						local len = R * ((i % 2 == 0) and rnd(0.7, 1.5) or rnd(0.35, 0.6))
						sp.Visible = true
						setSeg(sp, Vector2.new(X0, Y0), Vector2.new(X0 + math.cos(a) * len, Y0 + math.sin(a) * len * 0.75), R * 0.09)
					end
				end
				starDisc.Visible = true
				starDisc.Position = UDim2.fromOffset(X0, Y0)
				starDisc.Size = UDim2.fromOffset(R * 0.9, R * 0.7)
				bar.Visible = true
				bar.Position = UDim2.fromOffset(X0, 0)
				bar.Size = UDim2.fromOffset(ER.fw * 1.08 * (1 + 0.25 * kk), ER.fy + ER.fh + 12)
				for i = 1, 14 do
					local o = ink[i]
					local dd = M * o.r * (0.35 + kk * 0.5)
					o.f.Visible = true
					o.f.Position = UDim2.fromOffset(X0 + math.cos(o.a) * dd, Y0 + math.sin(o.a) * dd * 0.75)
					local sz = M * o.s * 2
					o.f.Size = UDim2.fromOffset(sz * 1.5, sz * o.asp)
				end
			else
				starDisc.Visible = false
				if s >= 0.68 then
					for _, sp in ipairs(spikes) do sp.Visible = false end
					for _, o in ipairs(ink) do o.f.Visible = false end
				end
			end
			if s >= 0.68 and s < 4.1 then
				if fxA then
					if not fxE then
						fxE = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.92), BackgroundTransparency = 1, Image = fxA, ZIndex = 7, Active = false, Position = UDim2.fromOffset(X0, Y0) }, L)
					end
					local gs = s - 0.68
					local sc = 0.3 + 0.85 * backOut(gs / 0.4) + 0.15 * sm(gs / 2.2)
					local fw_ = V.X * 1.05 * sc
					fxE.Visible = true
					fxE.Size = UDim2.fromOffset(fw_, fw_ * 0.5625)
					fxE.ImageTransparency = sm((s - 2.0) / 1.7)
				end
				if not glassShards then
					glassShards, glassT0 = {}, s
					for i = 1, 42 do
						local sz = rnd(10, 36)
						local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 14, Active = false, Size = UDim2.fromOffset(sz, sz * rnd(0.35, 1)), Position = UDim2.fromOffset(X0, Y0), Rotation = rnd(0, 360) }, L)
						new("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.2 }, f)
						local a, sp = rnd(0, 6.283), rnd(500, 1500) * (M / 800)
						glassShards[i] = { f = f, r = f.Rotation, vx = math.cos(a) * sp, vy = math.sin(a) * sp - 200, vr = rnd(-600, 600) }
					end
				end
				local gs = s - glassT0
				for _, o in ipairs(glassShards) do
					if gs > 2 then o.f.Visible = false
					else
						o.f.Position = UDim2.fromOffset(X0 + o.vx * gs, Y0 + o.vy * gs + 500 * gs * gs)
						o.f.Rotation = o.r + o.vr * gs
						o.f.BackgroundTransparency = 0.55 + 0.45 * sm(gs / 1.8)
					end
				end
				if fxA then
				elseif s < 2.6 then
					if s - lastArc > 0.07 then
						lastArc = s
						for _, arc in ipairs(ARC) do
							local a, len = rnd(0, 6.283), M * rnd(0.4, 0.95)
							local pts = jag(Vector2.new(X0, Y0), Vector2.new(X0 + math.cos(a) * len, Y0 + math.sin(a) * len * 0.75), 0.45, 3)
							for n, f in ipairs(arc) do
								if pts[n + 1] then f.Visible = true setSeg(f, pts[n], pts[n + 1], rnd(3, 8)) else f.Visible = false end
							end
						end
					end
				elseif lastArc > 0 then
					lastArc = -2
					for _, arc in ipairs(ARC) do for _, f in ipairs(arc) do f.Visible = false end end
				end
				local die = sm((s - 2.1) / 1.9)
				local kk = math.clamp((s - 0.68) / 1.8, 0, 1)
				local in_ = sm((s - 0.68) / 0.18)
				local j = 14 * (1 - die)
				gold.Visible = true
				gold.GroupTransparency = die
				gc.Position = UDim2.fromOffset(X0 + rnd(-j, j), Y0 + rnd(-j, j))
				gcS.Scale = 1 - 0.82 * die
				local bw = V.X * (0.2 + 0.05 * math.sin(s * 31)) * in_
				beam.Size = UDim2.fromOffset(math.max(2, bw * 2), M * 4)
				for i, r in ipairs(rays) do
					local a = r.a + math.sin(s * 2 + i * 7) * 0.12
					local len = r.L
					local ep = Vector2.new(math.cos(a) * len, math.sin(a) * len)
					setSeg(r.f, Vector2.new(1, 1), Vector2.new(1, 1) + ep, math.max(4, len * r.wd * 1.6))
					r.f.Visible = not fxA
				end
				for _, o in ipairs(inkG) do
					local dd = M * ((o.r + o.v * s * 0.5) % 0.55 + 0.27)
					o.f.Position = UDim2.fromOffset(1 + math.cos(o.a) * dd, 1 + math.sin(o.a) * dd * 0.75)
					local sz = M * o.s * 2
					o.f.Size = UDim2.fromOffset(sz * 1.5, sz * o.asp)
				end
				for _, e in ipairs(embers) do
					local q = (s * e.v * 1.3 + e.d) % 1
					local r = q * M * 0.65
					e.f.Position = UDim2.fromOffset(1 + math.cos(e.a) * r, 1 + math.sin(e.a) * r * 0.75)
					e.f.Size = UDim2.fromOffset(e.s, e.s)
					e.f.BackgroundTransparency = math.clamp(q, 0, 1)
				end
				local cr = M * (0.2 + 0.12 * kk + 0.015 * math.sin(s * 40))
				core.Size = UDim2.fromOffset(cr * 2, cr * 2)
				core.BackgroundTransparency = 1 - in_ * 0.85
			else
				if gold.Visible then gold.Visible = false end
				if fxE then fxE.Visible = false end
			end
			do
				local amp = 0
				if s < 0.35 then
					amp = bt >= 0 and boltShake(bt) or 0
				elseif s < 0.68 then
					amp = 30 * u
				elseif s < 4.2 then
					local dec = 1 - sm((s - 0.68) / 3.5)
					amp = 30 * u * dec * dec
				end
				if amp > 0.3 then
					L.Position = UDim2.fromOffset(rnd(-amp, amp), rnd(-amp, amp))
				elseif L.Position ~= UDim2.new() then
					L.Position = UDim2.new()
				end
			end
			if s >= 0.32 and s < 2.4 then ER.shatter(s - 0.32) elseif s >= 2.4 and ER.tiles then
				for _, o in ipairs(ER.tiles) do o.g:Destroy() end
				ER.tiles = nil
				ER.shatter = function() end
			end
			if s > 2.2 and s < 4.2 then
				local i = math.floor(s * 7) % 2 + 1
				local a = sm((s - 2.2) / 0.4) * (1 - sm((s - 3) / 1.2))
				for n, g in ipairs(fsets) do
					g.Visible = (n == i) and a > 0.01
					g.GroupTransparency = 1 - a
				end
			else
				for _, g in ipairs(fsets) do g.Visible = false end
			end

			if s > 3.9 and not bare then F0 = enterBare() end
			if bare and not assembling then
				if s > T_EYES and uiWind.shut then
					uiWind.shut = false
					pcall(uiWind.openEyes)
				end
				local lit = sm((s - T_LIT) / 0.5)
				pcall(function() uiWind.veilSet(0.95 - 0.75 * lit, 1) end)
				if s > T_ROAR and not roarAt then
					roarAt = s
					uiWind.force = { name = "roar", t0 = os.clock(), dur = 4 }
				end
				if roarAt then
					local q = s - roarAt
					if q > ROAR_GAP and not roar2At then
						roar2At = s
						uiWind.force = { name = "roar", t0 = os.clock(), dur = 4 }
					end
					local mx0 = V.X / 2 - BW * F0 * 0.54 + BW * F0 * 0.526
					local my0 = (V.Y - BH * F0) / 2 + BH * F0 * 0.68
					for i = 1, 8 do
						local wt = (i <= 4 and 0 or ROAR_GAP) + ((i - 1) % 4) * 0.2
						if not waveDone[i] and q >= wt then
							waveDone[i] = true
							if true then continue end
							local f = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0, Active = false, ZIndex = 13, Position = UDim2.fromOffset(mx0, my0), Size = UDim2.fromOffset(24, 24) }, L)
							corner(f, 99)
							local st = new("UIStroke", { Thickness = 7, Color = WHITE, Transparency = 0.2 }, f)
							local info = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
							TweenService:Create(f, info, { Size = UDim2.fromOffset(M * 1.8, M * 1.8) }):Play()
							TweenService:Create(st, info, { Transparency = 1, Thickness = 1 }):Play()
							task.delay(1.6, function() pcall(function() f:Destroy() end) end)
						end
					end
					local function pulse(qq) if qq < 0 or qq > 2.6 then return 0 end return sm(qq / 0.09) * (1 - sm((qq - 0.5) / 2.1)) end
					local sk = math.max(pulse(q), roar2At and pulse(s - roar2At) or 0)
					local kA = 16 * sk * F0
					shell.Position = UDim2.fromOffset(V.X / 2 - BW * F0 * 0.54 + kA * (math.sin(t * 63) + 0.6 * math.sin(t * 101 + 1)) * 0.5, (V.Y - BH * F0) / 2 + kA * (math.sin(t * 57 + 2) + 0.6 * math.sin(t * 89)) * 0.5)
					if q < ROAR_GAP + 2.6 then
						local la = sm(q / 0.1) * (1 - sm((q - (ROAR_GAP + 2)) / 0.55))
						if s - lastLines > 0.06 then
							lastLines = s
							for i, l in ipairs(lines) do
								local a = (i + rnd(-0.4, 0.4)) / #lines * 6.283
								local i0, i1 = rnd(0.76, 1.1), 1.5
								local ca, sa = math.cos(a), math.sin(a)
								l.Visible = true
								setSeg(l, Vector2.new(X0 + ca * i0 * V.X / 2, V.Y / 2 + sa * i0 * V.Y / 2), Vector2.new(X0 + ca * i1 * V.X / 2, V.Y / 2 + sa * i1 * V.Y / 2), rnd(2, 7))
								l:SetAttribute("a", rnd(0.35, 0.85))
							end
						end
						for _, l in ipairs(lines) do l.BackgroundTransparency = 1 - math.clamp((l:GetAttribute("a") or 0.5) * la, 0, 1) end
					else
						for _, l in ipairs(lines) do l.Visible = false end
					end
				end
			end
			if bare and s > PULL_T and step == 0 then
				step = 1
				for _, l in ipairs(lines) do l.Visible = false end
				uiWind.force = nil
				local ti = TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				TweenService:Create(uiScale, ti, { Scale = curScale }):Play()
				TweenService:Create(shell, ti, { Position = UDim2.fromOffset(winX, winY) }):Play()
				bgStroke.Transparency = 0.3
				local bv = Instance.new("NumberValue")
				bv.Value = 1
				bv.Changed:Connect(function(v) uiWind.black = v end)
				TweenService:Create(bv, ti, { Value = DIM_MAX }):Play()
				task.delay(0.6, function() bv:Destroy() end)
				task.spawn(function()
					local v0 = os.clock()
					while os.clock() - v0 < 1.3 and L.Parent do
						local a = 1 - sm((os.clock() - v0) / 1.3)
						pcall(function() uiWind.veilSet(0.2 * a, a) end)
						RunService.RenderStepped:Wait()
					end
					pcall(function() uiWind.veilSet(0, 0) end)
				end)
				assembling = true
				uiWind.black = 1
			end
		end

		if assembling then
			local a = s - ASM0
			if step == 1 then
				if s > PULL_T + 0.55 then
					uiWind.black = nil
					introDim = 1
					dimK = 1
					step = 2
				end
			end
			if a >= 0 and step == 2 and not ptsInit then
				ptsInit = true
				step = 3
				flat.Visible = true
				content.Parent = win
				chrome.Parent = win
				chrome.Visible = true
				win.GroupTransparency = 1
				win.Visible = true
				TweenService:Create(win, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
				local sx, sy, sw, sh = winX, winY, BW * curScale, BH * curScale
				local mx, my = sx + sw * 0.526, sy + sh * 0.68
				for _, p in ipairs(pts) do
					p.sx, p.sy = mx + rnd(-40, 40), my + rnd(-30, 30)
					p.tx, p.ty = sx + rnd(0, sw), sy + rnd(0, sh)
					p.cx, p.cy = rnd(0, V.X), rnd(0, V.Y)
					p.sz = p.smoke and rnd(60, 140) or rnd(9, 26)
					p.rot = rnd(-90, 90)
					p.dur = rnd(0.7, 1.1)
					p.en = rnd(0.45, ASM_LEN - 0.5)
				end
			end
			if ptsInit then
				for _, p in ipairs(pts) do
					local kq = (a - (p.en - p.dur)) / p.dur
					local after = a - p.en
					if kq < 0 or after > 0.45 then
						p.f.Visible = false
					else
						local e = sm(kq)
						local uu = 1 - e
						local x = uu * uu * p.sx + 2 * uu * e * p.cx + e * e * p.tx
						local y = uu * uu * p.sy + 2 * uu * e * p.cy + e * e * p.ty
						local fade = 1 - math.clamp(after / 0.45, 0, 1)
						p.f.Visible = true
						p.f.Position = UDim2.fromOffset(x, y)
						if p.smoke then
							local z = p.sz * (1.3 - 0.6 * e)
							p.f.Size = UDim2.fromOffset(z, z)
							p.f.BackgroundTransparency = 1 - 0.18 * fade * math.clamp(kq * 3, 0, 1)
						else
							local z = p.sz * (1.2 - 0.5 * e)
							p.f.Size = UDim2.fromOffset(z, z * 0.7)
							p.f.Rotation = p.rot * uu
							p.f.BackgroundTransparency = 1 - 0.22 * fade
						end
					end
				end
			end
			if a >= ASM_LEN then break end
		end
		RunService.RenderStepped:Wait()
	end

	pcall(function() skipBtn:Destroy() end)
	local wasAssembling = assembling
	if skipped then
		pcall(function() L:Destroy() end)
		if wasAssembling then
			uiWind.black, introDim, dimK = nil, 1, 1
			settle()
		else
			uiWind.force, uiWind.shut = nil, false
			pcall(function() uiWind.veilSet(0, 0) end)
			flat.Visible = true
			content.Parent = flat
			chrome.Parent = shell
			shell.Visible = false
			bgStroke.Transparency = 0.3
			bgCorner.CornerRadius = UDim.new(0, 30)
			if uiWind.artCorner then uiWind.artCorner.CornerRadius = UDim.new(0, 30) end
			local b0 = uiWind.black or DIM_MAX
			for i = 1, 10 do
				uiWind.black = b0 + (DIM_MAX - b0) * (i / 10)
				task.wait(0.03)
			end
			uiWind.black, introDim, dimK = nil, 1, 1
			lcx, lcy = C.X, C.Y
			logo.Position = UDim2.fromOffset(lcx, lcy)
			logoScale.Scale = 1
			logoImg.ImageTransparency = 0
			logo.ZIndex = 40
			logo.Visible = true
			busy = false
			expand()
		end
	else
		pcall(function() L:Destroy() end)
		settle()
	end
	introDim, uiWind.black = nil, nil
	task.delay(0.3, function() logo.ZIndex = 1 end)
	if not skipped then
		task.spawn(function()
			pcall(function()
				local sw = new("Frame", { Name = "sweep", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 20, Active = false }, shell)
				corner(sw, 30)
				local gr = new("UIGradient", {
					Rotation = 20, Offset = Vector2.new(-1.2, 0),
					Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }),
				}, sw)
				TweenService:Create(gr, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Offset = Vector2.new(1.2, 0) }):Play()
				task.delay(0.85, function() pcall(function() sw:Destroy() end) end)
			end)
			pcall(function()
				local lbls = uiWind.statLbl
				if not lbls then return end
				local list = {}
				for _, l in pairs(lbls) do
					local txt = l.Text
					local num, suf = txt:match("^([%d,%.]+)(M?)$")
					local n = num and tonumber((num:gsub(",", "")))
					if n then list[#list + 1] = { l = l, txt = txt, n = n, suf = suf, dec = suf == "M" } end
				end
				local c0 = os.clock()
				while os.clock() - c0 < 1.2 do
					for i, o in ipairs(list) do
						if o.l.Text ~= o.txt and o.l.Text ~= o.cur then o.dead = true end
						if not o.dead then
							local kq = math.clamp((os.clock() - c0 - i * 0.07) / 0.8, 0, 1)
							local x = o.n * (1 - (1 - kq) ^ 3)
							o.cur = (kq >= 1) and o.txt or (o.dec and string.format("%.1fM", x) or tostring(math.floor(x + 0.5)))
							o.l.Text = o.cur
						end
					end
					RunService.RenderStepped:Wait()
				end
				for _, o in ipairs(list) do if not o.dead then o.l.Text = o.txt end end
			end)
		end)
		task.spawn(function()
			pcall(function()
				local fxg = new("Frame", { Name = "sparks", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 31, Active = false }, gui)
				local sx, sy, sw, sh = winX, winY, BW * curScale, BH * curScale
				local emb = {}
				for i = 1, 40 do
					emb[i] = { f = new("Frame", { Size = UDim2.fromOffset(2, 2), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, fxg), x = sx + rnd(0, sw), y = sy + rnd(0, sh), vx = rnd(-40, 40), vy = rnd(-60, 40) }
				end
				local arcs, nx, last, s0 = {}, 0, os.clock(), os.clock()
				while gui.Parent do
					local n = os.clock()
					local s = n - s0
					local dt = math.min(0.05, n - last)
					last = n
					if s > 1.4 then break end
					if s > nx then
						nx = s + 0.07
						for _, f in ipairs(arcs) do f:Destroy() end
						arcs = {}
						for _ = 1, 5 do
							local top, a, e = math.random() < 0.6, rnd(0, 0.85), math.random() < 0.5 and 0 or 1
							local prev
							for i = 0, 11 do
								local kq = a + i * 0.014
								local p = Vector2.new(sx + (top and kq * sw or e * sw) + rnd(-9, 9), sy + (top and e * sh or kq * sh) + rnd(-9, 9))
								if prev then arcs[#arcs + 1] = seg(fxg, prev, p, 1.5, Color3.fromRGB(228, 243, 255), 0, 1) end
								prev = p
							end
						end
					end
					for _, f in ipairs(arcs) do f.BackgroundTransparency = s / 1.4 end
					for _, p in ipairs(emb) do
						p.vy = p.vy + 220 * dt
						p.x, p.y = p.x + p.vx * dt, p.y + p.vy * dt
						p.f.Position = UDim2.fromOffset(p.x, p.y)
						p.f.BackgroundTransparency = s / 1.4
					end
					RunService.RenderStepped:Wait()
				end
				fxg:Destroy()
			end)
		end)
	end
	task.delay(0.75, function() introDone = true end)
end
local introStarted = false
local function startIntro()
	if introStarted or not INTRO then return end
	introStarted = true
	if genv.DxZ_AutoSkip == true then
		task.spawn(function()
			lcx, lcy = LOGO / 2 + 18, vp().Y - LOGO / 2 - 18
			logo.Position = UDim2.fromOffset(lcx, lcy)
			logoScale.Scale = 1
			logoImg.ImageTransparency = 0
			logo.ZIndex = 40
			logo.Visible = true
			busy = false
			task.wait(0.15)
			pcall(expand)
			task.delay(0.9, function() logo.ZIndex = 1; introDone = true end)
		end)
		return
	end
	task.spawn(function()
		local ok, err = pcall(runIntro)
		if not ok then
			warn("[DxZ] intro lỗi: " .. tostring(err))
			pcall(function() if genv.DxZBootKill then genv.DxZBootKill() end end)
			pcall(function() local o = gui:FindFirstChild("intro"); if o then o:Destroy() end end)
			pcall(function() local o = gui:FindFirstChild("DxZSkip"); if o then o:Destroy() end end)
			pcall(function() local o = gui:FindFirstChild("sparks"); if o then o:Destroy() end end)
			uiWind.black, uiWind.force, uiWind.shut = nil, nil, false
			pcall(function() uiWind.veilSet(0, 0) end)
			pcall(function()
				flat.Visible = true
				content.Parent = flat
				chrome.Parent = shell
				win.Visible = false
				win.GroupTransparency = 0
				shell.Visible = false
				bgStroke.Transparency = 0.3
				bgCorner.CornerRadius = UDim.new(0, 30)
				if uiWind.artCorner then uiWind.artCorner.CornerRadius = UDim.new(0, 30) end
			end)
			logo.ZIndex = 1
			introDim = nil
			busy = false
			lcx, lcy = LOGO / 2 + 18, vp().Y - LOGO / 2 - 18
			if minimized then pcall(expand) end
			task.delay(0.8, function() introDone = true end)
		end
	end)
end
uiWind.startIntro = startIntro
if INTRO then task.delay(75, startIntro) end
end

do
	local BAR_HOLD = 1.0
	local barY = 461
	local barHalo = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY), Size = UDim2.fromOffset(180, 30),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 1,
	}, chrome)
	corner(barHalo, 99)
	local barBack = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY), Size = UDim2.fromOffset(162, 16),
		BackgroundColor3 = Color3.fromRGB(8, 10, 14), BackgroundTransparency = 0.3, BorderSizePixel = 0, ZIndex = 2,
	}, chrome)
	corner(barBack, 99)
	local barPill = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY), Size = UDim2.fromOffset(140, 8),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 3,
	}, chrome)
	corner(barPill, 99)
	local barSt = stroke(barPill, 1.5, 0.1)
	local barOuter = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY - 2), Size = UDim2.fromOffset(340, 44),
		BackgroundTransparency = 1, Active = true, ZIndex = 5,
	}, chrome)
	local barCore = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(BW / 2, barY), Size = UDim2.fromOffset(200, 34),
		BackgroundTransparency = 1, Active = true, ZIndex = 6,
	}, chrome)
	local barDown, barHov = false, 0
	local function barLook(state)
		local w, h = 140, 8
		if state >= 1 then w, h = 180, 10 end
		tw(barPill, 0.2, { Size = UDim2.fromOffset(w, h), BackgroundTransparency = state >= 1 and 0 or 0.12 })
		tw(barSt, 0.2, { Transparency = state >= 1 and 0 or 0.1, Thickness = state == 2 and 2.5 or 1.5 })
		tw(barBack, 0.2, { Size = UDim2.fromOffset(w + 22, h + 8) })
		tw(barHalo, 0.25, { Size = UDim2.fromOffset(w + 40, h + 22), BackgroundTransparency = state == 2 and 0.45 or (state == 1 and 0.72 or 0.9) })
	end
	local function startBar(input, instant)
		if not claim(input) then return end
		closeDD()
		barDown = true
		barLook(1)
		local down, armed = true, false
		local curPos = v2(input.Position)
		local x0, y0, p0
		local function arm()
			armed = true
			x0, y0, p0 = winX, winY, curPos
			barLook(2)
		end
		if instant then arm() else task.delay(BAR_HOLD, function() if down then arm() end end) end
		track(input, function(pos)
			curPos = v2(pos)
			if not armed then return end
			local d = curPos - p0
			winX, winY = x0 + d.X, y0 + d.Y
			clampPos()
			winDirty = true
		end, function()
			down, barDown = false, false
			barLook(barHov > 0 and 1 or 0)
		end)
	end
	for _, f in ipairs({ barOuter, barCore }) do
		f.MouseEnter:Connect(function() barHov = barHov + 1; if not barDown then barLook(1) end end)
		f.MouseLeave:Connect(function() barHov = math.max(0, barHov - 1); if barHov == 0 and not barDown then barLook(0) end end)
	end
	barCore.InputBegan:Connect(function(input) if isPress(input) then startBar(input, true) end end)
	barOuter.InputBegan:Connect(function(input) if isPress(input) then startBar(input, false) end end)
	barLook(0)

	local DWELL, RIMR, RIML = 1.0, 46, 170
	local resizing, touchDown, hovers = false, false, 0
	local ovX, ovY = nil, nil

	local rimDefs = {
		{ sx = -10, sy = -10, w = BW + 20, h = 56, rot = 0 },
		{ sx = -10, sy = BH - 46, w = BW + 20, h = 56, rot = 0 },
		{ sx = -10, sy = 44, w = 56, h = BH - 88, rot = 90 },
		{ sx = BW - 46, sy = 44, w = 56, h = BH - 88, rot = 90 },
	}
	local rims = {}
	for i, d in ipairs(rimDefs) do
		local clip = new("Frame", {
			Position = UDim2.fromOffset(d.sx, d.sy), Size = UDim2.fromOffset(d.w, d.h),
			BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
		}, chrome)
		local ring = new("Frame", { Position = UDim2.fromOffset(-d.sx, -d.sy), Size = UDim2.fromOffset(BW, BH), BackgroundTransparency = 1 }, clip)
		corner(ring, 30)
		local st = new("UIStroke", { Thickness = 3, Transparency = 1, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
		rims[i] = { st = st, gr = new("UIGradient", { Rotation = d.rot }, st), on = false }
	end

	local function peakSeq(p, w, peak)
		p = math.clamp(p, 0.002, 0.998)
		local a, b = p - w, p + w
		local function f(t) return 1 - (1 - peak) * math.max(0, 1 - math.abs(t - p) / w) end
		local k = { NumberSequenceKeypoint.new(0, f(0)) }
		if a > 0.002 then k[#k + 1] = NumberSequenceKeypoint.new(a, 1) end
		k[#k + 1] = NumberSequenceKeypoint.new(p, peak)
		if b < 0.998 then k[#k + 1] = NumberSequenceKeypoint.new(b, 1) end
		k[#k + 1] = NumberSequenceKeypoint.new(1, f(1))
		return NumberSequence.new(k)
	end
	local function rimSet(lx, ly, osx, osy)
		if osx == 1 then lx = BW elseif osx == -1 then lx = 0 end
		if osy == 1 then ly = BH elseif osy == -1 then ly = 0 end
		local ax, ay = math.clamp(lx / BW, 0, 1), math.clamp(ly / BH, 0, 1)
		local inX, inY = lx > -12 and lx < BW + 12, ly > -12 and ly < BH + 12
		local dist = { math.abs(ly), math.abs(ly - BH), math.abs(lx), math.abs(lx - BW) }
		local along = { ax, ax, ay, ay }
		local len = { RIML / BW, RIML / BW, RIML / BH, RIML / BH }
		local inside = { inX, inX, inY, inY }
		for i, r in ipairs(rims) do
			local on = inside[i] and dist[i] < RIMR
			if on then
				r.gr.Transparency = peakSeq(along[i], len[i], 0.85 * math.min(1, dist[i] / RIMR))
				if not r.on then tw(r.st, 0.12, { Transparency = 0 }) end
			elseif r.on then
				tw(r.st, 0.2, { Transparency = 1 })
			end
			r.on = on
		end
	end
	local function rimClear()
		for _, r in ipairs(rims) do
			if r.on then tw(r.st, 0.25, { Transparency = 1 }); r.on = false end
		end
	end
	local function toLocal(sx, sy)
		local a = shell.AbsolutePosition
		local s = shell.AbsoluteSize.X / BW
		if s <= 0 then s = 1 end
		return (sx - a.X) / s, (sy - a.Y) / s
	end
	local lastM = Vector2.new(-1, -1)
	rimFrame = function()
		if touchDown then return end
		if hovers > 0 or resizing then
			local m = UIS:GetMouseLocation()
			if resizing or m ~= lastM then
				lastM = m
				local lx, ly = toLocal(m.X, m.Y)
				rimSet(lx, ly, ovX, ovY)
			end
		else
			rimClear()
		end
	end

	local NR, RR = 240, 30
	local pts, dots, rayGen = {}, {}, 0
	do
		local sw, sh, arc = BW - 2 * RR, BH - 2 * RR, math.pi * RR / 2
		local segs = {}
		local function line(len, x0, y0, dx, dy) segs[#segs + 1] = { len, function(t) return x0 + dx * t, y0 + dy * t end } end
		local function turn(cx, cy, a0) segs[#segs + 1] = { arc, function(t) local a = a0 + t / RR; return cx + RR * math.cos(a), cy + RR * math.sin(a) end } end
		line(sw, RR, 0, 1, 0) turn(BW - RR, RR, -math.pi / 2)
		line(sh, BW, RR, 0, 1) turn(BW - RR, BH - RR, 0)
		line(sw, BW - RR, BH, -1, 0) turn(RR, BH - RR, math.pi / 2)
		line(sh, 0, BH - RR, 0, -1) turn(RR, RR, math.pi)
		local P = 2 * sw + 2 * sh + 4 * arc
		for i = 1, NR do
			local d = (i - 1) / NR * P
			for _, sg in ipairs(segs) do
				if d <= sg[1] then pts[i] = Vector2.new(sg[2](d)) break end
				d = d - sg[1]
			end
			pts[i] = pts[i] or Vector2.new(RR, 0)
		end
	end
	local function startRay(lx, ly, onDone)
		rayGen = rayGen + 1
		local gen = rayGen
		if #dots == 0 then
			for i = 1, NR do
				local d = new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(pts[i].X, pts[i].Y),
					BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 4, Visible = false,
				}, chrome)
				corner(d, 99)
				dots[i] = d
			end
		end
		local from, best = 1, math.huge
		for i, p in ipairs(pts) do
			local m = (p - Vector2.new(lx, ly)).Magnitude
			if m < best then from, best = i, m end
		end
		local function paint(prog, k)
			local head = prog * NR
			for i, d in ipairs(dots) do
				local g = head - ((i - from) % NR)
				if g < 0 then
					d.Visible = false
				else
					local b = (0.35 + 0.65 * math.clamp(1 - g / (NR * 0.22), 0, 1)) * k
					d.Visible = true
					d.BackgroundTransparency = 1 - b
					d.Size = UDim2.fromOffset(4 + 8 * b, 4 + 8 * b)
				end
			end
		end
		local t0, prog, fadeT = os.clock(), 0, nil
		local conn
		conn = RunService.RenderStepped:Connect(function()
			if gen ~= rayGen then conn:Disconnect() return end
			local now = os.clock()
			if not fadeT then
				prog = math.min(1, (now - t0) / DWELL)
				paint(prog, 1)
				if prog >= 1 then fadeT = now onDone() end
			else
				local u = (now - fadeT) / 0.4
				if u >= 1 then
					for _, d in ipairs(dots) do d.Visible = false end
					conn:Disconnect()
				else
					paint(prog, 1 - u)
				end
			end
		end)
		return function() fadeT = fadeT or os.clock() end
	end

	local function startResize(input, sx, sy)
		if not claim(input) then return end
		closeDD()
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		local curPos = v2(input.Position)
		local down, armed = true, false
		local s0, w0, h0, l0, t0, r0, b0, cx0, cy0, p0
		resizing, touchDown = true, isTouch
		local function touchRim(pos)
			if not isTouch then return end
			local lx, ly = toLocal(pos.X, pos.Y + GuiService:GetGuiInset().Y)
			rimSet(lx, ly, sx, sy)
		end
		touchRim(input.Position)
		for _, r in ipairs(rims) do tw(r.st, DWELL, { Thickness = 4.5 }) end
		local px, py = input.Position.X, input.Position.Y + GuiService:GetGuiInset().Y
		local lx, ly = toLocal(px, py)
		if sx == 1 then lx = BW elseif sx == -1 then lx = 0 end
		if sy == 1 then ly = BH elseif sy == -1 then ly = 0 end
		local stopRay = startRay(lx, ly, function()
			if not down then return end
			armed = true
			ovX, ovY = sx, sy
			s0 = curScale
			w0, h0 = BW * s0, BH * s0
			l0, t0 = winX, winY
			r0, b0 = l0 + w0, t0 + h0
			cx0, cy0 = l0 + w0 / 2, t0 + h0 / 2
			p0 = curPos
			for _, r in ipairs(rims) do tw(r.st, 0.15, { Thickness = 6 }) end
			tw(bgStroke, 0.15, { Transparency = 0.1 })
		end)
		track(input, function(pos)
			curPos = v2(pos)
			touchRim(pos)
			if not armed then return end
			local d = curPos - p0
			local k
			if sx ~= 0 then k = (w0 + sx * d.X) / BW end
			if sy ~= 0 then
				local k2 = (h0 + sy * d.Y) / BH
				k = k and math.max(k, k2) or k2
			end
			curScale = math.clamp(k, math.min(0.4, s0), math.max(maxScaleFor(), s0))
			local nw, nh = BW * curScale, BH * curScale
			if sx == -1 then winX = r0 - nw elseif sx == 0 then winX = cx0 - nw / 2 else winX = l0 end
			if sy == -1 then winY = b0 - nh elseif sy == 0 then winY = cy0 - nh / 2 else winY = t0 end
			winDirty = true
		end, function()
			down = false
			stopRay()
			resizing, touchDown = false, false
			ovX, ovY = nil, nil
			for _, r in ipairs(rims) do tw(r.st, 0.2, { Thickness = 3 }) end
			tw(bgStroke, 0.25, { Transparency = 0.3 })
			if isTouch then rimClear() end
			if armed and changedHook then changedHook() end
		end)
	end
	local hdefs = {
		{ 1, 0, BW - 10, 14, 44, BH - 28, 3 }, { -1, 0, -34, 14, 44, BH - 28, 3 },
		{ 0, 1, 14, BH - 10, BW - 28, 44, 3 }, { 0, -1, 14, -34, BW - 28, 44, 3 },
		{ 1, 1, BW - 14, BH - 14, 48, 48, 4 }, { -1, 1, -34, BH - 14, 48, 48, 4 },
		{ 1, -1, BW - 14, -34, 48, 48, 4 }, { -1, -1, -34, -34, 48, 48, 4 },
	}
	for _, d in ipairs(hdefs) do
		local sx, sy = d[1], d[2]
		local h = new("Frame", {
			Position = UDim2.fromOffset(d[3], d[4]), Size = UDim2.fromOffset(d[5], d[6]),
			BackgroundTransparency = 1, Active = true, ZIndex = d[7],
		}, chrome)
		h.MouseEnter:Connect(function() hovers = hovers + 1 end)
		h.MouseLeave:Connect(function() hovers = math.max(0, hovers - 1) end)
		h.InputBegan:Connect(function(input)
			if isPress(input) then startResize(input, sx, sy) end
		end)
	end
end

do
	local cam = workspace.CurrentCamera
	if cam then
		conns[#conns + 1] = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			curScale = math.min(curScale, maxScaleFor())
			clampPos()
			clampLogo()
			logo.Position = UDim2.fromOffset(lcx, lcy)
			if (not minimized) and not busy then applyWin() end
		end)
	end
end

local function insideUI(p)
	local function inR(o)
		local ap, as = o.AbsolutePosition, o.AbsoluteSize
		return p.X >= ap.X and p.X <= ap.X + as.X and p.Y >= ap.Y and p.Y <= ap.Y + as.Y
	end
	if gui.Enabled and shell.Visible and inR(shell) then return true end
	local fl = gui:FindFirstChild("float")
	if fl then
		for _, c in ipairs(fl:GetChildren()) do
			if c:IsA("GuiObject") and c.Visible and inR(c) then return true end
		end
	end
	return false
end
conns[#conns + 1] = UIS.InputBegan:Connect(function(input, gp)
	if isPress(input) and openDD and not ddLock then
		local p = v2(input.Position)
		if (not openDD.hit(p)) and insideUI(p) then openDD.close() end
	end
	if input.KeyCode == Enum.KeyCode.RightShift and not gp then gui.Enabled = not gui.Enabled end
end)
conns[#conns + 1] = UIS.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		if openDD and openDD.over then openDD.wheel(input.Position.Z)
		elseif tabWheel then tabWheel(input.Position.Z) end
	end
end)

local reg = {}
local ignoreSet = {}
local loading = false
local function snapshot()
	local t = {}
	for k, r in pairs(reg) do if not ignoreSet[k] then t[k] = r.get() end end
	return t
end
local function ser(v)
	if type(v) ~= "table" then return tostring(v) end
	local keys = {}
	for k in pairs(v) do keys[#keys + 1] = tostring(k) end
	table.sort(keys)
	local out = {}
	for _, ks in ipairs(keys) do
		local val = v[ks]
		if val == nil then val = v[tonumber(ks)] end
		out[#out + 1] = ks .. "=" .. ser(val)
	end
	return "{" .. table.concat(out, ",") .. "}"
end
local dirtyCB, baseSig, setDirtyFn = nil, "", nil
local function changed()
	if (not loading) and dirtyCB then dirtyCB() end
end
changedHook = changed
reg["uiScale"] = {
	get = function() return math.floor(curScale * 1000 + 0.5) / 1000 end,
	set = function(v)
		v = tonumber(v)
		if not v then return end
		v = math.clamp(v, 0.3, maxScaleFor())
		local cx, cy = winX + BW * curScale / 2, winY + BH * curScale / 2
		curScale = v
		winX, winY = cx - BW * v / 2, cy - BH * v / 2
		clampPos()
		if (not minimized) and not busy then applyWin() end
		if floatSync then floatSync() end
	end,
}
local function rebase()
	baseSig = ser(snapshot())
	if setDirtyFn then setDirtyFn(false) end
end
local function applyCfg(t)
	if type(t) ~= "table" then return end
	loading = true
	if t.uiScale ~= nil and reg.uiScale then pcall(reg.uiScale.set, t.uiScale) end
	for k, v in pairs(t) do
		local r = reg[k]
		if r and k ~= "uiScale" and not ignoreSet[k] then pcall(r.set, v) end
	end
	loading = false
end

local function Button(parent, x, y, w, h, text, size, radius, cb)
	local f = glass(parent, x, y, w, h, radius)
	local sc = new("UIScale", { Scale = 1 }, f)
	local b = new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = text, TextSize = size, Font = FONTB, TextColor3 = TXT, AutoButtonColor = false }, f)
	local pressedScale = (h > 60) and 0.95 or 0.93
	b.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if not claim(input) then return end
		tw(sc, 0.12, { Scale = pressedScale })
		local d0, far = v2(input.Position), false
		track(input, function(pos)
			if (v2(pos) - d0).Magnitude > 14 then far = true; tw(sc, 0.3, { Scale = 1 }) end
		end, function()
			tw(sc, 0.3, { Scale = 1 })
			if (not far) and cb then cb() end
		end)
	end)
	return f, b
end

local function Toggle(row, on, cb, key)
	local W, H = 68, 32
	local t = glass(row, 332 - W, 4, W, H, 99)
	t.Active = true
	local glow = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = on and 0.7 or 1, BorderSizePixel = 0, ZIndex = 2 }, t)
	corner(glow, 99)
	local pill, st = makePill(t, 3)
	local P = Pill.new(pill, false, { base = 3, thick = 25, stroke = st })
	local function apply(snap)
		P:to(on and (W - 28) or 3, on and (W - 3) or 28, snap)
		tw(glow, 0.4, { BackgroundTransparency = on and 0.7 or 1 })
	end
	apply(true)
	t.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if not claim(input) then return end
		local d0, far = v2(input.Position), false
		track(input, function(pos)
			if (v2(pos) - d0).Magnitude > 14 then far = true end
		end, function(pos)
			if far then return end
			local ap, as = t.AbsolutePosition, t.AbsoluteSize
			if pos.X >= ap.X and pos.X <= ap.X + as.X and pos.Y >= ap.Y and pos.Y <= ap.Y + as.Y then
				on = not on
				apply(false)
				if cb then cb(on) end
				changed()
			end
		end)
	end)
	if key then
		reg[key] = {
			get = function() return on end,
			set = function(v)
				on = (v == true)
				apply(false)
				if cb then cb(on) end
			end,
		}
	end
end

local function Slider(row, min, max, step, v0, onCommit, key)
	local W, H, KW = 210, 40, 40
	local ctl = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(332 - W, 0), Size = UDim2.fromOffset(W, H), Active = true }, row)
	local line = glass(ctl, 0, 16, W, 8, 9)
	local fill = new("Frame", { Position = UDim2.fromOffset(0, 16), Size = UDim2.fromOffset(0, 8), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, ctl)
	corner(fill, 9)
	new("UIGradient", { Transparency = seq2(0.85, 0.2) }, fill)
	local knob, st = makePill(ctl, 5)
	local val = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONTB, TextSize = 14, TextColor3 = TXT, TextStrokeTransparency = 0.6, TextStrokeColor3 = Color3.new(0, 0, 0), ZIndex = 6, Text = "" }, knob)
	local P = Pill.new(knob, false, {
		base = 0, thick = 40, pumpSize = 12, stroke = st,
		cb = function(p) fill.Size = UDim2.fromOffset(math.max(0, (p.a.x + p.b.x) / 2), 8) end,
	})
	local cur, dragging = nil, false
	local function snapV(fr)
		local r = math.clamp(math.floor(fr * (max - min) / step + 0.5) * step + min, min, max)
		return math.floor(r * 10000 + 0.5) / 10000
	end
	local function setVal(x)
		if x ~= cur then
			local d = (cur == nil) and 0 or ((x > cur) and 1 or -1)
			cur = x
			val.Text = tostring(x)
			if d ~= 0 and dragging then
				P.a.v = P.a.v + d * 320
				P.b.v = P.b.v + d * 900
			end
		end
	end
	local function put(fr, snap, m)
		local l = fr * (W - KW)
		P:to(l, l + KW, snap, m)
	end
	setVal(v0)
	put((v0 - min) / (max - min), true)
	local function mv(pos)
		local sc = ctl.AbsoluteSize.X / W
		local px = (pos.X - ctl.AbsolutePosition.X) / sc
		local fr = math.clamp((px - KW / 2) / (W - KW), 0, 1)
		setVal(snapV(fr))
		put(fr, false, 2.5)
	end
	ctl.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if not claim(input) then return end
		dragging = true
		P.pumpT = 1; P:wake()
		mv(input.Position)
		track(input, mv, function()
			dragging = false
			P.pumpT = 0
			put((cur - min) / (max - min), false, 1)
			if onCommit then onCommit(cur) end
			changed()
		end)
	end)
	if key then
		reg[key] = {
			get = function() return cur end,
			set = function(v)
				v = tonumber(v)
				if not v then return end
				setVal(snapV((math.clamp(v, min, max) - min) / (max - min)))
				put((cur - min) / (max - min), false, 1)
				if onCommit then onCommit(cur) end
			end,
		}
	end
	return {
		setMax = function(m)
			max = math.max(m, min + step)
			if cur and cur > max then setVal(max) end
			put(((cur or min) - min) / (max - min), true)
		end,
	}
end

local function Input(row, v0, hint, key, onChange)
	local W = 210
	local holder = glass(row, 332 - W, 3, W, 34, 12)
	local tb = new("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.fromOffset(W - 20, 34),
		Text = v0 or "", PlaceholderText = hint or "", PlaceholderColor3 = DIM, TextColor3 = TXT, Font = FONT, TextSize = 14,
		ClearTextOnFocus = false, ClipsDescendants = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, holder)
	tb.FocusLost:Connect(function()
		if onChange then onChange(tb.Text) end
		changed()
	end)
	if key then
		reg[key] = {
			get = function() return tb.Text end,
			set = function(v)
				tb.Text = tostring(v or "")
				if onChange then onChange(tb.Text) end
			end,
		}
	end
	return { set = function(v) tb.Text = tostring(v or "") end }
end

local MAXVIS, ROWH = 4, 30
local function Dropdown(row, items, sel, onPick, opts)
	opts = opts or {}
	local multi, up, glowOn = opts.multi == true, opts.up == true, opts.glow == true
	local upPref = up
	items = table.clone(items)
	local n = #items
	local maxW = 0
	for _, s in ipairs(items) do
		maxW = math.max(maxW, TextService:GetTextSize(s, 14, FONT, Vector2.new(1000, 40)).X)
	end
	local hw = math.clamp(math.floor(maxW) + 48 + (multi and 26 or 0), opts.minW or 140, 212)
	local selIdx, chosen, glowIdx = 1, {}, nil
	if multi then
		for _, i in ipairs(sel or {}) do chosen[i] = true end
	else
		selIdx = sel or 1
	end
	local visH, contentH = 0, 0

	local root = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(332 - hw, 3), Size = UDim2.fromOffset(hw, 34) }, row)
	local header = glass(root, 0, 0, hw, 34, 12)
	header.Active = true
	local lab = label(header, "", 14, FONT, 12, 0, hw - 36, 34)
	lab.TextTruncate = Enum.TextTruncate.AtEnd
	local arrow = new("TextLabel", { BackgroundTransparency = 1, Text = up and "▲" or "▼", TextSize = 10, Font = FONT, TextColor3 = TXT, Position = UDim2.fromOffset(hw - 26, 0), Size = UDim2.fromOffset(16, 34) }, header)
	local list = new("Frame", {
		Size = UDim2.fromOffset(hw, 0), BackgroundColor3 = Color3.fromRGB(16, 18, 24),
		BackgroundTransparency = 0.05, BorderSizePixel = 0, ClipsDescendants = true, Visible = false, ZIndex = 10, Active = true,
	}, root)
	corner(list, 16)
	stroke(list, 1.5, 0.58)
	local holder = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(hw, 10), ZIndex = 10 }, list)
	local sbar = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 14, Visible = false }, list)
	corner(sbar, 99)
	local pillF, pst = makePill(holder, 11)
	local P = Pill.new(pillF, true, { base = 4, thick = hw - 8, stroke = pst })
	local itemLabels, boxes, made = {}, {}, {}
	local dd = { over = false }
	local scroll, scrollV, wt, touching = 0, 0, nil, false
	local edgeDir, edgeT0, edgeSp = 0, 0, 0

	local function maxScroll() return math.max(0, contentH - visH) end
	local function applyScroll()
		holder.Position = UDim2.fromOffset(0, -math.floor(scroll + 0.5))
		local ms = maxScroll()
		if ms > 0 then
			local trackH = visH - 12
			local th = math.max(18, trackH * visH / contentH)
			sbar.Size = UDim2.fromOffset(3, th)
			sbar.Position = UDim2.fromOffset(hw - 7, 6 + (trackH - th) * (scroll / ms))
			sbar.Visible = true
		else
			sbar.Visible = false
		end
	end

	local function headText()
		if multi then
			local t = {}
			for i = 1, n do if chosen[i] then t[#t + 1] = items[i] end end
			if #t == 0 then return "None" end
			return table.concat(t, ", ")
		end
		return items[selIdx] or "—"
	end
	local function styleHeader()
		lab.Text = headText()
		setGlow(lab, glowOn and (not multi) and glowIdx ~= nil and glowIdx == selIdx, TXT)
	end
	local function styleItems()
		for i, it in ipairs(itemLabels) do
			setGlow(it, glowOn and glowIdx == i, glowOn and DIM or TXT)
		end
	end
	local function chosenArray()
		local t = {}
		for i = 1, n do if chosen[i] then t[#t + 1] = i end end
		return t
	end
	local function updateBoxes()
		for i, f in pairs(boxes) do
			tw(f, 0.15, { BackgroundTransparency = chosen[i] and 0.05 or 1 })
		end
	end

	local function hoverTo(j, snap)
		if multi then
			if j >= 1 then
				if not pillF.Visible then snap = true end
				pillF.Visible = true
				P:to(4 + ROWH * (j - 1), 4 + ROWH * j, snap)
			else
				pillF.Visible = false
			end
		else
			local k = (j >= 1) and j or selIdx
			if k < 1 then pillF.Visible = false return end
			pillF.Visible = true
			P:to(4 + ROWH * (k - 1), 4 + ROWH * k, snap)
		end
	end

	local function build()
		for _, o in ipairs(made) do o:Destroy() end
		made, itemLabels, boxes = {}, {}, {}
		n = #items
		visH = 8 + ROWH * math.min(math.max(n, 1), MAXVIS)
		contentH = 8 + ROWH * math.max(n, 1)
		holder.Size = UDim2.fromOffset(hw, contentH)
		for i, s in ipairs(items) do
			local it = new("TextLabel", {
				BackgroundTransparency = 1, Text = s, TextSize = 14, Font = FONT, TextColor3 = TXT, TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Position = UDim2.fromOffset(14, 4 + ROWH * (i - 1)), Size = UDim2.fromOffset(hw - 20 - (multi and 26 or 0), ROWH), ZIndex = 12,
			}, holder)
			itemLabels[i] = it
			made[#made + 1] = it
			if multi then
				local bx = new("Frame", {
					Position = UDim2.fromOffset(hw - 28, 4 + ROWH * (i - 1) + 8), Size = UDim2.fromOffset(14, 14),
					BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 12,
				}, holder)
				corner(bx, 4)
				stroke(bx, 1.2, 0.35)
				boxes[i] = new("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8),
					BackgroundColor3 = WHITE, BackgroundTransparency = chosen[i] and 0.05 or 1, BorderSizePixel = 0, ZIndex = 13,
				}, bx)
				corner(boxes[i], 2)
				made[#made + 1] = bx
			end
		end
		scroll = math.clamp(scroll, 0, maxScroll())
		applyScroll()
		styleItems()
		styleHeader()
		hoverTo(-1, true)
	end
	build()

	local function listTop()
		return up and -(visH + 6) or 40
	end
	local function idxAt(pos)
		local sc = root.AbsoluteSize.X / hw
		local px = (pos.X - root.AbsolutePosition.X) / sc
		local py = (pos.Y - (root.AbsolutePosition.Y + listTop() * sc)) / sc
		if px < -30 or px > hw + 30 or py < -1 or py > visH + 1 then return -1, py end
		local cy = py + scroll
		for i = 1, n do
			local a = 4 + ROWH * (i - 1)
			if cy >= a - 1 and cy < a + ROWH + 1 then return i, py end
		end
		return -1, py
	end
	function dd.hit(pos)
		local sc = root.AbsoluteSize.X / hw
		local x0, y0 = root.AbsolutePosition.X, root.AbsolutePosition.Y
		local top = up and (listTop() - 6) or -6
		local bot = up and 40 or (40 + visH + 6)
		return pos.X >= x0 - 6 * sc and pos.X <= x0 + (hw + 6) * sc and pos.Y >= y0 + top * sc and pos.Y <= y0 + bot * sc
	end
	list.MouseEnter:Connect(function() dd.over = true end)
	list.MouseLeave:Connect(function() dd.over = false end)

	function dd.close()
		if openDD ~= dd then return end
		openDD = nil
		edgeDir, dd.rehover, dd.over = 0, nil, false
		if up then
			tw(list, 0.22, { Size = UDim2.fromOffset(hw, 0), Position = UDim2.fromOffset(0, -6) })
		else
			tw(list, 0.22, { Size = UDim2.fromOffset(hw, 0) })
		end
		tw(arrow, 0.3, { Rotation = 0 })
		task.delay(0.25, function()
			if openDD ~= dd then list.Visible = false; row.ZIndex = 1; if opts.raise then opts.raise(false) end end
		end)
	end
	local function open()
		closeDD()
		openDD = dd
		row.ZIndex = 20
		if opts.raise then opts.raise(true) end
		if opts.view then
			local v, sc = opts.view, root.AbsoluteSize.X / hw
			local ry = root.AbsolutePosition.Y
			local below = (v.AbsolutePosition.Y + v.AbsoluteSize.Y) - (ry + (40 + visH) * sc)
			local above = (ry - (visH + 6) * sc) - v.AbsolutePosition.Y
			up = upPref
			if up and above < 0 and below >= 0 then up = false
			elseif (not up) and below < 0 and above >= 0 then up = true end
			arrow.Text = up and "▲" or "▼"
		end
		list.Visible = true
		scroll, scrollV, wt = 0, 0, nil
		if (not multi) and maxScroll() > 0 then
			scroll = math.clamp(4 + ROWH * (selIdx - 2), 0, maxScroll())
		end
		applyScroll()
		local t = 0.34
		if up then
			list.Position = UDim2.fromOffset(0, -6)
			list.Size = UDim2.fromOffset(hw, 0)
			tw(list, t, { Size = UDim2.fromOffset(hw, visH), Position = UDim2.fromOffset(0, listTop()) })
		else
			list.Position = UDim2.fromOffset(0, 40)
			list.Size = UDim2.fromOffset(hw, 0)
			tw(list, t, { Size = UDim2.fromOffset(hw, visH) })
		end
		tw(arrow, 0.3, { Rotation = 180 })
		for i, it in ipairs(itemLabels) do
			it.TextTransparency = 1
			task.delay(math.min(i - 1, 5) * 0.035, function() tw(it, 0.2, { TextTransparency = 0 }) end)
		end
		hoverTo(-1, true)
	end

	local function choose(i)
		if multi then
			chosen[i] = (not chosen[i]) or nil
			updateBoxes()
			styleHeader()
			if onPick then onPick(chosenArray(), items) end
			changed()
		else
			selIdx = i
			styleHeader()
			hoverTo(i)
			if onPick then onPick(i, items[i]) end
			changed()
			task.delay(0.26, function() if openDD == dd then dd.close() end end)
		end
	end

	function dd.wheel(z)
		if maxScroll() <= 0 then return end
		wt = math.clamp((wt or scroll) - z * ROWH * 1.5, 0, maxScroll())
	end
	function dd.update(dt)
		local ms = maxScroll()
		if ms <= 0 then return end
		local old = scroll
		if wt then
			scroll = scroll + (wt - scroll) * math.min(1, dt * 14)
			if math.abs(wt - scroll) < 0.4 then scroll = wt; wt = nil end
		elseif edgeDir ~= 0 and os.clock() - edgeT0 > 0.3 then
			scroll = scroll + edgeDir * edgeSp * dt
		elseif (not touching) and math.abs(scrollV) > 8 then
			scroll = scroll + scrollV * dt
			scrollV = scrollV * math.max(0, 1 - 5 * dt)
		end
		if scroll < 0 then scroll = 0; scrollV = 0 elseif scroll > ms then scroll = ms; scrollV = 0 end
		if scroll ~= old then
			applyScroll()
			if dd.rehover then dd.rehover() end
		end
	end
	local function edgeCheck(py)
		if maxScroll() <= 0 then edgeDir = 0 return end
		local d, over = 0, 0
		if py < 18 then d, over = -1, 18 - py elseif py > visH - 18 then d, over = 1, py - (visH - 18) end
		if d ~= 0 and d == (up and 1 or -1) then
			local past = (d == -1 and py < -50) or (d == 1 and py > visH + 50)
			if (py < 0 or py > visH) and not past then d = 0 end
		end
		if d ~= edgeDir then edgeDir = d; edgeT0 = os.clock() end
		edgeSp = math.min(900, 120 + over * 8)
	end
	local function localPos(pos)
		local sc = root.AbsoluteSize.X / hw
		return (pos.X - root.AbsolutePosition.X) / sc, (pos.Y - (root.AbsolutePosition.Y + listTop() * sc)) / sc
	end

	local HOLD = 1.0
	local function newPainter()
		local pt = { armed = false, val = nil, done = {} }
		function pt.arm()
			pt.armed = true
			tw(arrow, 0.12, { TextSize = 16 })
			task.delay(0.2, function() tw(arrow, 0.2, { TextSize = 10 }) end)
		end
		function pt.feed(i)
			if (not pt.armed) or i < 1 or pt.done[i] then return end
			pt.done[i] = true
			if pt.val == nil then pt.val = not chosen[i] end
			if (chosen[i] == true) ~= pt.val then
				chosen[i] = pt.val or nil
				updateBoxes()
				styleHeader()
				if onPick then onPick(chosenArray(), items) end
				changed()
			end
		end
		return pt
	end

	list.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if ddLock and ddLock ~= dd then return end
		if not claim(input) then return end
		ddLock = dd
		local p0 = v2(input.Position)
		local scroll0 = scroll
		local hov = idxAt(input.Position)
		local scrolling, moved, down = false, false, true
		local lastY, lastT, vel = p0.Y, os.clock(), 0
		local lastPos = input.Position
		local pt = multi and newPainter() or nil
		scrollV, wt = 0, nil
		touching = true
		hoverTo(hov)
		if pt then
			task.delay(HOLD, function()
				if down and (not scrolling) and not moved then
					pt.arm()
					pt.feed(hov)
					dd.rehover = function()
						local j, py = idxAt(lastPos)
						if j ~= hov then hov = j; hoverTo(j) end
						pt.feed(j)
						edgeCheck(py)
					end
				end
			end)
		end
		track(input, function(pos)
			lastPos = pos
			local pv = v2(pos)
			local armed = pt and pt.armed
			if (not armed) and (pv - p0).Magnitude > 8 then moved = true end
			if armed then
				local j, py = idxAt(pos)
				if j ~= hov then hov = j; hoverTo(j) end
				pt.feed(j)
				edgeCheck(py)
				return
			end
			if (not scrolling) and maxScroll() > 0 and math.abs(pv.Y - p0.Y) > 8 then
				scrolling = true
				hov = -1
				hoverTo(-1)
			end
			if scrolling then
				local sc = root.AbsoluteSize.X / hw
				scroll = math.clamp(scroll0 - (pv.Y - p0.Y) / sc, 0, maxScroll())
				applyScroll()
				local now = os.clock()
				if now > lastT then
					vel = vel * 0.6 + ((lastY - pv.Y) / sc / (now - lastT)) * 0.4
					lastY, lastT = pv.Y, now
				end
			elseif moved and hov ~= -1 then
				hov = -1
				hoverTo(-1)
			end
		end, function(fpos)
			down = false
			ddLock = nil
			touching = false
			edgeDir, dd.rehover = 0, nil
			local px, py = localPos(fpos)
			local outX = px < -30 or px > hw + 30
			if pt and pt.armed then
				hoverTo(-1)
				return
			end
			if scrolling then
				scrollV = vel
			else
				local j = idxAt(fpos)
				if (not moved) and j >= 1 then choose(j) else hoverTo(-1) end
			end
		end)
	end)

	header.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if ddLock and ddLock ~= dd then return end
		if not claim(input) then return end
		local p0, far = v2(input.Position), false
		track(input, function(pos)
			if (v2(pos) - p0).Magnitude > 10 then far = true end
		end, function()
			if far then return end
			if openDD == dd then dd.close() else open() end
		end)
	end)

	function dd.get()
		if multi then return chosenArray() end
		return selIdx
	end
	function dd.set(v)
		if multi then
			chosen = {}
			for _, i in ipairs(type(v) == "table" and v or {}) do
				if type(i) == "number" and i >= 1 and i <= n then chosen[i] = true end
			end
			updateBoxes()
			styleHeader()
			if onPick then onPick(chosenArray(), items) end
		elseif type(v) == "number" and v >= 1 and v <= n then
			selIdx = v
			styleHeader()
			hoverTo(-1, true)
			if onPick then onPick(v, items[v]) end
		end
	end
	function dd.setItems(ni, ns)
		items = table.clone(ni)
		n = #items
		if multi then chosen = {} else selIdx = (n > 0) and math.clamp(ns or 1, 1, n) or 1 end
		build()
	end
	function dd.setGlow(i)
		glowIdx = i
		styleItems()
		styleHeader()
	end
	if opts.key then reg[opts.key] = { get = dd.get, set = dd.set } end
	return dd
end

local PAGE_W, PAGE_H = 732, 356
local order = { home = 0, mod = 1, tab = 1.5, set = 2 }
local pages = {}
local pagesHolder = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 76), Size = UDim2.fromOffset(PAGE_W, PAGE_H) }, content)
local function Page(id, visible)
	local p = new("CanvasGroup", {
		Name = id, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(PAGE_W, PAGE_H),
		GroupTransparency = visible and 0 or 1, Visible = visible,
	}, pagesHolder)
	pages[id] = p
	return p
end
local home, mod, tab, set = Page("home", true), Page("mod", false), Page("tab", false), Page("set", false)

local function Panel(parent, x, y, w, h, title)
	local p = glass(parent, x, y, w, h, 20)
	frost(p)
	label(p, title, 22, FONTB, 14, 12, w - 28, 28)
	return p
end
local function Row(panel, i, text)
	local r = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 54 + 52 * (i - 1)), Size = UDim2.fromOffset(332, 40) }, panel)
	label(r, text, 15, FONT, 0, 0, 112, 40)
	return r
end

local statLbl, statShort = {}, {}
do
	local function seq3(a, b, c)
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.6, b), NumberSequenceKeypoint.new(1, c) })
	end
	local hero = glass(home, 0, 0, PAGE_W, 122, 22)
	hero.ClipsDescendants = true
	local htint = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, ZIndex = 1 }, hero)
	corner(htint, 22)
	new("UIGradient", { Rotation = 15, Transparency = seq3(0.6, 0.92, 1) }, htint)
	new("TextLabel", {
		BackgroundTransparency = 1, Text = "DxZ", Font = FONTB, TextSize = 120, TextColor3 = Color3.fromRGB(255, 255, 255), TextTransparency = 0.88,
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 6), Size = UDim2.fromOffset(260, 130), Rotation = -6, ZIndex = 2,
	}, hero)

	local av = glass(hero, 20, 17, 88, 88, 99)
	av.ZIndex = 3
	local avs = av:FindFirstChildOfClass("UIStroke")
	if avs then
		avs.Thickness = 2.5
		avs.Transparency = 0
		new("UIGradient", { Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(140, 146, 162)) }, avs)
	end
	local img = new("ImageLabel", {
		BackgroundTransparency = 1, Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5), ZIndex = 4,
		Image = DEFAULT_AVATAR,
	}, av)
	corner(img, 99)

	local nm = new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(124, 16), Size = UDim2.fromOffset(470, 46),
		Text = DEFAULT_DISPLAYNAME, Font = FONTB, TextColor3 = TXT, TextScaled = true, ZIndex = 5,
		TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.88,
	}, hero)
	new("UITextSizeConstraint", { MaxTextSize = 36, MinTextSize = 16 }, nm)
	local sub = label(hero, "@" .. DEFAULT_USERNAME, 15, FONT, 124, 64, 470, 20)
	sub.TextColor3 = DIM
	sub.ZIndex = 5
	local tagF = new("Frame", { Position = UDim2.fromOffset(124, 90), Size = UDim2.fromOffset(150, 22), BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.8, BorderSizePixel = 0, ZIndex = 5 }, hero)
	corner(tagF, 99)
	new("UIStroke", { Thickness = 1, Transparency = 0.5, Color = Color3.fromRGB(255, 255, 255), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, tagF)
	new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "● DxZ HUB · AOTR", Font = FONT, TextSize = 12, TextColor3 = Color3.fromRGB(226, 229, 238), ZIndex = 6 }, tagF)

	local chips = {
		{ "Prestige", "PRESTIGE", Color3.fromRGB(255, 255, 255) },
		{ "Level", "LEVEL", Color3.fromRGB(226, 229, 238) },
		{ "Rank", "RANK", Color3.fromRGB(196, 201, 214) },
		{ "Gold", "GOLD", Color3.fromRGB(255, 255, 255) },
		{ "Gems", "GEMS", Color3.fromRGB(226, 229, 238) },
		{ "Missions Played", "MISSIONS", Color3.fromRGB(196, 201, 214) },
	}
	local cw = { 237, 237, 238 }
	for i, c in ipairs(chips) do
		local col, rowI = (i - 1) % 3, math.floor((i - 1) / 3)
		local x = 0
		for k = 1, col do x = x + cw[k] + 10 end
		local W = cw[col + 1]
		local chip = glass(home, x, 134 + rowI * 116, W, 106, 20)
		chip.ClipsDescendants = true
		local cst = chip:FindFirstChildOfClass("UIStroke")
		if cst then cst.Color = c[3]; cst.Transparency = 0.5 end
		local ct = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = c[3], BorderSizePixel = 0, ZIndex = 1 }, chip)
		corner(ct, 20)
		new("UIGradient", { Rotation = 35, Transparency = seq3(0.62, 0.93, 1) }, ct)
		new("TextLabel", {
			BackgroundTransparency = 1, Text = string.sub(c[2], 1, 1), Font = FONTB, TextSize = 110, TextColor3 = c[3], TextTransparency = 0.84,
			AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 4, 1, 28), Size = UDim2.fromOffset(110, 110), Rotation = -8, ZIndex = 2,
		}, chip)
		local bar = new("Frame", { Position = UDim2.fromOffset(16, 17), Size = UDim2.fromOffset(4, 16), BackgroundColor3 = c[3], BorderSizePixel = 0, ZIndex = 3 }, chip)
		corner(bar, 99)
		local cap = label(chip, c[2], 13, FONT, 28, 14, W - 44, 22)
		cap.TextColor3 = c[3]
		cap.ZIndex = 3
		local val = new("TextLabel", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 42), Size = UDim2.fromOffset(W - 32, 52),
			Text = "?", Font = FONTB, TextColor3 = TXT, TextScaled = true, ZIndex = 3, TextXAlignment = Enum.TextXAlignment.Left,
		}, chip)
		new("UITextSizeConstraint", { MaxTextSize = 34, MinTextSize = 14 }, val)
		statLbl[c[1]] = val
		statShort[c[1]] = c[2]
	end
end

local MODS = {
	{ id = "test", text = "TEST", sub = "Nút · Toggle · Slider · Dropdown · Input", col = Color3.fromRGB(255, 255, 255), key = "T" },
	{ id = "misc", text = "MISC", sub = "", col = Color3.fromRGB(196, 200, 210), key = "M", card = false },
}
local modToggles = {}
local modCards = {}
local tabTitle
local show
local openMod
local backTo = "mod"

local function refreshCards()
	for _, c in ipairs(modCards) do
		local on, total = 0, 0
		for _, o in ipairs(modToggles[c.m.id] or {}) do
			total = total + 1
			if o.Value == true then on = on + 1 end
		end
		c.chipF.Visible = total > 0
		c.chip.Text = "● " .. on .. "/" .. total
		c.chip.TextColor3 = (on > 0) and c.m.col or DIM
	end
end

local function ModCard(parent, m, x, y, w, h)
	local wide = w > 300
	local f, b = Button(parent, x, y, w, h, "", 1, 22, function() openMod(m.id) end)
	f.ClipsDescendants = true
	do
		local st0 = f:FindFirstChildOfClass("UIStroke")
		if st0 then st0.Color = m.col; st0.Transparency = 0.42 end
	end
	b.ZIndex = 10
	local tint = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = m.col, BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 1 }, f)
	corner(tint, 22)
	new("UIGradient", {
		Rotation = 35,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, wide and 0.6 or 0.76), NumberSequenceKeypoint.new(0.55, 0.9), NumberSequenceKeypoint.new(1, 1),
		}),
	}, tint)
	new("TextLabel", {
		BackgroundTransparency = 1, Text = m.key, Font = FONTB, TextSize = wide and 200 or 150, TextColor3 = m.col, TextTransparency = 0.82,
		AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 6, 1, 34),
		Size = UDim2.fromOffset(wide and 220 or 150, wide and 220 or 150), Rotation = -9, ZIndex = 2,
	}, f)
	local acc = new("Frame", { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(wide and 64 or 40, 5), BackgroundColor3 = m.col, BorderSizePixel = 0, ZIndex = 3 }, f)
	corner(acc, 99)
	local chipF = new("Frame", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 11), Size = UDim2.fromOffset(62, 22),
		BackgroundColor3 = Color3.fromRGB(8, 9, 12), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 3, Visible = false,
	}, f)
	corner(chipF, 99)
	local chip = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = FONT, TextSize = 12, TextColor3 = DIM, Text = "", ZIndex = 4 }, chipF)
	local tsz = wide and 28 or ((#m.text > 14) and 16 or 19)
	new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(16, h - 100), Size = UDim2.fromOffset(w - 32, 50),
		Text = m.text, Font = FONTB, TextSize = tsz, TextColor3 = TXT, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, ZIndex = 3,
	}, f)
	new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(16, h - 46), Size = UDim2.fromOffset(w - 32, 32),
		Text = m.sub, Font = FONT, TextSize = 12, TextColor3 = DIM, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3,
	}, f)
	modCards[#modCards + 1] = { m = m, chip = chip, chipF = chipF }
	return f
end

local MOD_BY_ID = {}
for _, m in ipairs(MODS) do MOD_BY_ID[m.id] = m end
do
	local layout = {
		{ "test", 0, 0, 360 },
	}
	for _, L in ipairs(layout) do ModCard(mod, MOD_BY_ID[L[1]], L[2], L[3], L[4], 172) end
	task.spawn(function()
		while gui.Parent do
			task.wait(0.6)
			if (pages.mod and pages.mod.Visible) or (pages.set and pages.set.Visible) then pcall(refreshCards) end
		end
	end)
end

local VIEW_Y, VIEW_H = 46, 310
local SEC_W, SEC_GAP, HDR, ROW_STEP = 360, 12, 46, 52
local COL_X = { 0, 372 }
local HOLD_SEC, CHARGE_T = 1.0, 1.1
local sections, colSecsBy, curMod = {}, {}, nil
local floatLayer = new("Frame", { Name = "float", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, gui)
local floatZ = 20

local viewport = new("Frame", { Name = "tabView", BackgroundTransparency = 1, ClipsDescendants = true, Active = true, Position = UDim2.fromOffset(0, VIEW_Y), Size = UDim2.fromOffset(PAGE_W, VIEW_H) }, tab)
local contentF = new("Frame", { Name = "tabContent", BackgroundTransparency = 1, Size = UDim2.fromOffset(PAGE_W, VIEW_H) }, viewport)
local sbar = new("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0, Visible = false, ZIndex = 30 }, viewport)
corner(sbar, 99)

local scrollY, scrollV, scrollWT, touching = 0, 0, nil, false
local contentH = VIEW_H
local layoutDirty, layoutSnap = true, true
local function maxScroll() return math.max(0, contentH - VIEW_H) end
local function applyScroll()
	scrollY = math.clamp(scrollY, 0, maxScroll())
	contentF.Position = UDim2.fromOffset(0, -math.floor(scrollY + 0.5))
	local ms = maxScroll()
	if ms > 0 then
		local th = math.max(24, VIEW_H * VIEW_H / contentH)
		sbar.Size = UDim2.fromOffset(3, th)
		sbar.Position = UDim2.fromOffset(PAGE_W - 5, (VIEW_H - th) * (scrollY / ms))
		sbar.Visible = true
	else
		sbar.Visible = false
	end
end

local function panGesture(input, opt)
	opt = opt or {}
	if not claim(input) then return end
	closeDD()
	local p0 = v2(input.Position)
	local scroll0 = scrollY
	local moved, scrolling, taken, down = false, false, nil, true
	local lastY, lastT, vel = p0.Y, os.clock(), 0
	scrollV, scrollWT = 0, nil
	touching = true
	if opt.holdTime and opt.onHold then
		task.delay(opt.holdTime, function()
			if down and (not moved) and not scrolling then taken = opt.onHold(p0) end
		end)
	end
	track(input, function(pos)
		if taken then
			if taken.move then taken.move(pos) end
			return
		end
		local pv = v2(pos)
		if (not moved) and (pv - p0).Magnitude > 8 then moved = true end
		if moved and (not scrolling) and maxScroll() > 0 then scrolling = true; scroll0 = scrollY; p0 = pv end
		if scrolling then
			local sc = shell.AbsoluteSize.X / BW
			scrollY = math.clamp(scroll0 - (pv.Y - p0.Y) / sc, 0, maxScroll())
			applyScroll()
			local now = os.clock()
			if now > lastT then
				vel = vel * 0.6 + ((lastY - pv.Y) / sc / (now - lastT)) * 0.4
				lastY, lastT = pv.Y, now
			end
		end
	end, function(fpos)
		down, touching = false, false
		if taken then
			if taken.finish then taken.finish(fpos) end
		elseif scrolling then
			scrollV = vel
		elseif not moved then
			if opt.onTap then opt.onTap(fpos) end
		end
	end)
end
viewport.InputBegan:Connect(function(input)
	if isPress(input) then panGesture(input) end
end)

local function setSize(s)
	local h = math.floor(s.h + 0.5)
	s.f.Size = UDim2.fromOffset(SEC_W, h)
	s.body.Size = UDim2.fromOffset(SEC_W, math.max(0, h - HDR))
end
local function fullH(s)
	local n = 0
	for _, r in ipairs(s.rows) do if not r.hidden then n = n + 1 end end
	if n == 0 then return HDR end
	return HDR + ROW_STEP * n + 8
end
local function layout()
	layoutDirty = false
	local ys = { 0, 0 }
	local colSecs = colSecsBy[curMod] or { {}, {} }
	for c = 1, 2 do
		for _, s in ipairs(colSecs[c]) do
			if not s.out then
				s.ty = ys[c]
				if s.py == nil or layoutSnap then s.py = s.ty end
				ys[c] = ys[c] + s.h + SEC_GAP
			end
		end
	end
	layoutSnap = false
	contentH = math.max(math.max(ys[1], ys[2]) - SEC_GAP + 10, VIEW_H)
	contentF.Size = UDim2.fromOffset(PAGE_W, contentH)
	applyScroll()
end

tabUpdate = function(dt)
	local now = os.clock()
	for _, s in ipairs(sections) do
		local a = s.hAnim
		if a then
			local t = math.min(1, (now - a.t0) / a.dur)
			s.h = a.from + (a.to - a.from) * (1 - (1 - t) ^ 5)
			setSize(s)
			layoutDirty = true
			if t >= 1 then s.hAnim = nil end
		end
	end
	if layoutDirty then layout() end
	local ms = maxScroll()
	if scrollWT then
		scrollY = scrollY + (scrollWT - scrollY) * math.min(1, dt * 14)
		if math.abs(scrollWT - scrollY) < 0.4 then scrollY = scrollWT; scrollWT = nil end
		applyScroll()
	elseif (not touching) and math.abs(scrollV) > 8 then
		scrollY = scrollY + scrollV * dt
		scrollV = scrollV * math.max(0, 1 - 5 * dt)
		if scrollY <= 0 or scrollY >= ms then scrollV = 0 end
		applyScroll()
	end
	for _, s in ipairs(sections) do
		if (not s.out) and s.ty and s.f.Parent == contentF then
			local d = s.ty - s.py
			if math.abs(d) < 0.3 then s.py = s.ty else s.py = s.py + d * math.min(1, dt * 14) end
			local y = math.floor(s.py + 0.5)
			if y ~= s.lastY then
				s.lastY = y
				s.f.Position = UDim2.fromOffset(COL_X[s.col], y)
			end
		end
	end
end
tabWheel = function(z)
	if maxScroll() <= 0 or (not pages.tab.Visible) or pages.tab.GroupTransparency > 0.5 then return end
	local m, ap, as = UIS:GetMouseLocation(), viewport.AbsolutePosition, viewport.AbsoluteSize
	if m.X < ap.X or m.X > ap.X + as.X or m.Y < ap.Y or m.Y > ap.Y + as.Y then return end
	scrollWT = math.clamp((scrollWT or scrollY) - z * ROW_STEP * 1.5, 0, maxScroll())
end

local function Section(id, title, col, modId)
	local s = { id = id, title = title, col = col, mod = modId, open = true, out = false, rows = {}, h = HDR, x = 0, y = 0, z = 1 }
	local f = glass(contentF, COL_X[col], 0, SEC_W, HDR, 20)
	frost(f)
	f.Visible = (modId == curMod)
	f.Name = "Sec_" .. id
	s.f = f
	s.scale = new("UIScale", { Scale = 1 }, f)
	local header = new("Frame", { Name = "hdr", BackgroundTransparency = 1, Size = UDim2.fromOffset(SEC_W, HDR), Active = true }, f)
	local accCol = (MOD_BY_ID[modId] and MOD_BY_ID[modId].col) or WHITE
	do
		local st0 = f:FindFirstChildOfClass("UIStroke")
		if st0 then st0.Color = accCol; st0.Transparency = 0.5 end
		local ab = new("Frame", { Position = UDim2.fromOffset(13, 14), Size = UDim2.fromOffset(4, 18), BackgroundColor3 = accCol, BorderSizePixel = 0 }, header)
		corner(ab, 99)
	end
	local tl = label(header, title, 22, FONTB, 26, 9, SEC_W - 90, 28)
	local sub = label(header, title, 13, FONT, 14, 9, SEC_W - 28, 28, Enum.TextXAlignment.Right)
	sub.TextColor3 = DIM
	sub.Visible = false
	local arrow = new("TextLabel", { BackgroundTransparency = 1, Text = "▼", TextSize = 12, Font = FONT, TextColor3 = accCol, Position = UDim2.fromOffset(SEC_W - 36, 0), Size = UDim2.fromOffset(20, HDR), Rotation = 180 }, header)
	local body = new("Frame", { Name = "body", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HDR), Size = UDim2.fromOffset(SEC_W, 0) }, f)
	s.body = body

	local ring = new("Frame", { Name = "ring", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Visible = false }, f)
	corner(ring, 20)
	local ringSt = new("UIStroke", { Thickness = 2, Transparency = 1, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)

	function s.raise(on) f.ZIndex = on and (s.z + 10) or s.z end

	function s.row(text, mode)
		local i = #s.rows + 1
		local vis = 0
		for _, rr in ipairs(s.rows) do if not rr.hidden then vis = vis + 1 end end
		local y = 8 + ROW_STEP * vis
		local r = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(332, 40) }, body)
		local lb
		if mode == "full" then
			lb = label(r, text, 13, FONT, 0, 0, 332, 40)
			lb.TextColor3 = DIM
		elseif mode == "toggle" then
			lb = label(r, text, 14, FONT, 0, 0, 252, 40)
		else
			lb = label(r, text, 14, FONT, 0, 0, 112, 40)
		end
		lb.TextWrapped = true
		s.rows[i] = { f = r, y = y }
		if s.open then
			s.hAnim = nil
			s.h = fullH(s)
			setSize(s)
			body.Visible = true
		end
		layoutDirty = true
		return r, lb, i
	end
	function s.button(text, label2, cb)
		local r = s.row(text)
		Button(r, 332 - 130, 2, 130, 36, label2, 15, 12, cb)
		return r
	end
	function s.dropdown(text, items, sel, opts, onPick)
		opts = opts or {}
		opts.view, opts.raise = viewport, s.raise
		return Dropdown(s.row(text), items, sel, onPick, opts)
	end
	function s.setRowHidden(i, hidden)
		local rr = s.rows[i]
		if not rr or (rr.hidden == hidden) then return end
		rr.hidden = hidden
		rr.f.Visible = not hidden
		local n = 0
		for _, r in ipairs(s.rows) do
			if not r.hidden then
				r.y = 8 + ROW_STEP * n
				n = n + 1
				if s.open then r.f.Position = UDim2.fromOffset(14, r.y) end
			end
		end
		if s.open then s.hAnim = nil; s.h = fullH(s); setSize(s) end
		layoutDirty = true
	end

	function s.setOpen(open, instant)
		s.open = open
		s.animId = (s.animId or 0) + 1
		local id2 = s.animId
		local target = open and fullH(s) or HDR
		if instant then
			s.hAnim, s.h = nil, target
			setSize(s)
			arrow.Rotation = open and 180 or 0
			body.Visible = open
			body.ClipsDescendants = false
			for _, r in ipairs(s.rows) do r.f.Position = UDim2.fromOffset(14, open and r.y or -ROW_STEP) end
			layoutDirty = true
			return
		end
		tw(arrow, 0.3, { Rotation = open and 180 or 0 })
		body.ClipsDescendants = true
		if open then
			if not body.Visible then
				for _, r in ipairs(s.rows) do r.f.Position = UDim2.fromOffset(14, -ROW_STEP) end
				body.Visible = true
			end
			for i, r in ipairs(s.rows) do
				task.delay((i - 1) * 0.05, function()
					if s.animId == id2 then tw(r.f, 0.36, { Position = UDim2.fromOffset(14, r.y) }) end
				end)
			end
			s.hAnim = { from = s.h, to = target, t0 = os.clock(), dur = 0.4 }
			task.delay(0.45 + 0.05 * #s.rows, function()
				if s.animId == id2 then body.ClipsDescendants = false end
			end)
		else
			for i, r in ipairs(s.rows) do
				task.delay((i - 1) * 0.04, function()
					if s.animId == id2 then tw(r.f, 0.3, { Position = UDim2.fromOffset(14, -ROW_STEP) }) end
				end)
			end
			s.hAnim = { from = s.h, to = target, t0 = os.clock(), dur = 0.36 }
			task.delay(0.45 + 0.04 * #s.rows, function()
				if s.animId == id2 and not s.open then body.Visible = false end
			end)
		end
	end

	local function look(out)
		tl.Text = out and "Khôi phục" or s.title
		sub.Visible = out
		arrow.Visible = not out
		f.Active = out
	end
	local function clampPlace(x, y)
		local v = vp()
		local w = SEC_W * s.scale.Scale
		x = math.clamp(x, 80 - w, v.X - 80)
		y = math.clamp(y, 0, v.Y - 40)
		s.x, s.y = x, y
		f.Position = UDim2.fromOffset(x, y)
	end
	local function localPosF() return f.AbsolutePosition - floatLayer.AbsolutePosition end
	function s.rescale()
		if s.out and math.abs(s.scale.Scale - curScale) > 0.001 then
			s.scale.Scale = curScale
			clampPlace(s.x, s.y)
		end
	end
	function s.detach(x, y)
		if s.endFx then s.endFx() end
		s.restoring = false
		s.out = true
		s.chargeId = (s.chargeId or 0) + 1
		f.Parent = floatLayer
		f.Visible = true
		s.scale.Scale = curScale
		floatZ = floatZ + 1
		s.z = floatZ
		f.ZIndex = s.z
		look(true)
		clampPlace(x, y)
		layoutDirty = true
	end
	function s.restore(instant)
		if not s.out then return end
		closeDD()
		s.out = false
		s.restoring = true
		s.restoreId = (s.restoreId or 0) + 1
		local rid = s.restoreId
		layout()
		local function alive() return s.restoring and s.restoreId == rid and not s.out end
		local function land()
			s.restoring = false
			if s.endFx then s.endFx() end
			s.z = 1
			f.ZIndex = 1
			s.scale.Scale = 1
			f.Parent = contentF
			f.Visible = (s.mod == curMod)
			look(false)
			s.py, s.lastY = s.ty, nil
			f.Position = UDim2.fromOffset(COL_X[col], math.floor(s.ty + 0.5))
			layoutDirty = true
		end
		if instant or not gui.Enabled then
			land()
			return
		end
		look(false)
		f.Active = true
		s.hAnim, s.h = nil, s.open and fullH(s) or HDR
		setSize(s)
		local hNow = s.h
		local c0 = localPosF() + f.AbsoluteSize / 2
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(c0.X, c0.Y)
		local cr = f:FindFirstChildOfClass("UICorner")
		local st = f:FindFirstChildOfClass("UIStroke")
		local grp = new("CanvasGroup", { BackgroundTransparency = 1, Size = UDim2.fromOffset(SEC_W, hNow), ZIndex = 2 }, f)
		header.Parent, body.Parent = grp, grp
		local dark = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 18, 24), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, f)
		local dcr = corner(dark, 20)
		s.endFx = function()
			s.endFx = nil
			header.Parent, body.Parent = f, f
			grp:Destroy()
			dark:Destroy()
			f.AnchorPoint = Vector2.new(0, 0)
			f.BackgroundTransparency = 0
			f.Visible = true
			cr.CornerRadius = UDim.new(0, 20)
			st.Transparency = 0.58
			setSize(s)
		end
		local function shrink(t, scale)
			local round = UDim.new(0, 95)
			tw(f, t, { Size = UDim2.fromOffset(SEC_W, SEC_W) })
			tw(s.scale, t, { Scale = scale })
			tw(cr, t, { CornerRadius = round })
			tw(dcr, t, { CornerRadius = round })
			tw(dark, 0.12, { BackgroundTransparency = 0.08 })
			tw(grp, 0.18, { GroupTransparency = 1 })
		end
		local function vanish(t)
			tw(dark, t, { BackgroundTransparency = 1 })
			tw(f, t, { BackgroundTransparency = 1 })
			tw(st, t, { Transparency = 1 })
		end

		if minimized and not expanding then
			tw(f, 0.45, { Position = UDim2.fromOffset(lcx, lcy) })
			shrink(0.45, LOGO / SEC_W)
			task.delay(0.28, function() if alive() then vanish(0.18) end end)
			task.delay(0.36, function()
				if alive() and logo.Visible then
					tw(logoScale, 0.1, { Scale = 1.15 })
					task.delay(0.1, function() tw(logoScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end)
				end
			end)
			task.delay(0.48, function()
				if not alive() then return end
				f.Visible = false
				land()
			end)
			return
		end
		local tabShown = (not minimized) and pages.tab.Visible and pages.tab.GroupTransparency < 0.5
		if not tabShown then
			shrink(0.35, 0.05)
			task.delay(0.18, function() if alive() then vanish(0.17) end end)
			task.delay(0.37, function() if alive() then land() end end)
			return
		end

		local fs = scrollWT or scrollY
		if s.ty < fs or s.ty + hNow > fs + VIEW_H then
			fs = math.clamp(s.ty - 8, 0, maxScroll())
			scrollWT = fs
		end
		local sf = shell.AbsoluteSize.X / BW
		local topLeft = viewport.AbsolutePosition - floatLayer.AbsolutePosition + Vector2.new(COL_X[col], s.ty - fs) * sf
		local ctr = topLeft + Vector2.new(SEC_W, hNow) * sf / 2
		tw(f, 0.45, { Position = UDim2.fromOffset(ctr.X, ctr.Y) })
		shrink(0.3, sf * 0.3)
		task.delay(0.28, function()
			if not alive() then return end
			tw(f, 0.4, { Size = UDim2.fromOffset(SEC_W, hNow) })
			tw(s.scale, 0.4, { Scale = sf })
			tw(cr, 0.4, { CornerRadius = UDim.new(0, 20) })
			tw(dcr, 0.4, { CornerRadius = UDim.new(0, 20) })
			tw(dark, 0.4, { BackgroundTransparency = 1 })
			tw(grp, 0.3, { GroupTransparency = 0 })
		end)
		task.delay(0.7, function() if alive() then land() end end)
	end

	local NS = 160
	local function buildDots()
		if s.dots then return end
		s.dots = {}
		for i = 1, NS do
			local d = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 1,
				BorderSizePixel = 0, Size = UDim2.fromOffset(6, 6), ZIndex = 10, Visible = false,
			}, f)
			corner(d, 99)
			s.dots[i] = d
		end
	end
	local function perimeterPoints(w, h, r, n)
		r = math.min(r, w / 2, h / 2)
		local pi, qa = math.pi, math.pi * r / 2
		local segs = {
			{ h / 2 - r, function(t) return 0, h / 2 - t end },
			{ qa, function(t) local a = pi + t / r; return r + r * math.cos(a), r + r * math.sin(a) end },
			{ w - 2 * r, function(t) return r + t, 0 end },
			{ qa, function(t) local a = 1.5 * pi + t / r; return w - r + r * math.cos(a), r + r * math.sin(a) end },
			{ h - 2 * r, function(t) return w, r + t end },
			{ qa, function(t) local a = t / r; return w - r + r * math.cos(a), h - r + r * math.sin(a) end },
			{ w - 2 * r, function(t) return w - r - t, h end },
			{ qa, function(t) local a = 0.5 * pi + t / r; return r + r * math.cos(a), h - r + r * math.sin(a) end },
			{ h / 2 - r, function(t) return 0, h - r - t end },
		}
		local P = 0
		for _, sg in ipairs(segs) do P = P + math.max(0, sg[1]) end
		local xs, ys = {}, {}
		for i = 1, n do
			local d, acc = (i - 0.5) / n * P, 0
			for k, sg in ipairs(segs) do
				local len = math.max(0, sg[1])
				if d <= acc + len or k == #segs then
					xs[i], ys[i] = sg[2](math.clamp(d - acc, 0, len))
					break
				end
				acc = acc + len
			end
		end
		return xs, ys, P
	end
	local function startCharge(p0)
		s.chargeId = (s.chargeId or 0) + 1
		local id2 = s.chargeId
		s.ringGen = (s.ringGen or 0) + 1
		local gen = s.ringGen
		buildDots()
		local xs, ys, P = perimeterPoints(SEC_W, math.floor(s.h + 0.5), 20, NS)
		for i, d in ipairs(s.dots) do
			d.Position = UDim2.fromOffset(xs[i], ys[i])
			d.BackgroundTransparency = 1
			d.Visible = true
		end
		ring.Visible = true
		ringSt.Transparency, ringSt.Thickness = 0.8, 2
		local armed, cancelled = false, false
		local last, grab, a0 = p0, nil, nil
		local t0, fadeT0, curP = os.clock(), nil, 0
		local conn
		local function paint(p, k)
			local tail = P * 0.17
			local headA, headB = p * P / 2, P / 2 + p * P / 2
			for i, d in ipairs(s.dots) do
				local pos = (i - 0.5) / NS * P
				local g = ((pos < P / 2) and headA or headB) - pos
				if g < 0 then
					d.BackgroundTransparency = 1
				else
					local b = 0.4 + 0.6 * math.clamp(1 - g / tail, 0, 1)
					b = b * k
					d.BackgroundTransparency = 1 - b
					local sz = 4 + 6 * b
					d.Size = UDim2.fromOffset(sz, sz)
				end
			end
		end
		local function arm()
			armed = true
			a0, grab = localPosF(), last
			s.detach(a0.X, a0.Y)
			ringSt.Transparency, ringSt.Thickness = 0.05, 6
			tw(ringSt, 0.3, { Thickness = 3, Transparency = 0.25 })
			tw(s.scale, 0.12, { Scale = curScale * 1.02 })
			task.delay(0.12, function() if s.out then tw(s.scale, 0.15, { Scale = curScale }) end end)
		end
		conn = RunService.RenderStepped:Connect(function()
			if s.ringGen ~= gen then conn:Disconnect() return end
			local now = os.clock()
			if not fadeT0 then
				curP = math.min(1, (now - t0) / CHARGE_T)
				paint(curP, 1)
				if curP >= 1 then
					if (not cancelled) and s.chargeId == id2 and not s.out then
						paint(1, 1)
						arm()
					end
					fadeT0 = now
				end
			else
				local u = (now - fadeT0) / 0.45
				if u >= 1 then
					for _, d in ipairs(s.dots) do d.Visible = false end
					conn:Disconnect()
					return
				end
				paint(curP, 1 - u)
			end
		end)
		return {
			move = function(pos)
				last = v2(pos)
				if armed then
					local d = last - grab
					clampPlace(a0.X + d.X, a0.Y + d.Y)
				end
			end,
			finish = function()
				if armed then
					changed()
				else
					cancelled = true
					s.chargeId = id2 + 1
					fadeT0 = fadeT0 or os.clock()
				end
				tw(ringSt, 0.35, { Transparency = 1 })
				task.delay(0.4, function() if s.ringGen == gen then ring.Visible = false end end)
			end,
		}
	end
	local function floatGesture(input)
		if not claim(input) then return end
		local p0, a0 = v2(input.Position), localPosF()
		local moved = false
		floatZ = floatZ + 1
		s.z = floatZ
		f.ZIndex = s.z
		track(input, function(pos)
			local d = v2(pos) - p0
			if (not moved) and d.Magnitude > 10 then moved = true end
			if moved then clampPlace(a0.X + d.X, a0.Y + d.Y) end
		end, function()
			if moved then changed() else s.restore(false); changed() end
		end)
	end
	header.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		if s.restoring then return end
		if s.out then
			closeDD()
			floatGesture(input)
		else
			panGesture(input, {
				holdTime = HOLD_SEC,
				onHold = startCharge,
				onTap = function() s.setOpen(not s.open, false); changed() end,
			})
		end
	end)

	reg["sec_" .. id] = {
		get = function()
			return { open = s.open, out = s.out, x = math.floor(s.x + 0.5), y = math.floor(s.y + 0.5) }
		end,
		set = function(v)
			if type(v) ~= "table" then return end
			if type(v.open) == "boolean" and v.open ~= s.open then s.setOpen(v.open, true) end
			if v.out == true then
				local x, y = tonumber(v.x) or 40, tonumber(v.y) or 80
				if s.out then clampPlace(x, y) else s.detach(x, y) end
			elseif v.out == false and s.out then
				s.restore(true)
			end
		end,
	}
	sections[#sections + 1] = s
	local cs = colSecsBy[modId]
	if not cs then cs = { {}, {} }; colSecsBy[modId] = cs end
	cs[col][#cs[col] + 1] = s
	setSize(s)
	return s
end

floatSync = function()
	for _, sec in ipairs(sections) do sec.rescale() end
end

do
	local _, back = Button(tab, 0, 0, 48, 36, "<", 20, 14, function() show(backTo) end)
	tabTitle = label(tab, "", 22, FONTB, 60, 0, 600, 36)
	local em = label(tab, "Mục này đang trống - chờ config mới.", 16, FONT, 14, 70, 700, 30)
	em.Name = "empty"
	em.TextColor3 = DIM
	em.Visible = false
end

openMod = function(id)
	local title = id
	for _, m in ipairs(MODS) do if m.id == id then title = m.text end end
	curMod = id
	backTo = (id == "misc") and "set" or "mod"
	closeDD()
	for _, sec in ipairs(sections) do
		if not sec.out then sec.f.Visible = (sec.mod == id) end
	end
	scrollY, scrollV, scrollWT = 0, 0, nil
	layoutSnap = true
	tabTitle.Text = title
	local emp = tab:FindFirstChild("empty")
	if emp then emp.Visible = (colSecsBy[id] == nil) end
	layout()
	show("tab")
end

local cfgRefresh = nil
local store = { auto = nil, names = {}, data = {}, extra = {} }
local CFG_FILE = "DxZHub_UI_configs.json"
local function saveStore()
	genv.DxZ_UI_Store = store
	return true, true
end

local function nextName()
	local i = 1
	while store.data["config" .. i] do i = i + 1 end
	return "config" .. i
end

do
	local left = Panel(set, 0, 0, 360, 356, "SETTING")
	local right = Panel(set, 372, 0, 360, 356, "CONFIG")
	new("TextLabel", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 54), Size = UDim2.fromOffset(332, 70),
		Text = "Kéo thanh mờ ở dưới cửa sổ để di chuyển.\nKéo viền / góc cửa sổ để phóng to, thu nhỏ.\nBấm X để thu vào logo, bấm logo để mở lại.",
		Font = FONT, TextSize = 13, TextColor3 = DIM, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	}, left)

	local openImport
	local cfgDD = Dropdown(Row(right, 1, "Config"), {}, 1, nil, { glow = true, minW = 200 })
	label(right, "Auto load", 14, FONT, 14, 214, 90, 24).TextColor3 = DIM
	local autoVal = label(right, "—", 15, FONT, 104, 214, 240, 24)

	local function refreshCfg(selName)
		local idx, glowI = 1, nil
		for i, nm in ipairs(store.names) do
			if nm == selName then idx = i end
			if nm == store.auto then glowI = i end
		end
		cfgDD.setItems(store.names, idx)
		cfgDD.setGlow(glowI)
		autoVal.Text = store.auto or "—"
		setGlow(autoVal, store.auto ~= nil, DIM)
	end
	cfgRefresh = refreshCfg
	local function curName() return store.names[cfgDD.get()] end
	local function newConfig()
		local nm = nextName()
		store.names[#store.names + 1] = nm
		store.data[nm] = snapshot()
		if saveStore() then rebase() end
		refreshCfg(nm)
		return nm
	end

	local saveF, saveB
	local dirtyOn, dirtyObjs = false, {}
	setDirtyFn = function(on)
		if on == dirtyOn then return end
		dirtyOn = on
		if on then
			local glow = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 0 }, saveF)
			corner(glow, 14)
			local st = new("UIStroke", { Thickness = 2.5, Color = WHITE, Transparency = 0.05, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, saveF)
			local info = TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			local t1 = TweenService:Create(glow, info, { BackgroundTransparency = 0.5 })
			local t2 = TweenService:Create(st, info, { Thickness = 4.5 })
			t1:Play(); t2:Play()
			dirtyObjs = { glow, st, t1, t2 }
			saveB.Text = "Save ●"
		else
			for _, o in ipairs(dirtyObjs) do
				if typeof(o) == "Instance" then o:Destroy() else o:Cancel() end
			end
			dirtyObjs = {}
			saveB.Text = "Save"
		end
	end
	dirtyCB = function() setDirtyFn(ser(snapshot()) ~= baseSig) end
	saveF, saveB = Button(right, 14, 108, 104, 38, "Save", 16, 14, function()
		local nm = curName()
		if not nm then return end
		local snap = snapshot()
		store.data[nm] = snap
		local ok, memOnly = saveStore()
		if ok then
			baseSig = ser(snap)
			setDirtyFn(false)
			notify((memOnly and "Saved (tạm): " or "Saved: ") .. nm)
		else
			setDirtyFn(true)
			notify("Lưu thất bại - chưa lưu")
		end
	end)
	Button(right, 128, 108, 104, 38, "Load", 16, 14, function()
		local nm = curName()
		if not nm then return end
		applyCfg(store.data[nm])
		rebase()
		notify("Loaded: " .. nm)
	end)
	Button(right, 242, 108, 104, 38, "Auto Load", 16, 14, function()
		local nm = curName()
		if not nm then return end
		if store.auto == nm then
			store.auto = nil
			notify("Auto load: off")
		else
			store.auto = nm
			notify("Auto load: " .. nm)
		end
		saveStore()
		refreshCfg(nm)
	end)
	Button(right, 14, 158, 218, 38, "+ New config", 16, 14, function()
		notify("Created: " .. newConfig())
	end)
	Button(right, 242, 158, 104, 38, "Delete", 16, 14, function()
		local nm = curName()
		if not nm then return end
		for i, v in ipairs(store.names) do
			if v == nm then table.remove(store.names, i) break end
		end
		store.data[nm] = nil
		if store.auto == nm then store.auto = nil end
		if #store.names == 0 then
			newConfig()
		else
			saveStore()
			refreshCfg(store.names[1])
		end
		notify("Deleted: " .. nm)
	end)

	Button(right, 14, 252, 160, 38, "Import", 16, 14, function() openImport() end)
	Button(right, 186, 252, 160, 38, "Export", 16, 14, function()
		local nm = curName()
		if not nm then return end
		local copy = setclipboard or toclipboard or set_clipboard or (Clipboard and Clipboard.set)
		if not copy then notify("Máy không hỗ trợ clipboard") return end
		local ok = pcall(function()
			copy(HttpService:JSONEncode({ name = nm, data = store.data[nm] }))
		end)
		notify(ok and ("Đã copy: " .. nm) or "Export thất bại")
	end)

	local box = Panel(set, 0, 0, 732, 356, "IMPORT CONFIG")
	box.Visible = false
	local function input(x, y, w, h, hint, multi)
		local holder = glass(box, x, y, w, h, 14)
		return new("TextBox", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 8), Size = UDim2.fromOffset(w - 24, h - 16),
			Text = "", PlaceholderText = hint, PlaceholderColor3 = DIM, TextColor3 = TXT, Font = FONT, TextSize = 14,
			ClearTextOnFocus = false, MultiLine = multi, TextWrapped = multi, ClipsDescendants = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = multi and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
		}, holder)
	end
	local codeBox = input(14, 52, 704, 236, "Dán config vào đây...", true)
	local nameBox = input(14, 302, 454, 40, "Tên config", false)
	local function showImport(on)
		closeDD()
		if not on then codeBox:ReleaseFocus(); nameBox:ReleaseFocus() end
		left.Visible, right.Visible, box.Visible = not on, not on, on
	end
	openImport = function()
		codeBox.Text, nameBox.Text = "", ""
		showImport(true)
	end
	local function trim(str) return (str:gsub("^%s+", ""):gsub("%s+$", "")) end
	Button(box, 478, 302, 100, 40, "Huỷ", 16, 14, function() showImport(false) end)
	Button(box, 588, 302, 130, 40, "Xác nhận", 16, 14, function()
		local ok, t = pcall(function() return HttpService:JSONDecode(trim(codeBox.Text)) end)
		if not ok or type(t) ~= "table" then notify("Config không hợp lệ") return end
		local src = type(t.data) == "table" and t.data or t
		local data, count = {}, 0
		for k, v in pairs(src) do
			local r = reg[k]
			if r and type(v) == type(r.get()) then data[k] = v; count = count + 1 end
		end
		if count == 0 then notify("Config không hợp lệ") return end
		local base = trim(nameBox.Text)
		if base == "" then base = (type(t.name) == "string" and t.name ~= "") and t.name or nextName() end
		local nm, i = base, 2
		while store.data[nm] do nm = base .. " (" .. i .. ")"; i = i + 1 end
		store.names[#store.names + 1] = nm
		store.data[nm] = data
		local saved, memOnly = saveStore()
		applyCfg(data)
		rebase()
		refreshCfg(nm)
		showImport(false)
		notify(((saved and not memOnly) and "Đã import: " or "Đã import (tạm): ") .. nm)
	end)

	if #store.names == 0 then
		newConfig()
	else
		refreshCfg(store.auto or store.names[1])
	end
end

local bar = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(732, 62), Active = true }, content)
local navDefs = {
	{ id = "home", text = "DxZ HUB", x = 0, w = 365, size = 24, col = Color3.fromRGB(255, 255, 255) },
	{ id = "mod", text = "Module", x = 375, w = 173, size = 19, col = Color3.fromRGB(226, 229, 238) },
	{ id = "set", text = "Setting\nconfig", x = 558, w = 174, size = 14, col = Color3.fromRGB(196, 201, 214) },
}
local navs = {}
for i, d in ipairs(navDefs) do
	local f = glass(bar, d.x, 0, d.w, 62, 18)
	frost(f)
	f.ZIndex = 1
	d.lbl = new("TextLabel", {
		BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = d.text, TextSize = d.size, Font = FONTB, TextColor3 = TXT, ZIndex = 2,
	}, f)
	local nb = new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -5), Size = UDim2.fromOffset(30, 3), BackgroundColor3 = d.col, BorderSizePixel = 0, ZIndex = 2 }, f)
	corner(nb, 99)
	navs[i] = d
end
local navPillF, navPillSt = makePill(bar, 4)
do local g = navPillF:FindFirstChildOfClass("UIGradient"); if g then g.Transparency = seq2(0.76, 0.93) end end
local navPill = Pill.new(navPillF, false, { base = -4, thick = 70, stroke = navPillSt })
local function navFor(id)
	if id == "tab" then id = backTo end
	return navs[math.floor(order[id]) + 1]
end
local function pillTo(d, snap) navPill:to(d.x, d.x + d.w, snap) end
local cur = "home"
pillTo(navFor(cur), true)
local function navLook(id, snap)
	local on = navFor(id)
	for _, d in ipairs(navs) do
		local c = (d == on) and WHITE or Color3.fromRGB(138, 141, 151)
		if snap then d.lbl.TextColor3 = c else tw(d.lbl, 0.3, { TextColor3 = c }) end
	end
end
navLook(cur, true)

local TI = TweenInfo.new(0.45, QUINT, Enum.EasingDirection.Out)
show = function(id)
	if id == cur then return end
	closeDD()
	local o, n = pages[cur], pages[id]
	local oldId = cur
	local d = order[id] > order[cur] and 1 or -1
	uiWind.v = uiWind.v + d * 9
	TweenService:Create(o, TI, { Position = UDim2.fromOffset(-d * 46, 0), GroupTransparency = 1 }):Play()
	task.delay(0.45, function() if cur ~= oldId then o.Visible = false end end)
	n.Position = UDim2.fromOffset(d * 46, 0)
	n.GroupTransparency = 1
	n.Visible = true
	TweenService:Create(n, TI, { Position = UDim2.fromOffset(0, 0), GroupTransparency = 0 }):Play()
	cur = id
	pillTo(navFor(id))
	navLook(id)
	if id == "mod" or id == "set" then pcall(refreshCards) end
end

local function navAt(pos)
	local sc = bar.AbsoluteSize.X / 732
	local ap, as = bar.AbsolutePosition, bar.AbsoluteSize
	if pos.X < ap.X - 20 * sc or pos.X > ap.X + as.X + 20 * sc or pos.Y < ap.Y - 24 * sc or pos.Y > ap.Y + as.Y + 24 * sc then
		return nil
	end
	local x = (pos.X - ap.X) / sc
	local best, bd = navs[1], math.huge
	for _, d in ipairs(navs) do
		local dist = (x >= d.x and x <= d.x + d.w) and 0 or math.min(math.abs(x - d.x), math.abs(x - (d.x + d.w)))
		if dist < bd then bd = dist; best = d end
	end
	return best
end
bar.InputBegan:Connect(function(input)
	if not isPress(input) then return end
	if not claim(input) then return end
	closeDD()
	local hov
	local startX = input.Position.X
	local function move(pos)
		uiWind.pull = math.clamp((pos.X - startX) / 160, -1, 1)
		local b = navAt(pos)
		if b ~= hov then hov = b; pillTo(b or navFor(cur)) end
	end
	move(input.Position)
	track(input, move, function()
		uiWind.pull = 0
		if hov then show(hov.id) else pillTo(navFor(cur)) end
	end)
end)

uiWind.statLbl = statLbl
local API = { gui = gui, reg = reg, ignore = ignoreSet, Section = Section, Toggle = Toggle, Slider = Slider, Input = Input, notify = notify, destroy = destroy }
API.regModToggle = function(modId, o)
	if not modId then return end
	local l = modToggles[modId]
	if not l then l = {}; modToggles[modId] = l end
	l[#l + 1] = o
end
API.setStat = function(key, text)
	local l = statLbl[key]
	if not l then return end
	local v = tostring(text == nil and "?" or text)
	v = v:match(":%s*(.*)$") or v
	l.Text = v
end
API.isOpen = function() return gui.Enabled and not minimized end
API.introBusy = function() return not introDone end
API.startIntro = function() if uiWind.startIntro then uiWind.startIntro() end end
API.toggle = function()
	if not gui.Enabled then gui.Enabled = true return end
	if minimized then expand() else collapse() end
end
API.autoLoad = function()
	if store.auto and store.data[store.auto] then
		applyCfg(store.data[store.auto])
		notify("Auto loaded: " .. store.auto)
	end
	rebase()
end
API.applyData = function(t)
	applyCfg(t)
	rebase()
	return true
end
API.saveNamed = function(name)
	local snap = snapshot()
	store.extra[name] = snap
	local ok = saveStore()
	return ok
end
API.loadNamed = function(name)
	local d = store.extra[name] or store.data[name]
	if type(d) ~= "table" then return false, "chưa có config " .. tostring(name) end
	applyCfg(d)
	rebase()
	return true
end
rebase()
return API

	end)()
Mode.slice()
	local UI = DxUI
	Library = { Options = {}, Toggles = {}, Unloaded = false, ScreenGui = UI.gui, GUI = UI.gui, _unl = {} }
	setmetatable(Library, { __index = function(_, k) if k == "Toggled" then return UI.isOpen() end if k == "IntroBusy" then return UI.introBusy() end if k == "StartIntro" then return UI.startIntro end end })
	local Options, Toggles = Library.Options, Library.Toggles

	function Library:Notify(o)
		local t = type(o) == "table" and o or { Description = tostring(o) }
		local txt = tostring(t.Title or "")
		if t.Description ~= nil then txt = (txt ~= "" and (txt .. ": ") or "") .. tostring(t.Description) end
		pcall(UI.notify, txt, tonumber(t.Time))
	end
Mode.slice()
	function Library:OnUnload(f) self._unl[#self._unl + 1] = f end
	function Library:Unload()
		if self.Unloaded then return end
		self.Unloaded = true
		for _, f in ipairs(self._unl) do pcall(f) end
		pcall(UI.destroy)
	end
	function Library:Toggle() pcall(UI.toggle) end

	local function fire(o)
		for _, f in ipairs(o._cbs) do pcall(f, o.Value) end
	end
Mode.slice()
	local function newObj(kind, idx, info)
		local o = { Type = kind, Idx = idx, Text = info and info.Text, Visible = true, _cbs = {} }
		if info and type(info.Callback) == "function" then o._cbs[1] = info.Callback end
		function o:OnChanged(f) self._cbs[#self._cbs + 1] = f return self end
		function o:SetVisible(v)
			self.Visible = v and true or false
			if self._sec and self._rowI then self._sec.setRowHidden(self._rowI, not self.Visible) end
		end
		function o:SetDisabled() end
		function o:SetText(t)
			self.Text = tostring(t)
			if self._lb then self._lb.Text = self.Text end
		end
		function o:SetValues() end
		function o:SetMax() end
		function o:GetState() return false end
		o._commit = function(v)
			if o._mute then o.Value = v return end
			if type(v) ~= "table" and o.Value == v then return end
			o.Value = v
			fire(o)
		end
		return o
	end

Mode.slice()
	local function toggleCtl(g, idx, info)
		local o = newObj("Toggle", idx, info)
		if UI.regModToggle and g._tab then UI.regModToggle(g._tab._mod, o) end
		o.Value = (info.Default == true)
		o.Text = info.Text
		function o:SetValue(v)
			v = (v == true)
			if self._view then self._view.set(v) else self._commit(v) end
		end
		if g._sec then
			local row, _, i = g._sec.row(tostring(info.Text or idx), "toggle")
			UI.Toggle(row, o.Value, function(on) o._commit(on) end, idx)
			o._sec, o._rowI = g._sec, i
			o._view = { set = function(v) UI.reg[idx].set(v) end }
		end
		do local d = o.Value if type(d) == "table" then local c = {} for k2, v2 in pairs(d) do c[k2] = v2 end d = c end o._def = d end
		Toggles[idx] = o
		return o
	end

Mode.slice()
	local function sliderCtl(g, idx, info)
		local o = newObj("Slider", idx, info)
		local min, max = info.Min or 0, info.Max or 100
		local rnd = info.Rounding or 0
		local step = (rnd > 0) and (10 ^ -rnd) or 1
		o.Min, o.Max = min, max
		o.Value = math.clamp(info.Default or min, min, max)
		function o:SetValue(v)
			v = tonumber(v)
			if not v then return end
			v = math.clamp(v, self.Min, self.Max)
			if self._view then self._view.set(v) else self._commit(v) end
		end
		function o:SetMax(m)
			m = tonumber(m)
			if not m then return end
			self.Max = m
			if self._api then self._api.setMax(m) end
			if self.Value > m then self.Value = m fire(self) end
		end
		if g._sec then
			local row, _, i = g._sec.row(tostring(info.Text or idx))
			o._api = UI.Slider(row, min, math.max(max, min + step), step, o.Value, function(v) o._commit(v) end, idx)
			o._sec, o._rowI = g._sec, i
			o._view = { set = function(v) UI.reg[idx].set(v) end }
		end
		do local d = o.Value if type(d) == "table" then local c = {} for k2, v2 in pairs(d) do c[k2] = v2 end d = c end o._def = d end
		Options[idx] = o
		return o
	end

Mode.slice()
	local function dropdownCtl(g, idx, info)
		local o = newObj("Dropdown", idx, info)
		local multi = (info.Multi == true)
		local values = {}
		for i, v in ipairs(info.Values or {}) do values[i] = tostring(v) end
		o.Values = values
		local function toMap(v)
			local m = {}
			if type(v) == "table" then
				for k, x in pairs(v) do
					if type(k) == "number" then
						if type(x) == "string" then m[x] = true
						elseif type(x) == "number" and values[x] then m[values[x]] = true end
					elseif x then m[tostring(k)] = true end
				end
			end
			return m
		end
		local function toIdx(map)
			local a = {}
			for i, nm in ipairs(values) do if map[nm] then a[#a + 1] = i end end
			return a
		end
		local function idxOf(v)
			if type(v) == "number" then return values[v] and v or nil end
			for i, nm in ipairs(values) do if nm == v then return i end end
			return nil
		end
		if multi then o.Value = toMap(info.Default) else o.Value = values[idxOf(info.Default) or 1] end
		local viewItems = (#values > 0) and values or { "—" }
		function o:SetValue(v)
			if multi then
				local m = toMap(v)
				if self._view then self._view.set(toIdx(m)) else self._commit(m) end
			else
				local i = idxOf(v)
				if not i then return end
				if self._view then self._view.set(i) else self._commit(values[i]) end
			end
		end
		function o:SetValues(nv)
			local old = self.Value
			values = {}
			for i, v in ipairs(nv or {}) do values[i] = tostring(v) end
			self.Values = values
			self._mute = true
			if multi then
				local m = {}
				for k in pairs(old or {}) do if idxOf(k) then m[k] = true end end
				self.Value = m
				if self._dd then
					self._dd.setItems((#values > 0) and values or { "—" }, {})
					self._dd.set(toIdx(m))
				end
			else
				local i = idxOf(old) or 1
				self.Value = values[i]
				if self._dd then self._dd.setItems((#values > 0) and values or { "—" }, i) end
			end
			self._mute = false
		end
		if g._sec then
			local sel = multi and toIdx(o.Value) or (idxOf(o.Value) or 1)
			local dd = g._sec.dropdown(tostring(info.Text or idx), viewItems, sel, { multi = multi, key = idx }, function(a)
				if #values == 0 then return end
				if multi then o._commit(toMap(a)) else o._commit(values[a]) end
			end)
			o._dd = dd
			o._view = { set = function(v) UI.reg[idx].set(v) end }
			o._sec, o._rowI = g._sec, #g._sec.rows
		end
		do local d = o.Value if type(d) == "table" then local c = {} for k2, v2 in pairs(d) do c[k2] = v2 end d = c end o._def = d end
		Options[idx] = o
		return o
	end

Mode.slice()
	local function inputCtl(g, idx, info)
		local o = newObj("Input", idx, info)
		o.Value = tostring(info.Default or "")
		function o:SetValue(v)
			v = tostring(v or "")
			if self._view then self._view.set(v) else self._commit(v) end
		end
		if g._sec then
			local row, _, i = g._sec.row(tostring(info.Text or idx))
			local api = UI.Input(row, o.Value, info.Placeholder, idx, function(t) o._commit(t) end)
			o._sec, o._rowI = g._sec, i
			o._view = { set = function(v) api.set(v) o._commit(v) end }
		end
		do local d = o.Value if type(d) == "table" then local c = {} for k2, v2 in pairs(d) do c[k2] = v2 end d = c end o._def = d end
		Options[idx] = o
		return o
	end

Mode.slice()
	local function keyCtl(idx, info)
		local o = newObj("KeyPicker", idx, info)
		o.Value = tostring(info.Default or "None")
		function o:SetValue(v) self._commit(tostring(v)) end
		do local d = o.Value if type(d) == "table" then local c = {} for k2, v2 in pairs(d) do c[k2] = v2 end d = c end o._def = d end
		Options[idx] = o
		return o
	end

	local function labelCtl(g, a)
		local text = type(a) == "table" and a.Text or tostring(a)
		local o = newObj("Label", nil, { Text = text })
		o.Text = text
		if g._sec then
			local row, lb, i = g._sec.row(text, "full")
			o._lb, o._sec, o._rowI = lb, g._sec, i
		end
		function o:AddKeyPicker(idx, info) return keyCtl(idx, info or {}) end
		return o
	end

Mode.slice()
	local function buttonCtl(g, a, b)
		local info = type(a) == "table" and a or { Text = a, Func = b }
		local o = newObj("Button", nil, info)
		local fn = info.Func or info.Callback
		if g._sec then
			g._sec.button(tostring(info.Text or "Run"), "Run", function()
				if type(fn) == "function" then
					local ok, e = pcall(fn)
					if not ok then warn("[DxZHub] Button lỗi: " .. tostring(e)) end
				end
			end)
			o._sec, o._rowI = g._sec, #g._sec.rows
		end
		return o
	end

Mode.slice()
	local MODMAP = { flask = "test", house = "farm", play = "start", star = "kaitun", shield = "raid", waves = "wave", activity = "roll", shuffle = "roll", settings = "misc", crown = "pres" }
	local secCount = {}

	function Library:CreateWindow(_)
		local W = {}
		local function Group(tab, title, col)
			local g = { _tab = tab }
			if not tab._hidden then
				secCount[tab._mod] = (secCount[tab._mod] or 0) + 1
				g._sec = UI.Section(tab._mod .. "_" .. secCount[tab._mod], tostring(title), col, tab._mod)
			end
			function g:AddToggle(idx, info) return toggleCtl(self, idx, info or {}) end
			function g:AddSlider(idx, info) return sliderCtl(self, idx, info or {}) end
			function g:AddDropdown(idx, info) return dropdownCtl(self, idx, info or {}) end
			function g:AddInput(idx, info) return inputCtl(self, idx, info or {}) end
			function g:AddLabel(a) return labelCtl(self, a) end
			function g:AddButton(a, b) return buttonCtl(self, a, b) end
			function g:AddDivider() end
			function g:AddKeyPicker(idx, info) return keyCtl(idx, info or {}) end
			function g:SetVisible() end
			return g
		end
		function W:AddTab(name, icon)
			local tab = { _mod = MODMAP[icon] or "misc" }
			tab._hidden = false
			function tab:AddLeftGroupbox(title) return Group(tab, title, 1) end
			function tab:AddRightGroupbox(title) return Group(tab, title, 2) end
			return tab
		end
		function W:HomeStat(key, text)
			local o = newObj("Label", nil, { Text = text })
			o.Text = text or ""
			function o:SetText(t)
				self.Text = tostring(t)
				UI.setStat(key, self.Text)
			end
			return o
		end
		function W:HiddenLabel(text)
			local o = newObj("Label", nil, { Text = text })
			o.Text = text or ""
			return o
		end
		return W
	end

Mode.slice()
	ThemeManager = { SetLibrary = function() end, SetFolder = function() end, ApplyToTab = function() end, ApplyTheme = function() end }
	SaveManager = { Folder = "DxZHub" }
	function SaveManager:SetLibrary() end
	function SaveManager:IgnoreThemeSettings() end
	function SaveManager:SetIgnoreIndexes(list)
		for _, k in ipairs(list or {}) do UI.ignore[k] = true end
	end
	function SaveManager:SetFolder(f) self.Folder = f end
	function SaveManager:BuildConfigSection() end
	function SaveManager:Save(name) return UI.saveNamed(name) end
Mode.slice()
	function SaveManager:Load(name) return UI.loadNamed(name) end
	function SaveManager:ApplyData(t) return UI.applyData(t) end
	function SaveManager:LoadAutoloadConfig() UI.autoLoad() end

	print("[DxZHub] UI mới (DxZ UI) đã dựng xong")
end

local Options = Library.Options
local Toggles = Library.Toggles
Mode.Toggles = Toggles
Mode.Options = Options

local Window = Library:CreateWindow({
	Title = "DxZHub",
	Footer = "by duonnezVietNam",
	Center = true,
	AutoShow = true,
	Resizable = true,
	ShowCustomCursor = true,
})

do
	local code = "vi"
Mode.slice()
	Mode.langCode = code
	Mode.langNames = { vi = "Tiếng Việt", en = "English", ja = "日本語", th = "ไทย", fil = "Filipino (Philippines)" }
	local DICT = {
		vi = {
			["Auto Farm"] = "Tự động farm", ["Auto Retry"] = "Tự thử lại",
			["Auto Start"] = "Tự vào trận", ["Auto Modifier"] = "Tự chọn Modifier",
			["Tất cả Modifier"] = "Tất cả Modifier", ["Auto Raid"] = "Tự chạy Raid",
			["Colossal Raid Preset"] = "Cấu hình Colossal Raid", ["Titan ESP"] = "ESP Titan",
			["Distance Tags"] = "Hiện khoảng cách", ["Fix Lag"] = "Giảm lag",
			["Chạy nhanh"] = "Chạy nhanh", ["Nhảy cao"] = "Nhảy cao", ["Anti AFK"] = "Chống AFK",
			["Auto Slot"] = "Tự chọn Slot", ["Auto Lobby"] = "Tự về Lobby", ["Auto Roll"] = "Tự quay", ["Auto Save / Load"] = "Tự lưu / tải",
			["Auto Reload"] = "Tự thay kiếm", ["Auto Refill"] = "Tự nạp tại trạm",
            ["Auto Skip / Finish"] = "Tự bỏ qua / kết thúc", ["Auto Retry"] = "Tự thử lại",
            ["Auto Start"] = "Tự tạo và bắt đầu trận", ["Auto Modifier"] = "Tự chọn Modifier",
            ["Auto Raid"] = "Tự tạo Raid", ["Colossal Raid Preset"] = "Cấu hình Raid Colossal",
            ["Auto Chest"] = "Tự mở rương", ["Auto Execute"] = "Tự chạy lại sau teleport",
            ["Auto Farm"] = "Tự động farm", ["Auto Roll tộc"] = "Tự quay tộc",
            ["Auto Roll"] = "Tự quay tộc", ["Auto Save / Load"] = "Tự lưu / tải",
            ["Speed"] = "Chạy nhanh", ["Jump"] = "Nhảy cao", ["Auto Prestige"] = "Tự Prestige",
            ["Auto nâng gear"] = "Tự nâng gear", ["Auto Slot"] = "Tự chọn Slot",
            ["Auto Lobby"] = "Tự về Lobby", ["Auto Thunder"] = "Tự làm nhiệm vụ Thunder Spear", ["Kaitun"] = "Kaitun tự động",
			["Auto Hide UI"] = "Tự ẩn giao diện", ["Auto Execute"] = "Tự chạy lại sau teleport",
			["Auto Skip / Finish"] = "Tự bỏ qua / kết thúc", ["Thoát lobby sau khi chơi đủ trận"] = "Thoát lobby sau số trận đặt trước",
			["Đánh đủ thời gian mới kết thúc"] = "Đánh đủ thời gian mới kết thúc", ["Chống kẹt"] = "Chống kẹt",
			["Skill slot "] = "Kỹ năng ô ", ["Dừng ở Mythical"] = "Dừng khi có Mythical",
			["Roll dù đã có"] = "Vẫn quay dù đã sở hữu", ["Webhook Roll"] = "Webhook khi quay",
			["Auto Quests Thunder Spear"] = "Tự làm nhiệm vụ Thunder Spear",
			["Auto Skill"] = "Tự dùng kỹ năng", ["Auto Defend Eren"] = "Tự bảo vệ Eren",
			["Auto Colossal"] = "Tự xử lý Colossal", ["Auto mở rương"] = "Tự mở rương",
			["Auto nâng gear"] = "Tự nâng gear", ["Gửi webhook mỗi màn"] = "Gửi webhook mỗi màn",
			["Ẩn tên"] = "Ẩn tên", ["Ping khi ra đồ"] = "Ping khi nhận đồ",
			["Tự ẩn UI khi chạy xong"] = "Tự ẩn UI khi chạy xong",
		},
		en = {
			["Raid / Skill"] = "Raid / Skill",
			["Thống kê / Webhook"] = "Stats / Webhook",
			["Setting / Config"] = "Settings / Config",
			["Vũ khí"] = "Weapon",
			["Kiểu farm"] = "Farm style",
			["Cao hơn đầu titan (stud)"] = "Height above titan head (studs)",
			["Tốc độ bay"] = "Fly speed",
			["Auto Refill"] = "Auto Refill",
			["Auto Reload"] = "Auto Reload",
			["Auto Retry"] = "Auto Retry",
			["Auto Skip / Finish"] = "Auto Skip / Finish",
			["Thoát lobby sau khi chơi đủ trận"] = "Back to lobby after N matches",
			["Số trận"] = "Matches",
			["Đánh đủ thời gian mới kết thúc"] = "Fight a minimum time before finishing",
			["Thời gian tối thiểu (giây)"] = "Minimum time (s)",
			["Chống kẹt"] = "Anti-stuck",
			["Chống kẹt sau (giây)"] = "Anti-stuck after (s)",
			["Tiện ích"] = "Utilities",
			["Join Discord"] = "Join Discord",
			["Check Shadow Ban"] = "Check Shadow Ban",
			["Return Lobby"] = "Return Lobby",
			["Auto nâng gear"] = "Auto upgrade gear",
			["Auto Execute"] = "Auto Execute",
			["Auto Quests Thunder Spear"] = "Auto Quests Thunder Spear",
			["Đã copy link Discord"] = "Discord link copied",
			["Bị shadow ban ✅"] = "Shadow banned ✅",
			["Không shadow ban ❌"] = "Not shadow banned ❌",
			["Auto Skill"] = "Auto Skill",
			["Skill slot "] = "Skill slot ",
			["loại buff"] = "buff type",
			["Buff tại chỗ"] = "Buff in place",
			["Buff diện rộng"] = "Area buff",
			["Rương / Colossal / Eren"] = "Chests / Colossal / Eren",
			["Auto mở rương"] = "Auto open chests",
			["Chọn rương"] = "Chest types",
			["Auto Colossal"] = "Auto Colossal",
			["Auto Defend Eren"] = "Auto Defend Eren",
			["Thống kê"] = "Stats",
			["Tài khoản"] = "Account",
			["Vàng"] = "Gold",
			["Gem"] = "Gems",
			["Perk Mythical"] = "Mythical perks",
			["Số mission đã chơi"] = "Missions played",
			["Dump dữ liệu tài khoản (copy)"] = "Dump account data (copy)",
			["Gửi webhook mỗi màn"] = "Send webhook each match",
			["Ẩn tên"] = "Hide name",
			["Ping khi ra đồ"] = "Ping on drops",
			["Loại đồ cần ping"] = "Items to ping",
			["Link webhook Discord"] = "Discord webhook link",
			["Gửi thử"] = "Send test",
			["Chung"] = "General",
			["Ngôn ngữ"] = "Language",
			["Tự ẩn UI khi chạy xong"] = "Auto hide UI after load",
			["Hiển thị"] = "Display",
			["Thiết lập Raid"] = "Raid setup",
			["Cần Prestige ≥ 1 và Rank ≥ A- mới bật được"] = "Requires Prestige ≥ 1 and Rank ≥ A-",
			["Không reload được - hãy chạy lại script"] = "Could not reload - re-run the script",
			["Auto Farm"] = "Auto Farm", ["Auto Start"] = "Auto Start", ["Auto Modifier"] = "Auto Modifier",
			["Tất cả Modifier"] = "All Modifiers", ["Auto Raid"] = "Auto Raid", ["Colossal Raid Preset"] = "Colossal Raid Preset",
			["Titan ESP"] = "Titan ESP", ["Distance Tags"] = "Distance Tags", ["Fix Lag"] = "Fix Lag",
			["Chạy nhanh"] = "Speed", ["Nhảy cao"] = "High Jump", ["Anti AFK"] = "Anti-AFK",
			["Auto Slot"] = "Auto Slot", ["Auto Lobby"] = "Auto Lobby", ["Auto Roll"] = "Auto Roll", ["Auto Save / Load"] = "Auto Save / Load",
			["Auto Hide UI"] = "Auto Hide UI",

			["Dừng ở Mythical"] = "Stop at Mythical", ["Roll dù đã có"] = "Roll even if owned", ["Webhook Roll"] = "Roll Webhook",
            ["Auto Roll tộc"] = "Auto Family Roll", ["Auto Chest"] = "Auto Open Chests",
            ["Auto Prestige"] = "Auto Prestige", ["Auto Lobby"] = "Auto Lobby",
            ["Auto Slot"] = "Auto Slot", ["Auto Raid"] = "Auto Raid",
            ["Auto Farm"] = "Auto Farm", ["Auto Start"] = "Auto Start",
            ["Auto Modifier"] = "Auto Modifier", ["Auto Retry"] = "Auto Retry",
            ["Auto Farm"] = "Auto Farm", ["Auto Roll"] = "Auto Family Roll",
            ["Speed"] = "Speed", ["Jump"] = "Jump", ["Anti AFK"] = "Anti-AFK",
            ["AutoDefendEren"] = "Auto Defend Eren", ["Kaitun"] = "Kaitun",

		},
		ja = {
			["Raid / Skill"] = "レイド / スキル",
			["Thống kê / Webhook"] = "統計 / Webhook",
			["Setting / Config"] = "設定 / コンフィグ",
			["Vũ khí"] = "武器",
			["Kiểu farm"] = "ファームスタイル",
			["Cao hơn đầu titan (stud)"] = "タイタンの頭上の高さ",
			["Tốc độ bay"] = "飛行速度",
			["Auto Refill"] = "自動補給",
			["Auto Retry"] = "自動リトライ",
			["Auto Skip / Finish"] = "自動スキップ / 終了",
			["Thoát lobby sau khi chơi đủ trận"] = "規定試合数でロビーへ",
			["Số trận"] = "試合数",
			["Đánh đủ thời gian mới kết thúc"] = "最低戦闘時間まで終了しない",
			["Thời gian tối thiểu (giây)"] = "最低時間(秒)",
			["Chống kẹt"] = "スタック防止",
			["Chống kẹt sau (giây)"] = "スタック防止まで(秒)",
			["Tiện ích"] = "ユーティリティ",
			["Join Discord"] = "Discordに参加",
			["Check Shadow Ban"] = "シャドウBANチェック",
			["Return Lobby"] = "ロビーへ戻る",
			["Auto nâng gear"] = "装備の自動強化",
			["Auto Execute"] = "自動実行",
			["Auto Quests Thunder Spear"] = "サンダースピア自動クエスト",
			["Đã copy link Discord"] = "Discordリンクをコピーしました",
			["Bị shadow ban ✅"] = "シャドウBANされています ✅",
			["Không shadow ban ❌"] = "シャドウBANなし ❌",
			["Auto Skill"] = "自動スキル",
			["Skill slot "] = "スキル枠 ",
			["loại buff"] = "バフの種類",
			["Buff tại chỗ"] = "その場でバフ",
			["Buff diện rộng"] = "範囲バフ",
			["Rương / Colossal / Eren"] = "宝箱 / コロッサル / エレン",
			["Auto mở rương"] = "宝箱の自動オープン",
			["Chọn rương"] = "宝箱の種類",
			["Auto Colossal"] = "コロッサル自動",
			["Auto Defend Eren"] = "エレン自動防衛",
			["Thống kê"] = "統計",
			["Tài khoản"] = "アカウント",
			["Vàng"] = "ゴールド",
			["Gem"] = "ジェム",
			["Perk Mythical"] = "ミシカルパーク",
			["Số mission đã chơi"] = "プレイ済みミッション",
			["Dump dữ liệu tài khoản (copy)"] = "アカウントデータをコピー",
			["Gửi webhook mỗi màn"] = "毎試合Webhook送信",
			["Ẩn tên"] = "名前を隠す",
			["Ping khi ra đồ"] = "ドロップ時にメンション",
			["Loại đồ cần ping"] = "メンション対象アイテム",
			["Link webhook Discord"] = "DiscordのWebhookリンク",
			["Gửi thử"] = "テスト送信",
			["Chung"] = "全般",
			["Ngôn ngữ"] = "言語",
			["Tự ẩn UI khi chạy xong"] = "起動後にUIを自動で隠す",
			["Hiển thị"] = "表示",
			["Thiết lập Raid"] = "レイド設定",
			["Cần Prestige ≥ 1 và Rank ≥ A- mới bật được"] = "プレステージ1以上かつランクA-以上が必要",
			["Không reload được - hãy chạy lại script"] = "再読み込みできません。スクリプトを再実行してください",
			["Auto Reload"] = "自動で剣を交換", ["Auto Farm"] = "自動ファーム", ["Auto Start"] = "自動開始",
			["Auto Modifier"] = "モディファイア自動選択", ["Tất cả Modifier"] = "すべてのモディファイア",
			["Auto Raid"] = "自動レイド", ["Colossal Raid Preset"] = "コロッサルレイド設定",
			["Titan ESP"] = "タイタンESP", ["Distance Tags"] = "距離表示", ["Fix Lag"] = "ラグ軽減",
			["Chạy nhanh"] = "高速移動", ["Nhảy cao"] = "ハイジャンプ", ["Anti AFK"] = "AFK防止",
			["Auto Slot"] = "スロット自動選択", ["Auto Lobby"] = "ロビーへ自動移動", ["Auto Roll"] = "自動ロール", ["Auto Save / Load"] = "自動保存 / 読み込み",
			["Auto Hide UI"] = "UIを自動で隠す",

			["Dừng ở Mythical"] = "Mythicalで停止", ["Roll dù đã có"] = "所持済みでもロール", ["Webhook Roll"] = "ロールWebhook",
            ["Auto Roll tộc"] = "種族自動ロール", ["Auto Roll"] = "種族自動ロール",
            ["Auto Chest"] = "宝箱自動オープン", ["Auto Prestige"] = "自動プレステージ",
            ["Auto Raid"] = "自動レイド", ["Auto Start"] = "自動開始",
            ["Auto Modifier"] = "モディファイア自動選択", ["Auto Retry"] = "自動リトライ",
            ["Auto Farm"] = "自動ファーム", ["Auto Execute"] = "自動実行",
            ["Auto Thunder"] = "Thunder Spear自動クエスト", ["Kaitun"] = "Kaitun自動周回",

		},
		th = {
			["Raid / Skill"] = "เรด / สกิล",
			["Thống kê / Webhook"] = "สถิติ / Webhook",
			["Setting / Config"] = "ตั้งค่า / คอนฟิก",
			["Vũ khí"] = "อาวุธ",
			["Kiểu farm"] = "รูปแบบฟาร์ม",
			["Cao hơn đầu titan (stud)"] = "ความสูงเหนือหัวไททัน",
			["Tốc độ bay"] = "ความเร็วบิน",
			["Auto Refill"] = "รีฟิลอัตโนมัติ",
			["Auto Retry"] = "ลองใหม่อัตโนมัติ",
			["Auto Skip / Finish"] = "ข้าม / จบอัตโนมัติ",
			["Thoát lobby sau khi chơi đủ trận"] = "กลับล็อบบี้เมื่อเล่นครบ",
			["Số trận"] = "จำนวนแมตช์",
			["Đánh đủ thời gian mới kết thúc"] = "สู้ครบเวลาก่อนจบ",
			["Thời gian tối thiểu (giây)"] = "เวลาขั้นต่ำ (วินาที)",
			["Chống kẹt"] = "กันค้าง",
			["Chống kẹt sau (giây)"] = "กันค้างหลัง (วินาที)",
			["Tiện ích"] = "ยูทิลิตี้",
			["Join Discord"] = "เข้า Discord",
			["Check Shadow Ban"] = "เช็ก Shadow Ban",
			["Return Lobby"] = "กลับล็อบบี้",
			["Auto nâng gear"] = "อัปเกรดเกียร์อัตโนมัติ",
			["Auto Execute"] = "รันอัตโนมัติ",
			["Auto Quests Thunder Spear"] = "เควสต์ Thunder Spear อัตโนมัติ",
			["Đã copy link Discord"] = "คัดลอกลิงก์ Discord แล้ว",
			["Bị shadow ban ✅"] = "ติด Shadow Ban ✅",
			["Không shadow ban ❌"] = "ไม่ติด Shadow Ban ❌",
			["Auto Skill"] = "สกิลอัตโนมัติ",
			["Skill slot "] = "สกิลช่อง ",
			["loại buff"] = "ประเภทบัฟ",
			["Buff tại chỗ"] = "บัฟอยู่กับที่",
			["Buff diện rộng"] = "บัฟพื้นที่กว้าง",
			["Rương / Colossal / Eren"] = "หีบ / Colossal / Eren",
			["Auto mở rương"] = "เปิดหีบอัตโนมัติ",
			["Chọn rương"] = "ชนิดหีบ",
			["Auto Colossal"] = "Colossal อัตโนมัติ",
			["Auto Defend Eren"] = "ป้องกัน Eren อัตโนมัติ",
			["Thống kê"] = "สถิติ",
			["Tài khoản"] = "บัญชี",
			["Vàng"] = "ทอง",
			["Gem"] = "เจม",
			["Perk Mythical"] = "เพิร์ก Mythical",
			["Số mission đã chơi"] = "มิชชันที่เล่นแล้ว",
			["Dump dữ liệu tài khoản (copy)"] = "คัดลอกข้อมูลบัญชี",
			["Gửi webhook mỗi màn"] = "ส่ง webhook ทุกแมตช์",
			["Ẩn tên"] = "ซ่อนชื่อ",
			["Ping khi ra đồ"] = "ping เมื่อได้ของ",
			["Loại đồ cần ping"] = "ไอเท็มที่จะ ping",
			["Link webhook Discord"] = "ลิงก์ webhook Discord",
			["Gửi thử"] = "ส่งทดสอบ",
			["Chung"] = "ทั่วไป",
			["Ngôn ngữ"] = "ภาษา",
			["Tự ẩn UI khi chạy xong"] = "ซ่อน UI อัตโนมัติหลังโหลด",
			["Hiển thị"] = "การแสดงผล",
			["Thiết lập Raid"] = "ตั้งค่าเรด",
			["Cần Prestige ≥ 1 và Rank ≥ A- mới bật được"] = "ต้องมี Prestige ≥ 1 และ Rank ≥ A-",
			["Không reload được - hãy chạy lại script"] = "รีโหลดไม่ได้ - โปรดรันสคริปต์ใหม่",
			["Auto Reload"] = "เปลี่ยนดาบอัตโนมัติ", ["Auto Farm"] = "ฟาร์มอัตโนมัติ", ["Auto Start"] = "เริ่มอัตโนมัติ",
			["Auto Modifier"] = "เลือก Modifier อัตโนมัติ", ["Tất cả Modifier"] = "Modifier ทั้งหมด",
			["Auto Raid"] = "Raid อัตโนมัติ", ["Colossal Raid Preset"] = "ตั้งค่า Colossal Raid",
			["Titan ESP"] = "ESP ไททัน", ["Distance Tags"] = "แสดงระยะทาง", ["Fix Lag"] = "ลดอาการแลค",
			["Chạy nhanh"] = "วิ่งเร็ว", ["Nhảy cao"] = "กระโดดสูง", ["Anti AFK"] = "ป้องกัน AFK",
			["Auto Slot"] = "เลือก Slot อัตโนมัติ", ["Auto Lobby"] = "กลับ Lobby อัตโนมัติ", ["Auto Roll"] = "สุ่มอัตโนมัติ", ["Auto Save / Load"] = "บันทึก / โหลดอัตโนมัติ",
			["Auto Hide UI"] = "ซ่อน UI อัตโนมัติ",

			["Dừng ở Mythical"] = "หยุดเมื่อได้ Mythical", ["Roll dù đã có"] = "สุ่มแม้มีแล้ว", ["Webhook Roll"] = "Webhook การสุ่ม",
            ["Auto Roll tộc"] = "สุ่มเผ่าอัตโนมัติ", ["Auto Roll"] = "สุ่มเผ่าอัตโนมัติ",
            ["Auto Chest"] = "เปิดหีบอัตโนมัติ", ["Auto Prestige"] = "Prestige อัตโนมัติ",
            ["Auto Raid"] = "Raid อัตโนมัติ", ["Auto Start"] = "เริ่มอัตโนมัติ",
            ["Auto Modifier"] = "เลือก Modifier อัตโนมัติ", ["Auto Retry"] = "ลองใหม่อัตโนมัติ",
            ["Auto Farm"] = "ฟาร์มอัตโนมัติ", ["Auto Execute"] = "รันอัตโนมัติ",
            ["Auto Thunder"] = "เควสต์ Thunder Spear อัตโนมัติ", ["Kaitun"] = "Kaitun อัตโนมัติ",

		},
	}
Mode.slice()
    local ALIASES = {
        ["Thống kê / Webhook"] = "Stats / Webhook", ["Setting / Config"] = "Settings / Config",
        ["Vũ khí"] = "Weapon", ["Kiểu farm"] = "Farm style", ["Cao hơn đầu titan (stud)"] = "Height above titan head (studs)",
        ["Tốc độ bay"] = "Fly speed", ["Thoát lobby sau khi chơi đủ trận"] = "Return to lobby after N matches",
        ["Số trận"] = "Matches", ["Đánh đủ thời gian mới kết thúc"] = "Fight minimum time before finish",
        ["Thời gian tối thiểu (giây)"] = "Minimum fight time (s)", ["Chống kẹt"] = "Anti-stuck",
        ["Chống kẹt sau (giây)"] = "Anti-stuck after (s)", ["Tiện ích"] = "Utilities",
        ["Auto nâng gear"] = "Auto Upgrade Gear", ["Ngôn ngữ"] = "Language", ["Chung"] = "General",
        ["Hiển thị"] = "Display", ["Thiết lập Raid"] = "Raid setup", ["Auto mở rương"] = "Auto Open Chests",
        ["Chọn rương"] = "Chest Types", ["Rương / Colossal / Eren"] = "Chests / Colossal / Eren",
        ["Tài khoản"] = "Account", ["Thống kê"] = "Stats", ["Vàng"] = "Gold", ["Gem"] = "Gems",
        ["Perk Mythical"] = "Mythical Perks", ["Số mission đã chơi"] = "Missions Played",
        ["Dump dữ liệu tài khoản (copy)"] = "Dump Account Data (Copy)", ["Gửi webhook mỗi màn"] = "Send Webhook Each Match",
        ["Ẩn tên"] = "Hide Name", ["Ping khi ra đồ"] = "Ping on Drops", ["Loại đồ cần ping"] = "Items to Ping",
        ["Link webhook Discord"] = "Discord Webhook URL", ["Gửi thử"] = "Send Test", ["Tự ẩn UI khi chạy xong"] = "Auto Hide UI After Load",
        ["Cần Prestige ≥ 1 và Rank ≥ A- mới bật được"] = "Requires Prestige ≥ 1 and Rank ≥ A-",
        ["Không reload được - hãy chạy lại script"] = "Could not reload - run the script again",
        ["Dừng ở Mythical"] = "Stop at Mythical", ["Roll dù đã có"] = "Roll Even If Owned",
        ["Auto Roll tộc"] = "Auto Family Roll", ["Webhook Roll"] = "Roll Webhook",
        ["Skill slot "] = "Skill Slot ", ["loại buff"] = "Buff Type", ["Buff tại chỗ"] = "Local Buff",
        ["Buff diện rộng"] = "Area Buff", ["Chạy nhanh"] = "Speed", ["Nhảy cao"] = "High Jump",
        ["Tất cả Modifier"] = "All Modifiers", ["Kaitun"] = "Kaitun",
        ["Auto Quests Thunder Spear"] = "Auto Thunder Spear Quests", ["Auto Colossal"] = "Auto Colossal",
        ["Auto Defend Eren"] = "Auto Defend Eren", ["Đã copy link Discord"] = "Discord link copied",
        ["Bị shadow ban ✅"] = "Shadowbanned ✅", ["Không shadow ban ❌"] = "Not shadowbanned ❌",
        ["Tự bỏ qua / kết thúc"] = "Auto Skip / Finish", ["Tự thử lại"] = "Auto Retry",
        ["Dừng ở tộc"] = "Stop at Families", ["Nghỉ roll (giây)"] = "Roll Delay (s)",
        ["Gửi thử Roll"] = "Test Roll Webhook", ["Loại trận"] = "Match Type", ["Độ khó"] = "Difficulty",
        ["Chọn Modifier"] = "Select Modifiers", ["Chờ Start (giây)"] = "Start Delay (s)",
        ["Tốc độ chạy"] = "Walk Speed", ["Lực nhảy"] = "Jump Power", ["Di chuyển"] = "Movement",
        ["Menu toggle"] = "Menu Toggle", ["Về bước 1"] = "Back to Step 1", ["Roll tộc"] = "Family Roll",
    }
Mode.slice()
    local CANON = {}
    for k, v in pairs(ALIASES) do CANON[k] = v end
    for k, v in pairs(DICT.en or {}) do CANON[k] = v end
    local TEXT_DICT = {
        vi = {
            ["Auto Farm"]="Tự động farm", ["Auto Retry"]="Tự thử lại", ["Auto Start"]="Tự bắt đầu trận",
            ["Auto Modifier"]="Tự chọn Modifier", ["All Modifiers"]="Tất cả Modifier", ["Auto Raid"]="Tự tạo Raid",
            ["Colossal Raid Preset"]="Cấu hình Colossal Raid", ["Titan ESP"]="ESP Titan", ["Distance Tags"]="Hiện khoảng cách",
            ["Fix Lag"]="Giảm lag", ["Speed"]="Chạy nhanh", ["High Jump"]="Nhảy cao", ["Anti AFK"]="Chống AFK",
            ["Auto Slot"]="Tự chọn Slot", ["Auto Lobby"]="Tự về Lobby", ["Auto Family Roll"]="Tự quay tộc",
            ["Auto Save / Load"]="Tự lưu / tải", ["Auto Reload"]="Tự thay kiếm", ["Auto Refill"]="Tự nạp tại trạm",
            ["Auto Skip / Finish"]="Tự bỏ qua / kết thúc", ["Return to lobby after N matches"]="Về Lobby sau N trận",
            ["Matches"]="Số trận", ["Fight minimum time before finish"]="Đánh đủ thời gian mới kết thúc",
            ["Minimum fight time (s)"]="Thời gian tối thiểu (giây)", ["Anti-stuck"]="Chống kẹt", ["Anti-stuck after (s)"]="Chống kẹt sau (giây)",
            ["Auto Open Chests"]="Tự mở rương", ["Chest Types"]="Chọn rương", ["Auto Colossal"]="Tự xử lý Colossal",
            ["Auto Defend Eren"]="Tự bảo vệ Eren", ["Kaitun"]="Kaitun tự động", ["Enable Kaitun"]="Bật Kaitun",
            ["Missions per cycle"]="Số mission mỗi chu kỳ", ["Prioritize bonus map"]="Ưu tiên map có buff",
            ["Kaitun Status"]="Trạng thái Kaitun", ["Gear & Prestige"]="Gear & Prestige", ["Auto Upgrade Gear"]="Tự nâng Gear",
            ["Auto Prestige"]="Tự Prestige", ["Auto Execute"]="Tự chạy lại sau teleport", ["Stop at Mythical"]="Dừng ở Mythical",
            ["Roll Even If Owned"]="Roll dù đã có", ["Auto Thunder Spear Quests"]="Tự làm nhiệm vụ Thunder Spear",
            ["Auto Skill"]="Tự dùng kỹ năng", ["Skill Slot "]="Kỹ năng ô ", ["Buff Type"]="Loại buff",
            ["Local Buff"]="Buff tại chỗ", ["Area Buff"]="Buff diện rộng", ["Weapon"]="Vũ khí", ["Farm style"]="Kiểu farm",
            ["Height above titan head (studs)"]="Cao hơn đầu titan (stud)", ["Fly speed"]="Tốc độ bay",
            ["Stats / Webhook"]="Thống kê / Webhook", ["Settings / Config"]="Cài đặt / Config", ["Raid / Skill"]="Raid / Kỹ năng",
            ["Family Roll"]="Roll tộc", ["General"]="Chung", ["Display"]="Hiển thị", ["Utilities"]="Tiện ích",
            ["Auto Hide UI After Load"]="Tự ẩn UI khi chạy xong", ["Account"]="Tài khoản", ["Stats"]="Thống kê",
            ["Gold"]="Vàng", ["Gems"]="Gem", ["Mythical Perks"]="Perk Mythical", ["Missions Played"]="Số mission đã chơi",
            ["Dump Account Data (Copy)"]="Dump dữ liệu tài khoản (copy)", ["Send Webhook Each Match"]="Gửi webhook mỗi màn",
            ["Hide Name"]="Ẩn tên", ["Ping on Drops"]="Ping khi ra đồ", ["Items to Ping"]="Loại đồ cần ping",
            ["Discord Webhook URL"]="Link webhook Discord", ["Send Test"]="Gửi thử", ["Raid setup"]="Thiết lập Raid",
            ["Chests / Colossal / Eren"]="Rương / Colossal / Eren", ["Requires Prestige ≥ 1 and Rank ≥ A-"]="Cần Prestige ≥ 1 và Rank ≥ A- mới bật được",
            ["Could not reload - run the script again"]="Không reload được - hãy chạy lại script", ["Discord link copied"]="Đã copy link Discord",
            ["Shadowbanned ✅"]="Bị shadow ban ✅", ["Not shadowbanned ❌"]="Không shadow ban ❌",
            ["Kaitun Controller"]="Điều khiển Kaitun", ["Kaitun Cycle"]="Chu kỳ Kaitun",
            ["Kaitun runs missions on Hardest when available, then falls back if the server rejects it."]="Kaitun ưu tiên Hardest; nếu server không nhận thì tự thử mức thấp hơn.",
            ["Slot & Lobby"]="Slot & Lobby", ["Family Roll"]="Roll tộc", ["Stop at Families"]="Dừng ở tộc",
            ["Roll Delay (s)"]="Nghỉ roll (giây)", ["Test Roll Webhook"]="Gửi thử Webhook Roll", ["Match Type"]="Loại trận",
            ["Difficulty"]="Độ khó", ["Select Modifiers"]="Chọn Modifier", ["Start Delay (s)"]="Chờ Start (giây)",
            ["Walk Speed"]="Tốc độ chạy", ["Jump Power"]="Lực nhảy", ["Movement"]="Di chuyển", ["Menu Toggle"]="Nút mở menu",
            ["Back to Step 1"]="Về bước 1", ["Slot Status"]="Trạng thái Slot", ["Farm"]="Farm", ["Webhook"]="Webhook",
            ["Refill"]="Nạp", ["Multi Hit"]="Đa hit", ["Map"]="Bản đồ", ["Objective"]="Mục tiêu", ["Boss"]="Boss", ["Slot"]="Slot",
            ["Menu keybind"]="Phím mở menu", ["Auto Hide UI"]="Tự ẩn UI", ["Auto Hide UI After Load"]="Tự ẩn UI khi chạy xong",
            ["Fight minimum time before finish"]="Đánh đủ thời gian mới kết thúc", ["Roll Webhook"]="Webhook Roll",
        },
        ja = {
            ["Auto Farm"]="自動ファーム", ["Auto Retry"]="自動リトライ", ["Auto Start"]="自動開始", ["Auto Modifier"]="Modifier自動選択",
            ["All Modifiers"]="すべてのModifier", ["Auto Raid"]="自動Raid", ["Colossal Raid Preset"]="Colossal Raid設定",
            ["Titan ESP"]="Titan ESP", ["Distance Tags"]="距離表示", ["Fix Lag"]="ラグ軽減", ["Speed"]="速度", ["High Jump"]="ハイジャンプ",
            ["Anti AFK"]="AFK防止", ["Auto Slot"]="Slot自動選択", ["Auto Lobby"]="Lobbyへ自動移動", ["Auto Family Roll"]="一族自動ロール",
            ["Auto Save / Load"]="自動保存 / 読み込み", ["Auto Reload"]="剣の自動交換", ["Auto Refill"]="自動補給", ["Auto Skip / Finish"]="自動スキップ / 終了",
            ["Return to lobby after N matches"]="指定試合後にLobbyへ", ["Matches"]="試合数", ["Anti-stuck"]="スタック防止",
            ["Auto Open Chests"]="宝箱自動開封", ["Chest Types"]="宝箱の種類", ["Auto Colossal"]="Colossal自動", ["Auto Defend Eren"]="Eren自動防衛",
            ["Kaitun"]="Kaitun", ["Enable Kaitun"]="Kaitunを有効化", ["Missions per cycle"]="1サイクルのミッション数",
            ["Prioritize bonus map"]="ボーナスマップ優先", ["Kaitun Status"]="Kaitun状態", ["Gear & Prestige"]="Gear & Prestige",
            ["Auto Upgrade Gear"]="Gear自動強化", ["Auto Prestige"]="Prestige自動", ["Auto Execute"]="自動再実行",
            ["Stop at Mythical"]="Mythicalで停止", ["Roll Even If Owned"]="所持済みでもロール", ["Stats / Webhook"]="統計 / Webhook",
            ["Settings / Config"]="設定 / Config", ["Raid / Skill"]="Raid / スキル", ["Family Roll"]="一族ロール", ["General"]="全般",
            ["Display"]="表示", ["Utilities"]="ユーティリティ", ["Account"]="アカウント", ["Stats"]="統計", ["Gold"]="ゴールド", ["Gems"]="ジェム",
            ["Mythical Perks"]="Mythical Perk", ["Missions Played"]="プレイ済みミッション", ["Send Webhook Each Match"]="毎試合Webhook送信",
            ["Hide Name"]="名前を隠す", ["Ping on Drops"]="ドロップ通知", ["Discord Webhook URL"]="Discord Webhook URL", ["Send Test"]="テスト送信",
            ["Kaitun Controller"]="Kaitunコントローラー", ["Kaitun Cycle"]="Kaitunサイクル",
            ["Kaitun runs missions on Hardest when available, then falls back if the server rejects it."]="Hardestを優先し、サーバーが拒否した場合は下位難易度を試します。",
            ["Slot & Lobby"]="Slot & Lobby", ["Family Roll"]="一族ロール", ["Stop at Families"]="対象の一族で停止",
            ["Roll Delay (s)"]="ロール間隔 (秒)", ["Test Roll Webhook"]="Webhookテスト", ["Match Type"]="ミッション種別",
            ["Difficulty"]="難易度", ["Select Modifiers"]="Modifier選択", ["Start Delay (s)"]="開始遅延 (秒)",
            ["Walk Speed"]="移動速度", ["Jump Power"]="ジャンプ力", ["Movement"]="移動", ["Menu Toggle"]="メニュー切替",
            ["Back to Step 1"]="ステップ1に戻る", ["Slot Status"]="Slot状態", ["Farm"]="ファーム", ["Webhook"]="Webhook",
            ["Refill"]="補給", ["Multi Hit"]="マルチヒット", ["Map"]="マップ", ["Objective"]="目標", ["Boss"]="ボス", ["Slot"]="Slot",
            ["Menu keybind"]="メニューキー", ["Auto Hide UI"]="UIを自動で隠す", ["Auto Hide UI After Load"]="起動後にUIを自動で隠す",
            ["Auto Thunder Spear Quests"]="サンダースピア自動クエスト", ["Fight minimum time before finish"]="最低戦闘時間まで終了しない",
            ["Roll Webhook"]="ロールWebhook", ["Auto Refill"]="自動補給", ["Auto Reload"]="剣を自動交換",
            ["Auto Retry"]="自動リトライ", ["Auto Skip / Finish"]="自動スキップ / 終了", ["Auto Save / Load"]="自動保存 / 読み込み",
        },
        th = {
            ["Auto Farm"]="ฟาร์มอัตโนมัติ", ["Auto Retry"]="ลองใหม่อัตโนมัติ", ["Auto Start"]="เริ่มอัตโนมัติ", ["Auto Modifier"]="เลือก Modifier อัตโนมัติ",
            ["All Modifiers"]="Modifier ทั้งหมด", ["Auto Raid"]="Raid อัตโนมัติ", ["Colossal Raid Preset"]="ตั้งค่า Colossal Raid",
            ["Titan ESP"]="Titan ESP", ["Distance Tags"]="แสดงระยะทาง", ["Fix Lag"]="ลดอาการแลค", ["Speed"]="ความเร็ว", ["High Jump"]="กระโดดสูง",
            ["Anti AFK"]="ป้องกัน AFK", ["Auto Slot"]="เลือก Slot อัตโนมัติ", ["Auto Lobby"]="กลับ Lobby อัตโนมัติ", ["Auto Family Roll"]="สุ่มเผ่าอัตโนมัติ",
            ["Auto Save / Load"]="บันทึก / โหลดอัตโนมัติ", ["Auto Reload"]="เปลี่ยนดาบอัตโนมัติ", ["Auto Refill"]="เติมของอัตโนมัติ",
            ["Auto Skip / Finish"]="ข้าม / จบอัตโนมัติ", ["Return to lobby after N matches"]="กลับ Lobby หลังครบจำนวนรอบ", ["Matches"]="จำนวนรอบ",
            ["Anti-stuck"]="ป้องกันติดค้าง", ["Auto Open Chests"]="เปิดหีบอัตโนมัติ", ["Chest Types"]="ประเภทหีบ", ["Auto Colossal"]="จัดการ Colossal อัตโนมัติ",
            ["Auto Defend Eren"]="ป้องกัน Eren อัตโนมัติ", ["Kaitun"]="Kaitun", ["Enable Kaitun"]="เปิด Kaitun", ["Missions per cycle"]="จำนวน Mission ต่อรอบ",
            ["Prioritize bonus map"]="เน้นแผนที่โบนัส", ["Kaitun Status"]="สถานะ Kaitun", ["Gear & Prestige"]="Gear & Prestige",
            ["Auto Upgrade Gear"]="อัปเกรด Gear อัตโนมัติ", ["Auto Prestige"]="Prestige อัตโนมัติ", ["Auto Execute"]="รันใหม่อัตโนมัติ",
            ["Stop at Mythical"]="หยุดเมื่อได้ Mythical", ["Roll Even If Owned"]="สุ่มแม้มีแล้ว", ["Stats / Webhook"]="สถิติ / Webhook",
            ["Settings / Config"]="ตั้งค่า / Config", ["Raid / Skill"]="Raid / สกิล", ["Family Roll"]="สุ่มเผ่า", ["General"]="ทั่วไป",
            ["Display"]="การแสดงผล", ["Utilities"]="เครื่องมือ", ["Account"]="บัญชี", ["Stats"]="สถิติ", ["Gold"]="Gold", ["Gems"]="Gems",
            ["Mythical Perks"]="Mythical Perk", ["Missions Played"]="จำนวน Mission ที่เล่น", ["Send Webhook Each Match"]="ส่ง Webhook ทุกแมตช์",
            ["Hide Name"]="ซ่อนชื่อ", ["Ping on Drops"]="แจ้งเตือนเมื่อได้รับของ", ["Discord Webhook URL"]="ลิงก์ Discord Webhook", ["Send Test"]="ส่งทดสอบ",
            ["Kaitun Controller"]="ตัวควบคุม Kaitun", ["Kaitun Cycle"]="รอบการทำงาน Kaitun",
            ["Kaitun runs missions on Hardest when available, then falls back if the server rejects it."]="เลือก Hardest ก่อน หากเซิร์ฟเวอร์ไม่รับจะลองระดับที่ต่ำลง",
            ["Slot & Lobby"]="Slot และ Lobby", ["Family Roll"]="สุ่มเผ่า", ["Stop at Families"]="หยุดเมื่อได้เผ่าที่เลือก",
            ["Roll Delay (s)"]="พักระหว่างสุ่ม (วินาที)", ["Test Roll Webhook"]="ทดสอบ Webhook Roll", ["Match Type"]="ประเภทแมตช์",
            ["Difficulty"]="ระดับความยาก", ["Select Modifiers"]="เลือก Modifier", ["Start Delay (s)"]="รอก่อนเริ่ม (วินาที)",
            ["Walk Speed"]="ความเร็วเดิน", ["Jump Power"]="แรงกระโดด", ["Movement"]="การเคลื่อนที่", ["Menu Toggle"]="ปุ่มเปิดเมนู",
            ["Back to Step 1"]="กลับไปขั้นตอน 1", ["Slot Status"]="สถานะ Slot", ["Farm"]="ฟาร์ม", ["Webhook"]="Webhook",
            ["Refill"]="เติมของ", ["Multi Hit"]="โจมตีหลายครั้ง", ["Map"]="แผนที่", ["Objective"]="เป้าหมาย", ["Boss"]="Boss", ["Slot"]="Slot",
            ["Menu keybind"]="ปุ่มเปิดเมนู", ["Auto Hide UI"]="ซ่อน UI อัตโนมัติ", ["Auto Hide UI After Load"]="ซ่อน UI อัตโนมัติหลังโหลด",
            ["Auto Thunder Spear Quests"]="เควสต์ Thunder Spear อัตโนมัติ", ["Fight minimum time before finish"]="เล่นให้ครบเวลาก่อนจบ",
            ["Roll Webhook"]="Webhook การสุ่ม", ["Auto Refill"]="เติมของอัตโนมัติ", ["Auto Reload"]="เปลี่ยนดาบอัตโนมัติ",
            ["Auto Retry"]="ลองใหม่อัตโนมัติ", ["Auto Skip / Finish"]="ข้าม / จบอัตโนมัติ", ["Auto Save / Load"]="บันทึก / โหลดอัตโนมัติ",
        },
    }
Mode.slice()
    for code, entries in pairs(TEXT_DICT) do
        DICT[code] = DICT[code] or {}
        for key, value in pairs(entries) do DICT[code][key] = value end
    end
    local EXTRA = {}
    local function R(en, vi, ja, th, fil, src) EXTRA[#EXTRA + 1] = { en, vi, ja, th, fil, src } end
    local FIL_OLD = {}
    local function F(en, fil) FIL_OLD[en] = fil end

    F("Auto Farm", "Awtomatikong Farm") F("Auto Retry", "Awtomatikong Ulit") F("Auto Start", "Awtomatikong Simula")
Mode.slice()
    F("Auto Modifier", "Awtomatikong Modifier") F("All Modifiers", "Lahat ng Modifier") F("Auto Raid", "Awtomatikong Raid")
    F("Colossal Raid Preset", "Preset ng Colossal Raid") F("Titan ESP", "Titan ESP") F("Distance Tags", "Tag ng Distansya")
    F("Fix Lag", "Ayusin ang Lag") F("Speed", "Bilis") F("High Jump", "Mataas na Talon") F("Anti AFK", "Anti-AFK")
    F("Auto Slot", "Awtomatikong Slot") F("Auto Lobby", "Awtomatikong Lobby") F("Auto Family Roll", "Awtomatikong Roll ng Family")
    F("Auto Save / Load", "Awtomatikong Save / Load") F("Auto Reload", "Awtomatikong Palit ng Blade") F("Auto Refill", "Awtomatikong Refill")
    F("Auto Skip / Finish", "Awtomatikong Skip / Tapusin") F("Return to lobby after N matches", "Bumalik sa lobby pagkatapos ng N laban")
    F("Matches", "Mga Laban") F("Fight minimum time before finish", "Lumaban muna ng minimum na oras bago tapusin")
    F("Minimum fight time (s)", "Minimum na oras ng laban (s)") F("Anti-stuck", "Anti-stuck") F("Anti-stuck after (s)", "Anti-stuck pagkatapos ng (s)")
    F("Auto Open Chests", "Awtomatikong Buksan ang Chest") F("Chest Types", "Uri ng Chest") F("Auto Colossal", "Awtomatikong Colossal")
    F("Auto Defend Eren", "Awtomatikong Ipagtanggol si Eren") F("Kaitun", "Kaitun") F("Enable Kaitun", "I-on ang Kaitun")
Mode.slice()
    F("Missions per cycle", "Mission bawat cycle") F("Prioritize bonus map", "Unahin ang bonus map") F("Kaitun Status", "Status ng Kaitun")
    F("Gear & Prestige", "Gear at Prestige") F("Auto Upgrade Gear", "Awtomatikong Upgrade ng Gear") F("Auto Prestige", "Awtomatikong Prestige")
    F("Auto Execute", "Awtomatikong Execute") F("Stop at Mythical", "Huminto sa Mythical") F("Roll Even If Owned", "Mag-roll Kahit Meron Na")
    F("Auto Thunder Spear Quests", "Awtomatikong Thunder Spear Quest") F("Auto Skill", "Awtomatikong Skill") F("Skill Slot ", "Skill Slot ")
    F("Buff Type", "Uri ng Buff") F("Local Buff", "Buff sa Pwesto") F("Area Buff", "Buff sa Lugar") F("Weapon", "Sandata")
    F("Farm style", "Istilo ng Farm") F("Height above titan head (studs)", "Taas mula sa ulo ng titan (studs)") F("Fly speed", "Bilis ng lipad")
    F("Stats / Webhook", "Stats / Webhook") F("Settings / Config", "Settings / Config") F("Raid / Skill", "Raid / Skill")
    F("Family Roll", "Roll ng Family") F("General", "Pangkalahatan") F("Display", "Display") F("Utilities", "Mga Gamit")
    F("Auto Hide UI After Load", "Auto Itago ang UI Pagkatapos Mag-load") F("Account", "Account") F("Stats", "Stats")
    F("Gold", "Gold") F("Gems", "Gems") F("Mythical Perks", "Mythical Perks") F("Missions Played", "Mission na Nalaro")
Mode.slice()
    F("Dump Account Data (Copy)", "I-dump ang Data ng Account (Kopyahin)") F("Send Webhook Each Match", "Magpadala ng Webhook Bawat Laban")
    F("Hide Name", "Itago ang Pangalan") F("Ping on Drops", "Ping Kapag May Drop") F("Items to Ping", "Mga Item na I-ping")
    F("Discord Webhook URL", "Discord Webhook URL") F("Send Test", "Magpadala ng Test") F("Raid setup", "Setup ng Raid")
    F("Chests / Colossal / Eren", "Chest / Colossal / Eren") F("Requires Prestige ≥ 1 and Rank ≥ A-", "Kailangan ng Prestige ≥ 1 at Rank ≥ A-")
    F("Could not reload - run the script again", "Hindi ma-reload - patakbuhin muli ang script") F("Discord link copied", "Nakopya ang Discord link")
    F("Shadowbanned ✅", "Shadowbanned ✅") F("Not shadowbanned ❌", "Hindi shadowbanned ❌") F("Kaitun Controller", "Kontrol ng Kaitun")
    F("Kaitun Cycle", "Cycle ng Kaitun")
    F("Kaitun runs missions on Hardest when available, then falls back if the server rejects it.", "Inuuna ng Kaitun ang Hardest; kung tanggihan ng server, susubukan ang mas mababang antas.")
    F("Slot & Lobby", "Slot at Lobby") F("Stop at Families", "Huminto sa mga Family") F("Roll Delay (s)", "Pagitan ng Roll (s)")
    F("Test Roll Webhook", "I-test ang Roll Webhook") F("Match Type", "Uri ng Laban") F("Difficulty", "Kahirapan")
Mode.slice()
    F("Select Modifiers", "Pumili ng Modifier") F("Start Delay (s)", "Delay Bago Magsimula (s)") F("Walk Speed", "Bilis ng Lakad")
    F("Jump Power", "Lakas ng Talon") F("Movement", "Galaw") F("Menu Toggle", "Toggle ng Menu") F("Back to Step 1", "Bumalik sa Hakbang 1")
    F("Slot Status", "Status ng Slot") F("Farm", "Farm") F("Webhook", "Webhook") F("Refill", "Refill") F("Multi Hit", "Multi Hit")
    F("Map", "Mapa") F("Objective", "Layunin") F("Boss", "Boss") F("Slot", "Slot") F("Menu keybind", "Keybind ng Menu")
    F("Auto Hide UI", "Auto Itago ang UI") F("Roll Webhook", "Roll Webhook") F("Language", "Wika") F("Join Discord", "Sumali sa Discord")
    F("Check Shadow Ban", "Suriin ang Shadow Ban") F("Return Lobby", "Bumalik sa Lobby")

    R("Wave", "Wave", "ウェーブ", "เวฟ", "Wave")
    R("Wave Map", "Bản đồ Wave", "Waveマップ", "แผนที่ Wave", "Mapa ng Wave")
    R("Auto Collect Crates (Wave)", "Tự nhặt crate (Wave)", "クレート自動回収 (Wave)", "เก็บ Crate อัตโนมัติ (Wave)", "Awtomatikong Kolektahin ang Crate (Wave)", "Auto nhặt crate (Wave)")
Mode.slice()
    R("Minimum Tier", "Tier tối thiểu", "最低ティア", "Tier ขั้นต่ำ", "Minimum na Tier", "Tier tối thiểu")
    R("Crate Fly Speed", "Tốc độ bay nhặt crate", "クレート回収の飛行速度", "ความเร็วบินเก็บ Crate", "Bilis ng Lipad sa Crate", "Tốc độ bay nhặt crate")
    R("Crate Pickup Mode", "Cách nhặt crate", "クレート回収方法", "วิธีเก็บ Crate", "Paraan ng Pagkuha ng Crate", "Cách nhặt crate")
    R("HQ Upgrades", "Nâng cấp HQ", "HQ強化", "อัปเกรด HQ", "Mga Upgrade ng HQ", "HQ upgrades")
    R("Auto HQ", "Tự nâng HQ", "HQ自動強化", "อัปเกรด HQ อัตโนมัติ", "Awtomatikong HQ")
    R("Refills per rest (0 = by wave)", "Refills mỗi lần nghỉ (0 = theo wave)", "休憩ごとのRefills (0 = Wave順)", "Refills ต่อช่วงพัก (0 = ตาม Wave)", "Refills bawat pahinga (0 = ayon sa wave)", "Refills mỗi lần nghỉ (0 = theo wave)")
    R("Auto Upgrade Gear (Wave)", "Tự nâng gear (Wave)", "Gear自動強化 (Wave)", "อัปเกรด Gear อัตโนมัติ (Wave)", "Awtomatikong Upgrade ng Gear (Wave)", "Auto nâng gear (Wave)")
    R("Auto Vote / Start Wave", "Tự vote / Bắt đầu Wave", "自動投票 / Wave開始", "โหวต / เริ่ม Wave อัตโนมัติ", "Awtomatikong Vote / Simulan ang Wave")
    R("Open NPC menu", "Mở menu NPC", "NPCメニューを開く", "เปิดเมนู NPC", "Buksan ang NPC menu")
    R("idle", "nghỉ", "待機中", "ว่าง", "naghihintay")
Mode.slice()
    R("Idle", "Chờ", "待機", "ว่าง", "Naghihintay")
    R("Fly", "Bay", "飛行", "บิน", "Lumipad")
    R("Tele", "Dịch chuyển", "テレポート", "วาร์ป", "Teleport")
    R("On-site", "Tại chỗ", "その場", "อยู่กับที่", "Sa pwesto")
    R("Hover", "Lơ lửng", "ホバー", "ลอยตัว", "Lumutang")
    R("Auto", "Tự động", "自動", "อัตโนมัติ", "Awtomatiko")
    R("Blade", "Kiếm", "ブレード", "ดาบ", "Blade", "Kiếm")
    R("Regen", "Hồi máu", "再生", "ฟื้นฟู", "Regen")
    R("Max", "Tối đa", "最大", "สูงสุด", "Pinakamataas")
    R("Replenish", "Bổ sung", "補充", "เติมเต็ม", "Replenish")
Mode.slice()
    R("Refills", "Nạp lại", "補給", "เติมของ", "Mga Refill")
    R("Revive", "Hồi sinh", "蘇生", "ชุบชีวิต", "Revive")
    R("Upgrade", "Nâng cấp", "強化", "อัปเกรด", "Upgrade")
    R("Equipment", "Trang bị", "装備", "อุปกรณ์", "Kagamitan")
    R("Market", "Chợ", "マーケット", "ตลาด", "Palengke")
    R("Blessing", "Ban phước", "祝福", "พร", "Pagpapala")
    R("Injury", "Chấn thương", "負傷", "บาดเจ็บ", "Pinsala")
    R("Skills", "Kỹ năng", "スキル", "สกิล", "Mga Skill")
    R("Common", "Phổ thông", "コモン", "ธรรมดา", "Karaniwan")
    R("Uncommon", "Ít gặp", "アンコモン", "ไม่ธรรมดา", "Hindi Karaniwan")
Mode.slice()
    R("Rare", "Hiếm", "レア", "หายาก", "Bihira")
    R("Epic", "Sử thi", "エピック", "มหากาพย์", "Epic")
    R("Legendary", "Huyền thoại", "レジェンダリー", "ตำนาน", "Alamat")
    R("Mythical", "Thần thoại", "ミシカル", "เทพนิยาย", "Mythical")

    R("Missions", "Nhiệm vụ", "ミッション", "ภารกิจ", "Mga Mission")
    R("Raids", "Raid", "レイド", "เรด", "Mga Raid")
    R("Waves", "Wave", "ウェーブ", "เวฟ", "Mga Wave")
    R("Mission", "Nhiệm vụ", "ミッション", "ภารกิจ", "Mission")
    R("All Raid Modifiers", "Tất cả Modifier Raid", "全Raid Modifier", "Modifier Raid ทั้งหมด", "Lahat ng Raid Modifier")
Mode.slice()
    R("Select Raid Modifiers", "Chọn Modifier Raid", "Raid Modifierを選択", "เลือก Modifier Raid", "Pumili ng Raid Modifier")
    R("All Wave Modifiers", "Tất cả Modifier Wave", "全Wave Modifier", "Modifier Wave ทั้งหมด", "Lahat ng Wave Modifier")
    R("Select Wave Modifiers", "Chọn Modifier Wave", "Wave Modifierを選択", "เลือก Modifier Wave", "Pumili ng Wave Modifier")
    R("Gear Rank", "Hạng Gear", "Gearランク", "แรงก์ Gear", "Rank ng Gear")
    R("Detecting...", "Đang dò...", "検出中...", "กำลังตรวจหา...", "Hinahanap...")
    R("Unknown", "Không rõ", "不明", "ไม่ทราบ", "Hindi alam")
    R("Skirmish", "Giao tranh", "小競り合い", "ปะทะ", "Labanan")
    R("Breach", "Đột phá", "突破", "ฝ่าด่าน", "Pagbasag")
    R("Protect", "Bảo vệ", "防衛", "ปกป้อง", "Protektahan")
    R("Escort", "Hộ tống", "護衛", "คุ้มกัน", "Ihatid")
Mode.slice()
    R("Guard", "Canh gác", "警備", "เฝ้ายาม", "Bantayan")
    R("Defend", "Phòng thủ", "防御", "ป้องกัน", "Ipagtanggol")
    R("Stall", "Cầm chân", "足止め", "ถ่วงเวลา", "Patagalin")
    R("Random", "Ngẫu nhiên", "ランダム", "สุ่ม", "Random")
    R("Easy", "Dễ", "イージー", "ง่าย", "Madali")
    R("Normal", "Bình thường", "ノーマル", "ปกติ", "Normal")
    R("Hard", "Khó", "ハード", "ยาก", "Mahirap")
    R("Severe", "Nghiêm trọng", "シビア", "รุนแรง", "Matindi")
    R("Aberrant", "Dị thể", "アベラント", "แอเบอร์แรนท์", "Aberrant")
    R("Hardest", "Khó nhất", "最難関", "ยากที่สุด", "Pinakamahirap")
Mode.slice()
    R("Freedom", "Freedom", "フリーダム", "ฟรีดอม", "Freedom")
    R("No Perks", "Không Perk", "パークなし", "ไม่มี Perk", "Walang Perk")
    R("No Skills", "Không Skill", "スキルなし", "ไม่มี Skill", "Walang Skill")
    R("No Memories", "Không Memory", "メモリーなし", "ไม่มี Memory", "Walang Memory")
    R("Nightmare", "Ác mộng", "ナイトメア", "ฝันร้าย", "Bangungot")
    R("Oddball", "Kỳ quặc", "オッドボール", "ประหลาด", "Kakaiba")
    R("Injury Prone", "Dễ bị thương", "負傷しやすい", "บาดเจ็บง่าย", "Madaling Masugatan")
    R("Chronic Injuries", "Chấn thương mãn tính", "慢性的な負傷", "บาดเจ็บเรื้อรัง", "Talamak na Pinsala")
    R("Fog", "Sương mù", "霧", "หมอก", "Hamog")
    R("Glass Cannon", "Pháo thủy tinh", "ガラスの大砲", "ปืนใหญ่แก้ว", "Glass Cannon")
Mode.slice()
    R("Time Trial", "Đua thời gian", "タイムトライアル", "ไทม์ไทรอัล", "Time Trial")
    R("Fatigue", "Mệt mỏi", "疲労", "ความเหนื่อยล้า", "Pagod")
    R("Evolution", "Tiến hóa", "進化", "วิวัฒนาการ", "Ebolusyon")
    R("Boring", "Nhàm chán", "退屈", "น่าเบื่อ", "Nakakabagot")
    R("Simple", "Đơn giản", "シンプル", "เรียบง่าย", "Simple")
    R("Primitive", "Nguyên thủy", "原始的", "ดั้งเดิม", "Primitive")
    R("Inflation", "Lạm phát", "インフレ", "เงินเฟ้อ", "Implasyon")
    R("Merchant's Greed", "Lòng tham thương nhân", "商人の強欲", "ความโลภของพ่อค้า", "Kasakiman ng Mangangalakal")
    R("Unworthy", "Bất xứng", "無価値", "ไม่คู่ควร", "Hindi Karapat-dapat")
    R("Shortage", "Thiếu hụt", "不足", "ขาดแคลน", "Kakulangan")
Mode.slice()
    R("Juggernaut", "Juggernaut", "ジャガーノート", "จักกะนอต", "Juggernaut")
    R("Tipping Point", "Điểm bùng phát", "転換点", "จุดเปลี่ยน", "Punto ng Pagbabago")
    R("Free", "Miễn phí", "無料", "ฟรี", "Libre")
    R("Premium", "Premium", "プレミアム", "พรีเมียม", "Premium")
    R("Luck", "May mắn", "運", "โชค", "Swerte")
    R("EXP", "EXP", "EXP", "EXP", "EXP")
    R("Boost", "Tăng", "ブースト", "บูสต์", "Boost")

    R("Awakening", "Thức tỉnh", "覚醒", "ปลุกพลัง", "Paggising")
    R("Auto adjust cooldown (read HUD)", "Tự chỉnh cooldown (đọc HUD)", "クールダウン自動調整 (HUD読み取り)", "ปรับคูลดาวน์อัตโนมัติ (อ่าน HUD)", "Awtomatikong ayusin ang cooldown (basahin ang HUD)", "Tự chỉnh cooldown (đọc HUD)")
Mode.slice()
    R("Skill: height above titan head (studs)", "Skill: cao hơn đầu titan (stud)", "スキル: ティタンの頭からの高さ (stud)", "สกิล: สูงกว่าหัวไททัน (stud)", "Skill: taas mula sa ulo ng titan (studs)", "Skill: cao hơn đầu titan (stud)")
    R("cooldown (s)", "hồi chiêu (giây)", "クールダウン (秒)", "คูลดาวน์ (วินาที)", "cooldown (s)")
    R("Cannon", "Pháo", "大砲", "ปืนใหญ่", "Kanyon")
    R("Defend Eren", "Thủ Eren", "エレン防衛", "ป้องกัน Eren", "Ipagtanggol si Eren")
    R("Off", "Tắt", "オフ", "ปิด", "Naka-off", "Tắt")
    R("Waiting for Colossal", "Đang đợi Colossal", "Colossalを待機中", "กำลังรอ Colossal", "Naghihintay sa Colossal")
    R("Phase 2: kill Colossal", "Phase 2: hạ Colossal", "フェーズ2: Colossal討伐", "เฟส 2: กำจัด Colossal", "Phase 2: patayin ang Colossal")
    R("Cannon not found", "Không thấy pháo", "大砲が見つかりません", "ไม่พบปืนใหญ่", "Walang nakitang kanyon")
    R("POST remote missing", "Thiếu remote POST", "POSTリモートなし", "ไม่พบ POST remote", "Walang POST remote")
    R("Thunder: out of spears, refilling", "Thunder: hết spear, đi nạp", "Thunder: スピア切れ、補給中", "Thunder: Spear หมด กำลังไปเติม", "Thunder: ubos na ang spear, magre-refill", "Thunder: hết spear, đi nạp")
Mode.slice()
    R("Thunder: refilling spears", "Thunder: đang nạp spear", "Thunder: スピア補給中", "Thunder: กำลังเติม Spear", "Thunder: nagre-refill ng spear", "Thunder: đang nạp spear")
    R("Thunder: cannon resting (skill / thunder / refill)", "Thunder: pháo nghỉ (skill / thunder / nạp)", "Thunder: 大砲休止 (スキル / サンダー / 補給)", "Thunder: ปืนใหญ่พัก (สกิล / thunder / เติม)", "Thunder: nagpapahinga ang kanyon (skill / thunder / refill)", "Thunder: pháo nghỉ (skill / thunder / nạp)")
    R("Thunder: waiting for skill, then mounting cannon", "Thunder: đợi skill xong rồi lên pháo", "Thunder: スキル終了後に大砲へ", "Thunder: รอสกิลเสร็จแล้วขึ้นปืนใหญ่", "Thunder: hinihintay ang skill bago sumakay sa kanyon", "Thunder: đợi skill xong rồi lên pháo")
    R("Thunder: firing cannon + exploding spears", "Thunder: bắn pháo + nổ spear", "Thunder: 大砲発射 + スピア爆発", "Thunder: ยิงปืนใหญ่ + ระเบิด Spear", "Thunder: nagpapaputok ng kanyon + sumasabog na spear", "Thunder: bắn pháo + nổ spear")
    R("Eren has titans: cannon resting, auto farm off, slaying titans", "Eren có titan: pháo nghỉ, auto farm tắt, chém hết titan", "エレンにティタン接近: 大砲休止、自動ファームOFF、討伐中", "Eren มีไททัน: ปืนใหญ่พัก ปิด auto farm กำลังฆ่าไททัน", "May titan kay Eren: pahinga ang kanyon, naka-off ang auto farm, pinapatay ang titan", "Eren có titan: pháo nghỉ, auto farm tắt, chém hết titan")
    R("Slashing", "Đang chém", "斬撃中", "กำลังฟัน", "Nagsa-slash", "Chém")
    R("Waiting to fire", "Chờ giờ bắn", "発射待ち", "รอเวลายิง", "Naghihintay bago magpaputok", "Chờ giờ bắn")
    R("Waiting for cannon release", "Chờ pháo nhả", "大砲の解放待ち", "รอปืนใหญ่ปล่อย", "Naghihintay sa paglabas ng kanyon", "Chờ pháo nhả")
    R("Firing at Colossal", "Đang bắn Colossal", "Colossalを砲撃中", "กำลังยิง Colossal", "Pinapaputukan ang Colossal", "Đang bắn Colossal")

Mode.slice()
    R("Kaitun tries Freedom first, then Hardest and lower ranks if the server rejects it.", "Kaitun thử Freedom trước, nếu server từ chối thì xuống Hardest và các mức thấp hơn.", "KaitunはまずFreedomを試し、サーバーが拒否した場合はHardestと下位難易度を試します。", "Kaitun ลอง Freedom ก่อน หากเซิร์ฟเวอร์ปฏิเสธจะลอง Hardest และระดับที่ต่ำลง", "Susubukan muna ng Kaitun ang Freedom, tapos Hardest at mas mababang antas kung tanggihan ng server.")
    R("Enabled - preparing lobby cycle", "Đã bật - đang chuẩn bị chu kỳ lobby", "有効 - ロビーサイクルを準備中", "เปิดแล้ว - กำลังเตรียมรอบ Lobby", "Naka-on - inihahanda ang lobby cycle")
    R("Disabled", "Đã tắt", "無効", "ปิดอยู่", "Naka-off")
    R("complete", "hoàn thành", "完了", "เสร็จสิ้น", "tapos na")
    R("Bonus map:", "Map thưởng:", "ボーナスマップ:", "แมพโบนัส:", "Bonus map:")
    R("No bonus map detected - using selected map", "Không thấy map thưởng - dùng map đã chọn", "ボーナスマップなし - 選択したマップを使用", "ไม่พบแมพโบนัส - ใช้แมพที่เลือก", "Walang nakitang bonus map - gagamitin ang napiling mapa")
    R("Created", "Đã tạo", "作成済み", "สร้างแล้ว", "Nagawa")
    R("Prestige 1+ / Rank S-: starting Thunder Spear quests", "Prestige 1+ / Rank S-: bắt đầu nhiệm vụ Thunder Spear", "Prestige 1+ / Rank S-: サンダースピアのクエスト開始", "Prestige 1+ / Rank S-: เริ่มเควสต์ Thunder Spear", "Prestige 1+ / Rank S-: sinisimulan ang Thunder Spear quests")
    R("Completed: Prestige 5 + Rank S-", "Hoàn tất: Prestige 5 + Rank S-", "完了: Prestige 5 + Rank S-", "เสร็จสิ้น: Prestige 5 + Rank S-", "Tapos na: Prestige 5 + Rank S-")
    R("Gear rank S- reached - upgrade disabled", "Gear đạt rank S- - đã tắt nâng cấp", "GearランクS-に到達 - 強化を停止", "Gear ถึงแรงก์ S- แล้ว - ปิดการอัปเกรด", "Naabot ang Gear rank S- - naka-off ang upgrade")
Mode.slice()
    R("Rank not detected - upgrade paused", "Không đọc được rank - tạm dừng nâng cấp", "ランクを検出できません - 強化を一時停止", "ตรวจไม่พบแรงก์ - หยุดอัปเกรดชั่วคราว", "Hindi makita ang rank - naka-pause ang upgrade")
    R("Not enough Gold - farming one mission before retry", "Không đủ Gold - farm 1 nhiệm vụ rồi thử lại", "ゴールド不足 - 1ミッション周回後に再試行", "Gold ไม่พอ - ฟาร์ม 1 ภารกิจแล้วลองใหม่", "Kulang ang Gold - mag-farm muna ng isang mission bago ulitin")
    R("Gear check complete - starting next cycle", "Kiểm tra Gear xong - bắt đầu chu kỳ mới", "Gearチェック完了 - 次のサイクルを開始", "ตรวจ Gear เสร็จ - เริ่มรอบถัดไป", "Tapos na ang Gear check - sisimulan ang susunod na cycle")
    R("Thunder Spear quest complete - resumed mission farming", "Xong nhiệm vụ Thunder Spear - tiếp tục farm mission", "サンダースピアのクエスト完了 - ミッション周回を再開", "เควสต์ Thunder Spear เสร็จ - กลับไปฟาร์มภารกิจ", "Tapos na ang Thunder Spear quest - ipinagpatuloy ang mission farming")
    R("Weapon & Skill Tree", "Vũ khí & Cây kỹ năng", "武器 & スキルツリー", "อาวุธ & สกิลทรี", "Sandata at Skill Tree")
    R("Auto Equip Blade", "Tự trang bị Kiếm", "ブレード自動装備", "สวมดาบอัตโนมัติ", "Awtomatikong Magsuot ng Blade")
    R("Auto Equip Thunder Spears", "Tự trang bị Thunder Spear", "サンダースピア自動装備", "สวม Thunder Spear อัตโนมัติ", "Awtomatikong Magsuot ng Thunder Spears")
    R("Auto Upgrade Skills", "Tự nâng kỹ năng", "スキル自動強化", "อัปเกรดสกิลอัตโนมัติ", "Awtomatikong Upgrade ng Skills")
    R("Skill Tree: Left", "Cây kỹ năng: Trái", "スキルツリー: 左", "สกิลทรี: ซ้าย", "Skill Tree: Kaliwa")
    R("Skill Tree: Middle", "Cây kỹ năng: Giữa", "スキルツリー: 中央", "สกิลทรี: กลาง", "Skill Tree: Gitna")
Mode.slice()
    R("Skill Tree: Right", "Cây kỹ năng: Phải", "スキルツリー: 右", "สกิลทรี: ขวา", "Skill Tree: Kanan")
    R("Skill Tree", "Cây kỹ năng", "スキルツリー", "สกิลทรี", "Skill Tree")
    R("Left Path", "Nhánh trái", "左ルート", "เส้นทางซ้าย", "Kaliwang Landas")
    R("Middle Path", "Nhánh giữa", "中央ルート", "เส้นทางกลาง", "Gitnang Landas")
    R("Right Path", "Nhánh phải", "右ルート", "เส้นทางขวา", "Kanang Landas")
    R("Left Priority", "Ưu tiên trái", "左の優先度", "ลำดับซ้าย", "Prayoridad ng Kaliwa")
    R("Middle Priority", "Ưu tiên giữa", "中央の優先度", "ลำดับกลาง", "Prayoridad ng Gitna")
    R("Right Priority", "Ưu tiên phải", "右の優先度", "ลำดับขวา", "Prayoridad ng Kanan")
    R("No path enabled", "Chưa bật nhánh nào", "有効なルートなし", "ไม่ได้เปิดเส้นทาง", "Walang naka-on na landas")
    R("min gold", "vàng tối thiểu", "最低ゴールド", "ทองขั้นต่ำ", "minimum na gold", "vàng tối thiểu")
Mode.slice()
    R("stop at Rank", "dừng ở Rank", "ランクで停止", "หยุดที่แรงก์", "huminto sa Rank", "dừng ở Rank")
    R("stops when Gear reaches", "dừng khi Gear đạt", "Gear到達で停止:", "หยุดเมื่อ Gear ถึง", "hihinto kapag naabot ng Gear ang", "dừng khi Gear đạt")

    R("Titan: scanning...", "Titan: đang quét...", "Titan: スキャン中...", "Titan: กำลังสแกน...", "Titan: nag-i-scan...", "Titan: đang quét...")
    R("Session", "Phiên", "セッション", "เซสชัน", "Session", "Phiên")
    R("Durability", "Độ bền", "耐久", "ความทนทาน", "Tibay", "Bền")
    R("Not started", "Chưa bắt đầu", "未開始", "ยังไม่เริ่ม", "Hindi pa nagsisimula", "Chưa bắt đầu")
    R("Rolled", "Đã roll", "ロール済み", "สุ่มแล้ว", "Na-roll", "Đã roll")
    R("waiting...", "đang chờ...", "待機中...", "กำลังรอ...", "naghihintay...", "đang chờ...")
    R("ROLL button not found - open the Family screen", "Không thấy nút ROLL - mở màn hình Family", "ROLLボタンが見つかりません - Family画面を開いてください", "ไม่พบปุ่ม ROLL - เปิดหน้า Family", "Walang nakitang ROLL button - buksan ang Family screen", "Không thấy nút ROLL - mở màn hình Family")
Mode.slice()
    R("Reset to step 1", "Đã reset về bước 1", "ステップ1にリセットしました", "รีเซ็ตกลับไปขั้นตอน 1 แล้ว", "Na-reset sa Hakbang 1", "Đã reset về bước 1")
    R("waiting for health bar", "chờ thanh máu", "HPバー待機中", "รอแถบเลือด", "naghihintay sa health bar", "chờ thanh máu")
    R("farming titans", "farm chém titan", "ティタン周回中", "กำลังฟาร์มไททัน", "nagfa-farm ng titan", "farm chém titan")
    R("looking for zone", "đang tìm vùng", "ゾーンを探索中", "กำลังหาโซน", "naghahanap ng zone", "đang tìm vùng")
    R("Lobby: creating map for step", "Lobby: tạo map bước", "Lobby: ステップ用マップを作成", "Lobby: สร้างแมพขั้นตอนที่", "Lobby: gumagawa ng mapa para sa hakbang", "Lobby: tạo map bước")
    R("position", "vị trí", "位置", "ตำแหน่ง", "posisyon", "vị trí")
    R("- resting, upgrading HQ first", "- đang nghỉ, nâng HQ trước", "- 休憩中、先にHQ強化", "- กำลังพัก อัปเกรด HQ ก่อน", "- nagpapahinga, upgrade muna ng HQ", "- đang nghỉ, nâng HQ trước")
    R("Teleported to HQ center", "Đã tele về giữa HQ", "HQ中央へテレポート済み", "วาร์ปกลับกลาง HQ แล้ว", "Nag-teleport sa gitna ng HQ", "Đã tele về giữa HQ")
    R("Crate: collected, teleported to Zones.Skills", "Crate: nhặt xong, đã tele tới Zones.Skills", "Crate: 回収完了、Zones.Skillsへテレポート", "Crate: เก็บเสร็จ วาร์ปไป Zones.Skills แล้ว", "Crate: nakolekta na, nag-teleport sa Zones.Skills", "Crate: nhặt xong, đã tele tới Zones.Skills")
    R("not enough gold", "không đủ vàng", "ゴールド不足", "ทองไม่พอ", "kulang ang gold", "không đủ vàng")
Mode.slice()
    R("out of gold - stop upgrading in later waves", "hết vàng - dừng nâng các wave sau", "ゴールド切れ - 以降のWaveでは強化しない", "ทองหมด - หยุดอัปเกรดใน Wave ถัดไป", "ubos na ang gold - titigil sa pag-upgrade sa susunod na wave", "hết vàng - dừng nâng các wave sau")
    R("HQ / gear session stuck over 75s: releasing flags, resuming farm", "Phiên HQ / gear kẹt quá 75s: thả cờ, trả farm", "HQ / Gearセッションが75秒超で停止: フラグ解除してファーム再開", "เซสชัน HQ / gear ค้างเกิน 75 วินาที: ปล่อยแฟล็ก กลับไปฟาร์ม", "Na-stuck ang HQ / gear session ng higit 75s: inalis ang flag, balik sa farm", "Phiên HQ / gear kẹt quá 75s: thả cờ, trả farm")

    local LANG_CODES = { "vi", "ja", "th", "fil" }
    DICT.fil = DICT.fil or {}
    for en, tr in pairs(FIL_OLD) do DICT.fil[en] = tr end
    for _, row in ipairs(EXTRA) do
        local en = row[1]
        for i, code in ipairs(LANG_CODES) do
            local tr = row[i + 1]
            if type(tr) == "string" and tr ~= "" then
                DICT[code] = DICT[code] or {}
                DICT[code][en] = tr
            end
        end
        if type(row[6]) == "string" and row[6] ~= "" and row[6] ~= en then CANON[row[6]] = en end
    end

Mode.slice()
    local looseMemo, looseMemoN, phraseCache = {}, 0, {}
    local function isAlnum(b) return b ~= nil and ((b >= 48 and b <= 57) or (b >= 65 and b <= 90) or (b >= 97 and b <= 122)) end
    local function buildPhrases(code)
        local map = {}
        if code ~= "en" then
            for en, tr in pairs(DICT[code] or {}) do
                if type(en) == "string" and #en >= 3 and type(tr) == "string" then map[en] = tr end
            end
        end
        for src, en in pairs(CANON) do
            if type(src) == "string" and #src >= 3 and src ~= en then
                local tr
                if code == "en" then tr = en
                else tr = (DICT[code] and DICT[code][en]) or (code == "vi" and src) or en end
                map[src] = tr
            end
        end
        local buckets = {}
        for k in pairs(map) do
            local b = k:byte(1)
            buckets[b] = buckets[b] or {}
            table.insert(buckets[b], k)
        end
        for _, list in pairs(buckets) do table.sort(list, function(a, b) return #a > #b end) end
        return { map = map, buckets = buckets }
    end
Mode.slice()
    local function loose(text, code)
        if type(text) ~= "string" or #text == 0 or #text > 260 then return text end
        if code == "en" and not text:find("[\128-\255]") then return text end
        local mk = code .. "\0" .. text
        local hit = looseMemo[mk]
        if hit then return hit end
        local P = phraseCache[code]
        if not P then P = buildPhrases(code); phraseCache[code] = P end
        local out, i, n, changed = {}, 1, #text, false
        while i <= n do
            local list = P.buckets[text:byte(i)]
            local matched
            if list then
                local prevB = (i > 1) and text:byte(i - 1) or nil
                for _, k in ipairs(list) do
                    local kl = #k
                    if i + kl - 1 <= n and text:sub(i, i + kl - 1) == k
                        and not (isAlnum(k:byte(1)) and isAlnum(prevB))
                        and not (isAlnum(k:byte(kl)) and isAlnum(text:byte(i + kl))) then
                        matched = k
                        break
                    end
                end
            end
            if matched then
                out[#out + 1] = P.map[matched]
                i = i + #matched
                changed = true
            else
                out[#out + 1] = text:sub(i, i)
                i = i + 1
            end
        end
        local res = changed and table.concat(out) or text
        if looseMemoN > 3000 then looseMemo, looseMemoN = {}, 0 end
        looseMemo[mk] = res
        looseMemoN = looseMemoN + 1
        return res
    end
Mode.slice()
    Mode.looseT = loose
    Mode.clearLangCache = function() looseMemo, looseMemoN = {}, 0 end
    local function canonical(text)
        if type(text) ~= "string" then return text end
        if CANON[text] then return CANON[text] end
        for code, dict in pairs(DICT) do
            for key, value in pairs(dict) do
                local base = CANON[key] or key
                if value == text then return base end
            end
        end
        local bestKey, bestBase = nil, nil
        for code, dict in pairs(DICT) do
            for key, value in pairs(dict) do
                if type(value) == "string" and #value >= 4 and text:sub(1, #value) == value then
                    if not bestKey or #value > #bestKey then bestKey, bestBase = value, CANON[key] or key end
                end
            end
        end
        if bestKey then return bestBase .. text:sub(#bestKey + 1) end
        for key, base in pairs(CANON) do
            if #key >= 4 and text:sub(1, #key) == key then
                if not bestKey or #key > #bestKey then bestKey, bestBase = key, base end
            end
        end
        if bestKey then return bestBase .. text:sub(#bestKey + 1) end
        return text
    end
Mode.slice()
    Mode.canonicalText = canonical
    Mode.T = function(value)
        local key = canonical(tostring(value or ""))
        local code = Mode.langCode
        if code ~= "en" then
            local hit = (DICT[code] or {})[key]
            if hit then return hit end
        end
        return (Mode.looseT and Mode.looseT(key, code)) or key
    end
Mode.slice()
    Mode.langSet = function(name)
        for c, n in pairs(Mode.langNames) do
            if n == name then
                return c
            end
        end
        return nil
    end

Mode.slice()
    local trackedText = setmetatable({}, { __mode = "k" })
    local applyingText = false
    local textRoot, textRootConnection
    local function isUiText(obj)
        return obj and (obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox"))
    end
    local function refreshTracked(obj)
        local rec = trackedText[obj]
        if not rec then return end
        local current = obj.Text
        if current ~= rec.shown then rec.source = canonical(current) end
        local target = Mode.T(rec.source)
        rec.shown = target
        if current ~= target then
            applyingText = true
            pcall(function() obj.Text = target end)
            applyingText = false
        end
    end
Mode.slice()
    local function trackText(obj)
        if not isUiText(obj) or trackedText[obj] then return end
        local source = canonical(obj.Text)
        local rec = { source = source, shown = obj.Text }
        trackedText[obj] = rec
        obj:GetPropertyChangedSignal("Text"):Connect(function()
            if applyingText then return end
            refreshTracked(obj)
        end)
        if Mode.langCode ~= "en" then refreshTracked(obj) end
    end
Mode.slice()
    local function attachTextRoot()
        local root = Library and (Library.ScreenGui or Library.GUI)
        if not root then return end
        if root:IsA("ScreenGui") then textRoot = root else
            local ok, gui = pcall(function() return root:FindFirstAncestorOfClass("ScreenGui") end)
            textRoot = (ok and gui) or root
        end
        if textRootConnection then textRootConnection:Disconnect() end
        textRootConnection = textRoot.DescendantAdded:Connect(function(obj)
            if isUiText(obj) then task.defer(trackText, obj) end
        end)
        for _, obj in ipairs(textRoot:GetDescendants()) do if isUiText(obj) then trackText(obj) end end
    end
Mode.slice()
    Mode.applyLanguage = function()
        if Mode.clearLangCache then Mode.clearLangCache() end
        attachTextRoot()
        for obj in pairs(trackedText) do if obj and obj.Parent then refreshTracked(obj) end end
    end
    task.defer(attachTextRoot)
end

Mode.slice()
local Tabs = {
	Test = Window:AddTab("Test", "flask"),
}
Tabs.Config = Tabs.Test

do
	Mode.StatLabels = {}
	Mode.StatOrder = { "Level", "Prestige", "Gold", "Gems", "Missions Played", "Rank" }
	for _, k in ipairs(Mode.StatOrder) do
		Mode.StatLabels[k] = Window:HomeStat(k, k .. ": ?")
	end
end

local Log = Tabs.Test:AddRightGroupbox("Log")
local logLabel = Log:AddLabel("Chưa có thao tác nào", true)
local logCount = 0
local function logEvent(text)
	logCount = logCount + 1
	pcall(function() logLabel:SetText("#" .. logCount .. "  " .. tostring(text)) end)
end

local TG = Tabs.Test:AddLeftGroupbox("Toggle")
TG:AddToggle("TestToggle1", { Text = "Toggle 1 (mặc định tắt)", Default = false,
	Callback = function(v) logEvent("Toggle 1 = " .. tostring(v)) end })
TG:AddToggle("TestToggle2", { Text = "Toggle 2 (mặc định bật)", Default = true,
	Callback = function(v) logEvent("Toggle 2 = " .. tostring(v)) end })
TG:AddToggle("TestToggle3", { Text = "Toggle 3", Default = false,
	Callback = function(v) logEvent("Toggle 3 = " .. tostring(v)) end })

local BG = Tabs.Test:AddLeftGroupbox("Button")
BG:AddButton({ Text = "Nút 1: Notify", Func = function()
	logEvent("Bấm nút 1")
	Library:Notify({ Title = "Test", Description = "Notify từ nút 1", Time = 3 })
end })
BG:AddButton({ Text = "Nút 2: In console", Func = function()
	logEvent("Bấm nút 2")
	print("[Test] nút 2 được bấm")
end })
BG:AddButton({ Text = "Nút 3: Bật hết Toggle", Func = function()
	for i = 1, 3 do
		local t = Toggles["TestToggle" .. i]
		if t then t:SetValue(true) end
	end
	logEvent("Bật hết toggle")
end })
BG:AddButton({ Text = "Nút 4: Tắt hết Toggle", Func = function()
	for i = 1, 3 do
		local t = Toggles["TestToggle" .. i]
		if t then t:SetValue(false) end
	end
	logEvent("Tắt hết toggle")
end })

local SG = Tabs.Test:AddRightGroupbox("Slider")
SG:AddSlider("TestSliderInt", { Text = "Slider số nguyên (0-100)", Default = 50, Min = 0, Max = 100, Rounding = 0,
	Callback = function(v) logEvent("Slider int = " .. tostring(v)) end })
SG:AddSlider("TestSliderFloat", { Text = "Slider thập phân (0-1)", Default = 0.5, Min = 0, Max = 1, Rounding = 2,
	Callback = function(v) logEvent("Slider float = " .. tostring(v)) end })
SG:AddSlider("TestSliderBig", { Text = "Slider lớn (1-1000)", Default = 300, Min = 1, Max = 1000, Rounding = 0,
	Callback = function(v) logEvent("Slider big = " .. tostring(v)) end })

local DG = Tabs.Test:AddLeftGroupbox("Dropdown")
DG:AddDropdown("TestDropSingle", { Text = "Dropdown chọn 1", Values = { "Option A", "Option B", "Option C", "Option D" }, Default = 1,
	Callback = function(v) logEvent("Dropdown 1 = " .. tostring(v)) end })
DG:AddDropdown("TestDropMulti", { Text = "Dropdown chọn nhiều", Values = { "Alpha", "Beta", "Gamma", "Delta", "Epsilon" }, Default = {}, Multi = true,
	Callback = function(v)
		local names = {}
		for k, on in pairs(v) do if on then names[#names + 1] = k end end
		table.sort(names)
		logEvent("Dropdown nhiều = {" .. table.concat(names, ", ") .. "}")
	end })
DG:AddDropdown("TestDropLong", { Text = "Dropdown danh sách dài", Values = (function()
	local t = {}
	for i = 1, 20 do t[i] = "Item " .. i end
	return t
end)(), Default = 1,
	Callback = function(v) logEvent("Dropdown dài = " .. tostring(v)) end })

local IG = Tabs.Test:AddRightGroupbox("Input / Label")
IG:AddInput("TestInput", { Text = "Ô nhập chữ", Default = "", Placeholder = "Gõ gì đó...",
	Callback = function(v) logEvent("Input = '" .. tostring(v) .. "'") end })
IG:AddLabel("Label thường", true)
IG:AddLabel("Label dài để test xuống dòng: Lorem ipsum dolor sit amet, consectetur adipiscing elit, sed do eiusmod tempor.", true)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
ThemeManager:SetFolder("DxZHub")
SaveManager:SetFolder("DxZHub")
SaveManager:BuildConfigSection(Tabs.Config)
