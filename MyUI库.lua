--[[
    =====================================================================
    【UI 库】 MyUI  ·  v1.0.0
    =====================================================================
    文件类型：库（Library）
    作用    ：提供窗口、控件、通知、主题、配置等全部 UI 能力
    说明    ：本文件只包含库本身，不含任何业务逻辑。
              想看怎么调用，去执行同目录的「UI示例_MyUI.lua」。

    一个从零实现的 Roblox Luau UI 库，组件体系对齐 WindUI 的使用习惯：
    窗口 / 标签页 / 分组 / 按钮 / 开关 / 滑块 / 输入框 / 下拉 / 按键绑定
    / 取色器 / 段落 / 代码块 / 分割线 / 通知 / 对话框 / 配置存取。

    · 单文件、零外部资源（图标用字体符号，可自行换成 Lucide 图片）
    · 全部用原生 Instance 绘制，不依赖任何第三方库
    · 加载方式：
        -- 在线
        local MyUI = loadstring(game:HttpGet("你的地址/UI库_MyUI.lua"))()
        -- 本地
        local MyUI = loadstring(readfile("MyUI/UI库_MyUI.lua"))()

    · 最短用法：
        local win = MyUI:CreateWindow({ Title = "我的脚本", Size = UDim2.fromOffset(600, 420) })
        local tab = win:Tab({ Title = "主页", Icon = "home" })
        tab:Button({ Title = "点我", Callback = function() end })
    =====================================================================
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local VERSION = "1.0.0"

--=====================================================================
-- 基础工具
--=====================================================================

local function create(class, props)
	local inst = Instance.new(class)
	props = props or {}
	local parent = props.Parent
	for k, v in next, props do
		if k ~= "Parent" and v ~= nil then
			inst[k] = v
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function corner(inst, radius)
	return create("UICorner", {
		CornerRadius = UDim.new(0, radius or 8),
		Parent = inst,
	})
end

local function stroke(inst, color, thickness, transparency)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0.6,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = inst,
	})
end

local TWEEN_FAST = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TWEEN_MED = TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local TWEEN_SLOW = TweenInfo.new(0.36, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local function tween(inst, info, props)
	local t = TweenService:Create(inst, info, props)
	t:Play()
	return t
end

local function hex(str)
	local ok, c = pcall(Color3.fromHex, str)
	if ok then return c end
	return Color3.new(1, 1, 1)
end

local function toHex(c)
	return string.format("#%02X%02X%02X",
		math.floor(c.R * 255 + 0.5),
		math.floor(c.G * 255 + 0.5),
		math.floor(c.B * 255 + 0.5))
end

local function trim(v, step)
	if step and step > 0 then
		return math.floor((v / step) + 0.5) * step
	end
	return v
end

local function shortNum(v)
	if math.abs(v - math.floor(v)) < 1e-6 then
		return tostring(math.floor(v))
	end
	return string.format("%.2f", v)
end

-- 图标：默认用字体符号，零资源依赖；传 "rbxassetid://xxx" 则直接用图片
local GLYPHS = {
	grid = "▦", home = "⌂", settings = "⚙", search = "⌕", close = "✕",
	minimize = "—", more = "⋯", down = "⌄", up = "⌃", right = "›",
	check = "✓", plus = "+", minus = "−", dot = "●", ring = "○",
	star = "✦", code = "</>", copy = "⧉", player = "☺", shield = "⛨",
	bolt = "ϟ", eye = "◉", palette = "◐", key = "⚿", info = "i",
	warn = "!", trash = "⌫", save = "▣", folder = "▤", sliders = "≡",
	clock = "◷", globe = "◍", refresh = "↻", play = "▶", pause = "❚❚",
	flask = "⚗", cube = "◈", link = "⛓", bell = "♪", lock = "⌑",
}

local function isImageIcon(name)
	return type(name) == "string" and string.find(name, "rbxassetid://", 1, true) == 1
end

local function glyphOf(name)
	if type(name) ~= "string" then return "•" end
	if GLYPHS[name] then return GLYPHS[name] end
	return string.sub(name, 1, 2)
end

local function makeIcon(parent, name, size, color, anchor)
	if not name or name == "" then return nil end
	if isImageIcon(name) then
		return create("ImageLabel", {
			Image = name,
			Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1,
			AnchorPoint = anchor or Vector2.new(0, 0.5),
			ImageColor3 = color or Color3.new(1, 1, 1),
			Parent = parent,
		})
	end
	return create("TextLabel", {
		Text = glyphOf(name),
		Font = Enum.Font.GothamBold,
		TextSize = math.floor(size * 0.86),
		TextColor3 = color or Color3.new(1, 1, 1),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = anchor or Vector2.new(0, 0.5),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Parent = parent,
	})
end

--=====================================================================
-- 主题
--=====================================================================

local Themes = {}

local function defTheme(t)
	t.AccentText = t.Text
	t.StrokeTransparency = t.StrokeTransparency or 0.55
	t.ShadowTransparency = t.ShadowTransparency or 0.72
	Themes[t.Name] = t
	return t
end

defTheme({
	Name = "Midnight",
	Accent = hex("6C8CFF"),
	AccentSoft = hex("242C48"),
	Background = hex("0F1117"),
	Surface = hex("131722"),
	Card = hex("1A1F2E"),
	CardHover = hex("212840"),
	Input = hex("111520"),
	Stroke = hex("2C3448"),
	Text = hex("E8ECF5"),
	SubText = hex("8B95AB"),
	Muted = hex("5C6579"),
	Danger = hex("FF6B6B"),
	Success = hex("45D9A0"),
})

defTheme({
	Name = "Dark",
	Accent = hex("8B5CF6"),
	AccentSoft = hex("2A2140"),
	Background = hex("0B0B10"),
	Surface = hex("111118"),
	Card = hex("17171F"),
	CardHover = hex("1F1F2B"),
	Input = hex("101017"),
	Stroke = hex("2A2A38"),
	Text = hex("EDEDF5"),
	SubText = hex("8C8CA3"),
	Muted = hex("5A5A6E"),
	Danger = hex("FF5D5D"),
	Success = hex("3DDC97"),
})

defTheme({
	Name = "Light",
	Accent = hex("3B6CF6"),
	AccentSoft = hex("E4EBFF"),
	Background = hex("F2F5FB"),
	Surface = hex("FFFFFF"),
	Card = hex("F8FAFE"),
	CardHover = hex("EEF3FE"),
	Input = hex("FFFFFF"),
	Stroke = hex("DCE3F0"),
	Text = hex("1B2436"),
	SubText = hex("6B7689"),
	Muted = hex("9AA3B4"),
	Danger = hex("E5484D"),
	Success = hex("2AA876"),
	StrokeTransparency = 0.05,
	ShadowTransparency = 0.9,
})

defTheme({
	Name = "Rose",
	Accent = hex("FF6FA5"),
	AccentSoft = hex("3A2030"),
	Background = hex("170F16"),
	Surface = hex("1E1420"),
	Card = hex("261927"),
	CardHover = hex("312034"),
	Input = hex("1A1120"),
	Stroke = hex("3A2838"),
	Text = hex("F6EAF2"),
	SubText = hex("AE92A6"),
	Muted = hex("7A6474"),
	Danger = hex("FF6B6B"),
	Success = hex("4BE0B0"),
})

defTheme({
	Name = "Emerald",
	Accent = hex("3DDC97"),
	AccentSoft = hex("16362B"),
	Background = hex("0A1512"),
	Surface = hex("0E1B17"),
	Card = hex("13231D"),
	CardHover = hex("182D25"),
	Input = hex("0B1713"),
	Stroke = hex("1F3A30"),
	Text = hex("E4F5EC"),
	SubText = hex("86A99A"),
	Muted = hex("5C7A6D"),
	Danger = hex("FF6B6B"),
	Success = hex("3DDC97"),
})

local CurrentTheme = Themes.Midnight

--=====================================================================
-- 全局 UI 根节点
--=====================================================================

local function pickGuiParent()
	local ok, hui = pcall(function()
		return gethui and gethui()
	end)
	if ok and hui then return hui end
	return PlayerGui
end

local Root = create("ScreenGui", {
	Name = "MyUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 9999,
	Parent = pickGuiParent(),
})

--=====================================================================
-- 拖拽中央调度：滑块 / 取色器都用它，避免多个 UIS 连接
--=====================================================================

local dragHandler = nil

UserInputService.InputChanged:Connect(function(input)
	if not dragHandler then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch then
		dragHandler(input.Position)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragHandler = nil
	end
end)

local function beginDrag(handler)
	dragHandler = handler
end

--=====================================================================
-- 通用按钮（对话框、通知、小图标按钮共用）
--=====================================================================

local function flatButton(parent, cfg)
	local accent = cfg.Accent or CurrentTheme.Accent
	local primary = cfg.Variant == "Primary"
	local btn = create("TextButton", {
		Name = cfg.Title or "Button",
		Size = cfg.Size or UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = primary and accent or CurrentTheme.Card,
		BackgroundTransparency = primary and 0.05 or 0,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		Parent = parent,
	})
	corner(btn, cfg.Radius or 8)
	if not primary then
		stroke(btn, CurrentTheme.Stroke, 1, CurrentTheme.StrokeTransparency)
	end

	local lbl = create("TextLabel", {
		Text = cfg.Title or "确定",
		Font = Enum.Font.GothamMedium,
		TextSize = cfg.TextSize or 13,
		TextColor3 = primary and Color3.new(1, 1, 1) or CurrentTheme.Text,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = btn,
	})
	if cfg.Icon then
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Position = UDim2.new(0, 26, 0, 0)
		makeIcon(btn, cfg.Icon, 13, lbl.TextColor3, Vector2.new(0, 0.5)).Position =
			UDim2.new(0, 10, 0.5, 0)
	end

	btn.MouseEnter:Connect(function()
		tween(btn, TWEEN_FAST, { BackgroundTransparency = primary and 0 or 0.35 })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, TWEEN_FAST, { BackgroundTransparency = primary and 0.05 or 0 })
	end)
	btn.MouseButton1Click:Connect(function()
		if cfg.Callback then
			task.spawn(cfg.Callback)
		end
	end)
	return btn
end

--=====================================================================
-- Lib 主体
--=====================================================================

local Lib = {}
Lib.Version = VERSION
Lib.Themes = Themes
Lib.Theme = CurrentTheme
Lib.Windows = {}

function Lib:SetTheme(name)
	local t = Themes[name]
	if not t then
		warn("[MyUI] 未知主题: " .. tostring(name))
		return false
	end
	CurrentTheme = t
	Lib.Theme = t
	for _, win in ipairs(Lib.Windows) do
		win.Theme = t
		win:ApplyTheme()
	end
	if Lib.OnThemeChanged then
		task.spawn(Lib.OnThemeChanged, name)
	end
	return true
end

function Lib:GetTheme()
	return CurrentTheme.Name
end

function Lib:GetThemes()
	return Themes
end

function Lib:AddTheme(t)
	if type(t) ~= "table" or not t.Name then return false end
	defTheme(t)
	return true
end

function Lib:OnThemeChange(fn)
	Lib.OnThemeChanged = fn
end

--=====================================================================
-- 通知
--=====================================================================

local notifyHolder
local notifyCount = 0

local function ensureNotifyHolder()
	if notifyHolder and notifyHolder.Parent then
		return notifyHolder
	end
	notifyHolder = create("Frame", {
		Name = "MyUI_Notifications",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.new(0, 320, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 200,
		Parent = Root,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Parent = notifyHolder,
	})
	create("UIPadding", {
		PaddingTop = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		Parent = notifyHolder,
	})
	return notifyHolder
end

function Lib:Notify(cfg)
	if type(cfg) == "string" then
		cfg = { Content = cfg }
	end
	cfg = cfg or {}

	local theme = CurrentTheme
	local holder = ensureNotifyHolder()
	notifyCount = notifyCount + 1

	local card = create("CanvasGroup", {
		Name = "Notify",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = theme.Card,
		GroupTransparency = 1,
		LayoutOrder = -notifyCount,
		Parent = holder,
	})
	corner(card, 10)
	stroke(card, theme.Stroke, 1, theme.StrokeTransparency)

	local scale = create("UIScale", { Scale = 0.96, Parent = card })

	-- 左侧 accent 竖条
	local bar = create("Frame", {
		Size = UDim2.new(0, 3, 0, 18),
		Position = UDim2.new(0, 0, 0, 12),
		BackgroundColor3 = cfg.Color or theme.Accent,
		BorderSizePixel = 0,
		Parent = card,
	})
	corner(bar, 2)

	local body = create("Frame", {
		Size = UDim2.new(1, -24, 0, 0),
		Position = UDim2.new(0, 14, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = card,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 3),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = body,
	})
	create("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 14),
		Parent = body,
	})

	if cfg.Title then
		create("TextLabel", {
			Text = cfg.Title,
			Font = Enum.Font.GothamBold,
			TextSize = 13.5,
			TextColor3 = theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Size = UDim2.new(1, -20, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			Parent = body,
		})
	end

	if cfg.Content and cfg.Content ~= "" then
		create("TextLabel", {
			Text = cfg.Content,
			Font = Enum.Font.Gotham,
			TextSize = 12.5,
			TextColor3 = theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Size = UDim2.new(1, -20, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			Parent = body,
		})
	end

	-- 关闭
	local closeBtn = create("TextButton", {
		Text = "✕",
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = theme.Muted,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(20, 20),
		Position = UDim2.new(1, -8, 0, 8),
		AnchorPoint = Vector2.new(1, 0),
		AutoButtonColor = false,
		Parent = card,
	})

	-- 进度条
	local duration = cfg.Duration or 5
	local progress = create("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		Position = UDim2.new(0, 0, 1, -2),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = cfg.Color or theme.Accent,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Parent = card,
	})
	create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = progress })

	tween(card, TWEEN_MED, { GroupTransparency = 0 })
	tween(scale, TWEEN_MED, { Scale = 1 })
	tween(progress, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
		Size = UDim2.new(0, 0, 0, 2),
	})

	local closed = false
	local function dismiss()
		if closed then return end
		closed = true
		tween(card, TWEEN_FAST, { GroupTransparency = 1 })
		tween(scale, TWEEN_FAST, { Scale = 0.96 })
		task.delay(0.18, function()
			if card then card:Destroy() end
		end)
	end

	closeBtn.MouseButton1Click:Connect(dismiss)
	if cfg.CanClose ~= false then
		task.delay(duration, dismiss)
	end

	return { Close = dismiss }
end

function Lib:SetNotificationPosition(lower)
	local holder = ensureNotifyHolder()
	if lower then
		holder.AnchorPoint = Vector2.new(1, 1)
		holder.Position = UDim2.new(1, 0, 1, 0)
	else
		holder.AnchorPoint = Vector2.new(1, 0)
		holder.Position = UDim2.new(1, 0, 0, 0)
	end
end

--=====================================================================
-- 对话框
--=====================================================================

function Lib:Dialog(cfg)
	cfg = cfg or {}
	local theme = CurrentTheme

	local overlay = create("Frame", {
		Name = "MyUI_Dialog",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 500,
		Parent = Root,
	})

	local card = create("CanvasGroup", {
		Size = UDim2.new(0, cfg.Width or 340, 0, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = theme.Background,
		GroupTransparency = 1,
		ZIndex = 501,
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = overlay,
	})
	corner(card, 14)
	stroke(card, theme.Stroke, 1, theme.StrokeTransparency)
	local scale = create("UIScale", { Scale = 0.94, Parent = card })

	local wrap = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 501,
		Parent = card,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = wrap,
	})
	create("UIPadding", {
		PaddingTop = UDim.new(0, 20),
		PaddingBottom = UDim.new(0, 18),
		PaddingLeft = UDim.new(0, 20),
		PaddingRight = UDim.new(0, 20),
		Parent = wrap,
	})

	create("TextLabel", {
		Text = cfg.Title or "提示",
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		TextColor3 = theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		ZIndex = 501,
		Parent = wrap,
	})

	if cfg.Content then
		create("TextLabel", {
			Text = cfg.Content,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = theme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			LineHeight = 1.25,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = 2,
			ZIndex = 501,
			Parent = wrap,
		})
	end

	local row = create("Frame", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		LayoutOrder = 3,
		ZIndex = 501,
		Parent = wrap,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 8),
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Parent = row,
	})

	local function close()
		tween(card, TWEEN_FAST, { GroupTransparency = 1 })
		tween(scale, TWEEN_FAST, { Scale = 0.94 })
		task.delay(0.16, function()
			overlay:Destroy()
		end)
	end

	local buttons = cfg.Buttons or {
		{ Title = "取消", Variant = "Ghost" },
		{ Title = "确定", Variant = "Primary" },
	}
	for _, b in ipairs(buttons) do
		flatButton(row, {
			Title = b.Title,
			Icon = b.Icon,
			Variant = b.Variant,
			Size = UDim2.fromOffset(b.Width or 88, 32),
			Radius = 8,
			Callback = function()
				if b.Callback then b.Callback() end
				close()
			end,
		})
	end

	tween(card, TWEEN_MED, { GroupTransparency = 0 })
	tween(scale, TWEEN_MED, { Scale = 1 })

	return { Close = close }
end

-- 记录所有窗口
function Lib:Unload()
	for i = #Lib.Windows, 1, -1 do
		pcall(function() Lib.Windows[i]:Destroy() end)
	end
	Lib.Windows = {}
	if Root then
		Root:Destroy()
	end
end

--=====================================================================
-- 窗口
--=====================================================================

local Elements = {}
local Tab = {}
Tab.__index = Tab
local Window = {}
Window.__index = Window

local function makeCtx(tab, parent)
	local counter = { n = 0 }
	return {
		window = tab.Window,
		tab = tab,
		parent = parent or tab.Page,
		next = function()
			counter.n = counter.n + 1
			return counter.n
		end,
	}
end

function Window:Bind(inst, prop, key)
	table.insert(self.Bindings, { inst = inst, prop = prop, key = key })
	inst[prop] = self.Theme[key]
	return inst
end

function Window:Watch(fn)
	table.insert(self.Watches, fn)
	return fn
end

function Window:ApplyTheme()
	local th = self.Theme
	for _, b in ipairs(self.Bindings) do
		if b.inst and b.inst.Parent then
			b.inst[b.prop] = th[b.key]
		end
	end
	for _, tab in ipairs(self.Tabs) do
		tab:Style()
	end
	for _, fn in ipairs(self.Watches) do
		pcall(fn)
	end
	if self.SearchBox then
		self.SearchBox.PlaceholderColor3 = th.Muted
		self.SearchBox.TextColor3 = th.Text
	end
end

function Window:Build()
	local th = self.Theme

	local main = create("Frame", {
		Name = "MyUI_Window",
		Size = self.Size,
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = th.Background,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 10,
		Parent = Root,
	})
	corner(main, 14)
	local mainStroke = stroke(main, th.Stroke, 1, th.StrokeTransparency)
	self:Bind(mainStroke, "Transparency", "StrokeTransparency")
	self:Bind(main, "BackgroundColor3", "Background")
	local mainScale = create("UIScale", { Scale = 1, Parent = main })
	self.Scale = mainScale
	self.Main = main

	-- 顶栏
	local topbar = create("Frame", {
		Name = "Topbar",
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundTransparency = 1,
		Parent = main,
	})
	self.Topbar = topbar
	local topbarBg = create("Frame", {
		Name = "TopbarBg",
		Size = UDim2.new(1, 0, 0, 54),
		BackgroundColor3 = th.Surface,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Parent = topbar,
	})
	self:Bind(topbarBg, "BackgroundColor3", "Surface")

	local iconBox = create("Frame", {
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(0, 16, 0, 14),
		BackgroundColor3 = th.Accent,
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		Parent = topbar,
	})
	corner(iconBox, 7)
	self:Bind(iconBox, "BackgroundColor3", "Accent")
	makeIcon(iconBox, self.Icon, 15, th.Accent, Vector2.new(0.5, 0.5)).Position =
		UDim2.fromScale(0.5, 0.5)
	self.IconBox = iconBox

	local title = create("TextLabel", {
		Text = self.Title,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = th.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -220, 0, 17),
		Position = UDim2.new(0, 52, 0, 12),
		Parent = topbar,
	})
	self:Bind(title, "TextColor3", "Text")
	self.TitleLabel = title

	local sub = create("TextLabel", {
		Text = self.Subtitle,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextColor3 = th.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -220, 0, 13),
		Position = UDim2.new(0, 52, 0, 29),
		Parent = topbar,
	})
	self:Bind(sub, "TextColor3", "SubText")

	-- 标题右侧标签容器
	local tagHolder = create("Frame", {
		Name = "Tags",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -46, 0, 27),
		Size = UDim2.new(0, 0, 0, 22),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = topbar,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 6),
		Parent = tagHolder,
	})
	self.TagHolder = tagHolder

	-- 关闭
	local close = create("TextButton", {
		Text = "✕",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = th.SubText,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(26, 26),
		Position = UDim2.new(1, -12, 0, 14),
		AnchorPoint = Vector2.new(1, 0),
		AutoButtonColor = false,
		Parent = topbar,
	})
	self:Bind(close, "TextColor3", "SubText")
	close.MouseEnter:Connect(function()
		tween(close, TWEEN_FAST, { TextColor3 = self.Theme.Danger })
	end)
	close.MouseLeave:Connect(function()
		tween(close, TWEEN_FAST, { TextColor3 = self.Theme.SubText })
	end)
	close.MouseButton1Click:Connect(function()
		self:Close()
	end)

	-- 侧边栏
	local sidebar = create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 168, 1, -54),
		Position = UDim2.new(0, 0, 0, 54),
		BackgroundColor3 = th.Surface,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Parent = main,
	})
	self:Bind(sidebar, "BackgroundColor3", "Surface")

	local tabScroll = create("ScrollingFrame", {
		Name = "Tabs",
		Size = UDim2.new(1, 0, 1, -46),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 2,
		ScrollBarImageTransparency = 0.6,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = sidebar,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = tabScroll,
	})
	create("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		Parent = tabScroll,
	})
	self.TabScroll = tabScroll

	-- 侧边栏底部版本号
	create("TextLabel", {
		Text = "MyUI " .. VERSION,
		Font = Enum.Font.Gotham,
		TextSize = 10,
		TextColor3 = th.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -20, 0, 14),
		Position = UDim2.new(0, 14, 1, -26),
		Parent = sidebar,
	})

	-- 内容区
	local content = create("Frame", {
		Name = "Content",
		Size = UDim2.new(1, -168, 1, -54),
		Position = UDim2.new(0, 168, 0, 54),
		BackgroundTransparency = 1,
		Parent = main,
	})
	self.Content = content

	local search
	if self.SearchEnabled then
		local searchWrap = create("Frame", {
			Size = UDim2.new(1, -24, 0, 32),
			Position = UDim2.new(0, 14, 0, 12),
			BackgroundColor3 = th.Input,
			BorderSizePixel = 0,
			Parent = content,
		})
		corner(searchWrap, 8)
		self:Bind(searchWrap, "BackgroundColor3", "Input")

		makeIcon(searchWrap, "search", 13, th.Muted, Vector2.new(0, 0.5)).Position =
			UDim2.new(0, 10, 0.5, 0)

		search = create("TextBox", {
			PlaceholderText = "搜索功能…",
			PlaceholderColor3 = th.Muted,
			Text = "",
			TextColor3 = th.Text,
			Font = Enum.Font.Gotham,
			TextSize = 12.5,
			TextXAlignment = Enum.TextXAlignment.Left,
			ClearTextOnFocus = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -34, 1, 0),
			Position = UDim2.new(0, 30, 0, 0),
			Parent = searchWrap,
		})
		search.TextChanged:Connect(function()
			self:SetFilter(search.Text)
		end)
		self.SearchBox = search
	end

	self.PageHolder = create("Frame", {
		Name = "Pages",
		Size = UDim2.new(1, 0, 1, self.SearchEnabled and -56 or 0),
		Position = UDim2.new(0, 0, 0, self.SearchEnabled and 56 or 0),
		BackgroundTransparency = 1,
		Parent = content,
	})

	-- 缩放柄
	if self.Resizable then
		local grip = create("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.new(1, 0, 1, 0),
			AnchorPoint = Vector2.new(1, 1),
			Parent = main,
		})
		for i = 1, 3 do
			create("Frame", {
				Size = UDim2.fromOffset(8 - i * 2, 1.5),
				Position = UDim2.new(1, -6 - (i - 1) * 3, 1, -6 - (i - 1) * 4),
				AnchorPoint = Vector2.new(1, 1),
				BackgroundColor3 = th.SubText,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Parent = grip,
			})
		end

		grip.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				local startSize = main.AbsoluteSize
				local startPos = input.Position
				local conn
				conn = UserInputService.InputChanged:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseMovement
						or i.UserInputType == Enum.UserInputType.Touch then
						local d = i.Position - startPos
						local w = math.max(self.MinSize.X, startSize.X + d.X)
						local h = math.max(self.MinSize.Y, startSize.Y + d.Y)
						main.Size = UDim2.fromOffset(w, h)
					end
				end)
				local endConn
				endConn = UserInputService.InputEnded:Connect(function(i)
					if i.UserInputType == Enum.UserInputType.MouseButton1
						or i.UserInputType == Enum.UserInputType.Touch then
						if conn then conn:Disconnect() end
						if endConn then endConn:Disconnect() end
					end
				end)
			end
		end)
	end

	-- 拖动：顶栏及其可见子元素都要能拖，避免点到文字就拖不动
	local function startWindowDrag(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local startPos = main.Position
		local startInput = input.Position
		local conn
		conn = UserInputService.InputChanged:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseMovement
				or i.UserInputType == Enum.UserInputType.Touch then
				local d = i.Position - startInput
				main.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + d.X,
					startPos.Y.Scale,
					startPos.Y.Offset + d.Y
				)
			end
		end)
		local endConn
		endConn = UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1
				or i.UserInputType == Enum.UserInputType.Touch then
				if conn then conn:Disconnect() end
				if endConn then endConn:Disconnect() end
			end
		end)
	end

	if self.Draggable then
		for _, obj in ipairs({ topbar, topbarBg, iconBox, title, sub, tagHolder }) do
			obj.InputBegan:Connect(startWindowDrag)
		end
	end

	-- 出场/收起时盖住内容做整体淡入淡出
	local fade = create("Frame", {
		Name = "Fade",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = th.Background,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 600,
		Visible = false,
		Parent = main,
	})
	corner(fade, 14)
	self:Bind(fade, "BackgroundColor3", "Background")
	self.Fade = fade
end

function Window:BuildOpenButton()
	local btn = create("TextButton", {
		Name = "MyUI_OpenButton",
		Size = UDim2.fromOffset(48, 48),
		Position = UDim2.new(0, 20, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = self.Theme.Accent,
		BackgroundTransparency = 0.12,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 40,
		Parent = Root,
	})
	corner(btn, 14)
	local openScale = create("UIScale", { Scale = 1, Parent = btn })
	self.OpenScale = openScale
	local st = stroke(btn, self.Theme.Accent, 1, 0.45)
	self:Bind(btn, "BackgroundColor3", "Accent")
	self:Bind(st, "Color", "Accent")
	makeIcon(btn, self.Icon, 20, Color3.new(1, 1, 1), Vector2.new(0.5, 0.5)).Position =
		UDim2.fromScale(0.5, 0.5)
	btn.MouseButton1Click:Connect(function()
		self:Open()
	end)
	btn.MouseEnter:Connect(function()
		tween(btn, TWEEN_FAST, { BackgroundTransparency = 0 })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, TWEEN_FAST, { BackgroundTransparency = 0.12 })
	end)
	self.OpenButton = btn
end

function Window:Open()
	if self.Opened and not self.Closed then return end
	self.Opened = true
	self.Closed = false
	self.Main.Visible = true
	if self.OpenButton then
		self.OpenButton.Visible = false
	end
	if self.Scale then
		self.Scale.Scale = 0.93
		tween(self.Scale, TWEEN_SLOW, { Scale = 1 })
	end
	if self.Fade then
		self.Fade.Visible = true
		self.Fade.BackgroundTransparency = 0.2
		tween(self.Fade, TWEEN_MED, { BackgroundTransparency = 1 })
	end
end

function Window:Close()
	if self.Closed then return end
	self.Closed = true
	if self.Scale then
		tween(self.Scale, TWEEN_FAST, { Scale = 0.95 })
	end
	if self.Fade then
		self.Fade.Visible = true
		self.Fade.BackgroundTransparency = 1
		tween(self.Fade, TWEEN_FAST, { BackgroundTransparency = 0 })
	end
	local token = (self.CloseToken or 0) + 1
	self.CloseToken = token
	task.delay(0.18, function()
		if self.CloseToken ~= token or not self.Closed then return end
		self.Main.Visible = false
		if self.Scale then self.Scale.Scale = 1 end
		if self.Fade then
			self.Fade.Visible = false
			self.Fade.BackgroundTransparency = 1
		end
		if self.OpenButton then
			self.OpenButton.Visible = true
			if self.OpenScale then
				self.OpenScale.Scale = 0.6
				tween(self.OpenScale, TWEEN_MED, { Scale = 1 })
			end
		end
	end)
end

function Window:Toggle()
	if self.Closed then
		self:Open()
	else
		self:Close()
	end
end

function Window:SetTitle(t)
	self.Title = t
	self.TitleLabel.Text = t
end

function Window:Tab(cfg)
	cfg = cfg or {}
	local tab = Tab.new(self, cfg, #self.Tabs + 1)
	table.insert(self.Tabs, tab)
	if #self.Tabs == 1 then
		tab:Select()
	end
	return tab
end

function Window:SelectTab(index)
	local tab = self.Tabs[index]
	if tab then tab:Select() end
end

function Window:Tag(cfg)
	cfg = cfg or {}
	local th = self.Theme
	local pill = create("Frame", {
		Name = "Tag",
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = cfg.Color or th.Accent,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Parent = self.TagHolder,
	})
	corner(pill, 6)
	local lbl = create("TextLabel", {
		Text = cfg.Title or "",
		Font = Enum.Font.GothamBold,
		TextSize = 10.5,
		TextColor3 = cfg.Color or th.Accent,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = pill,
	})
	create("UIPadding", {
		PaddingLeft = UDim.new(0, 7),
		PaddingRight = UDim.new(0, 7),
		Parent = lbl,
	})

	local api = {}
	function api:SetTitle(t)
		lbl.Text = t
	end
	function api:SetColor(c)
		pill.BackgroundColor3 = c
		lbl.TextColor3 = c
	end
	return api
end

function Window:Notify(cfg)
	return Lib:Notify(cfg)
end

function Window:Dialog(cfg)
	return Lib:Dialog(cfg)
end

function Window:SetFilter(text)
	self.FilterText = text
	local q = string.lower(text or "")
	for _, tab in ipairs(self.Tabs) do
		for _, el in ipairs(tab.Elements) do
			if el.Row then
				local match = (q == "" or (el.SearchText and string.find(string.lower(el.SearchText), q, 1, true) ~= nil))
				if el.Kind == "Section" then
					el.Row.Visible = (q == "")
				else
					el.Row.Visible = match
				end
			end
		end
	end
end

function Window:OnDestroy(fn)
	table.insert(self.Cleanups, fn)
	return fn
end

function Window:Register(el)
	if el.Flag then
		self.Flags[el.Flag] = el
	end
end

function Window:GetFlag(flag)
	return self.Flags[flag]
end

function Window:Destroy()
	self.Closed = true
	self.Destroyed = true
	for _, fn in ipairs(self.Cleanups) do
		pcall(fn)
	end
	self.Cleanups = {}
	for _, tab in ipairs(self.Tabs) do
		tab:Destroy()
	end
	if self.Main then self.Main:Destroy() end
	if self.OpenButton then self.OpenButton:Destroy() end
	for i, w in ipairs(Lib.Windows) do
		if w == self then
			table.remove(Lib.Windows, i)
			break
		end
	end
end

function Lib:CreateWindow(cfg)
	cfg = cfg or {}
	local self = setmetatable({}, Window)
	self.Title = cfg.Title or "MyUI"
	self.Subtitle = cfg.Subtitle or cfg.Author or ("v" .. VERSION)
	self.Icon = cfg.Icon or "grid"
	self.Size = cfg.Size or UDim2.fromOffset(600, 420)
	self.MinSize = cfg.MinSize or Vector2.new(460, 300)
	self.Resizable = cfg.Resizable ~= false
	self.Draggable = cfg.Draggable ~= false
	self.SearchEnabled = cfg.Search ~= false
	self.ToggleKey = cfg.ToggleKey
	self.Folder = cfg.ConfigFolder or cfg.Folder or "MyUI"
	self.Theme = CurrentTheme
	self.Bindings = {}
	self.Tabs = {}
	self.Flags = {}
	self.Watches = {}
	self.Cleanups = {}
	self.Elements = {}
	self.Closed = false
	self.FilterText = ""

	self:Build()
	self:BuildOpenButton()
	table.insert(Lib.Windows, self)

	-- 首次出场动画
	self:Open()

	if self.ToggleKey then
		UserInputService.InputBegan:Connect(function(input, processed)
			if processed then return end
			if input.KeyCode == self.ToggleKey then
				self:Toggle()
			end
		end)
	end

	return self
end

--=====================================================================
-- 标签页
--=====================================================================

function Tab.new(win, cfg, index)
	local self = setmetatable({}, Tab)
	self.Window = win
	self.Title = cfg.Title or ("标签 " .. tostring(index))
	self.Icon = cfg.Icon
	self.Desc = cfg.Desc
	self.Index = index
	self.Elements = {}
	self.Selected = false
	self.Locked = cfg.Locked == true

	local th = win.Theme

	-- 侧边栏按钮
	local btn = create("TextButton", {
		Name = "Tab_" .. self.Title,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = th.AccentSoft,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = index,
		Parent = win.TabScroll,
	})
	corner(btn, 8)
	self.TabButton = btn

	local bar = create("Frame", {
		Size = UDim2.new(0, 3, 0, 0),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = th.Accent,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = btn,
	})
	corner(bar, 2)
	self.AccentBar = bar

	local icon = makeIcon(btn, self.Icon, 15, th.SubText, Vector2.new(0, 0.5))
	if icon then
		icon.Position = UDim2.new(0, 13, 0.5, 0)
		self.IconLabel = icon
	end

	local lbl = create("TextLabel", {
		Text = self.Title,
		Font = Enum.Font.GothamMedium,
		TextSize = 12.5,
		TextColor3 = th.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -(self.Icon and 42 or 24), 1, 0),
		Position = UDim2.new(0, self.Icon and 36 or 14, 0, 0),
		Parent = btn,
	})
	self.Label = lbl

	btn.MouseEnter:Connect(function()
		if not self.Selected then
			tween(btn, TWEEN_FAST, { BackgroundTransparency = 0.6 })
			btn.BackgroundColor3 = win.Theme.Card
		end
	end)
	btn.MouseLeave:Connect(function()
		if not self.Selected then
			tween(btn, TWEEN_FAST, { BackgroundTransparency = 1 })
		end
	end)
	btn.MouseButton1Click:Connect(function()
		if not self.Locked then
			self:Select()
		end
	end)

	-- 页面
	local page = create("ScrollingFrame", {
		Name = "Page_" .. self.Title,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = th.SubText,
		ScrollBarImageTransparency = 0.6,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
		Parent = win.PageHolder,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = page,
	})
	create("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 16),
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
		Parent = page,
	})
	self.Page = page
	self.PageScale = create("UIScale", { Scale = 1, Parent = page })
	self.Ctx = makeCtx(self, page)

	self:Style()
	return self
end

function Tab:Style(animate)
	local th = self.Window.Theme
	local sel = self.Selected
	local bg = sel and th.AccentSoft or th.Card
	local bgTrans = sel and 0.15 or 1
	local labelColor = sel and th.Text or th.SubText
	local iconColor = sel and th.Accent or th.SubText
	local barHeight = sel and 16 or 0
	local barTrans = sel and 0 or 1

	self.Label.Font = sel and Enum.Font.GothamBold or Enum.Font.GothamMedium
	self.AccentBar.BackgroundColor3 = th.Accent

	local function tintIcon(icon, color)
		if not icon then return end
		if icon.ClassName == "ImageLabel" then
			icon.ImageColor3 = color
		else
			icon.TextColor3 = color
		end
	end

	if animate then
		tween(self.TabButton, TWEEN_FAST, {
			BackgroundColor3 = bg,
			BackgroundTransparency = bgTrans,
		})
		tween(self.AccentBar, TWEEN_FAST, {
			Size = UDim2.new(0, 3, 0, barHeight),
			BackgroundTransparency = barTrans,
		})
		tween(self.Label, TWEEN_FAST, { TextColor3 = labelColor })
		if self.IconLabel then
			if self.IconLabel.ClassName == "ImageLabel" then
				tween(self.IconLabel, TWEEN_FAST, { ImageColor3 = iconColor })
			else
				tween(self.IconLabel, TWEEN_FAST, { TextColor3 = iconColor })
			end
		end
	else
		self.TabButton.BackgroundColor3 = bg
		self.TabButton.BackgroundTransparency = bgTrans
		self.AccentBar.Size = UDim2.new(0, 3, 0, barHeight)
		self.AccentBar.BackgroundTransparency = barTrans
		self.Label.TextColor3 = labelColor
		tintIcon(self.IconLabel, iconColor)
	end
end

function Tab:Select()
	for _, t in ipairs(self.Window.Tabs) do
		if t.Selected then
			t.Selected = false
			t.Page.Visible = false
			t:Style(true)
		end
	end
	self.Selected = true
	self.Page.Visible = true
	self.Page.ScrollingEnabled = true
	self:Style(true)
	if self.PageScale then
		self.PageScale.Scale = 0.97
		tween(self.PageScale, TWEEN_MED, { Scale = 1 })
	end
	self.Window.CurrentTab = self.Index
	if self.Window.SearchBox then
		self.Window.SearchBox.Text = ""
		self.Window:SetFilter("")
	end
end

function Tab:Section(cfg)
	return Elements.Section(self.Ctx, cfg or {})
end

function Tab:Divider()
	return Elements.Divider(self.Ctx, {})
end

function Tab:Space(h)
	return Elements.Space(self.Ctx, { Height = h or 6 })
end

function Tab:Button(cfg)
	return Elements.Button(self.Ctx, cfg or {})
end

function Tab:Toggle(cfg)
	return Elements.Toggle(self.Ctx, cfg or {})
end

function Tab:Slider(cfg)
	return Elements.Slider(self.Ctx, cfg or {})
end

function Tab:Input(cfg)
	return Elements.Input(self.Ctx, cfg or {})
end

function Tab:Dropdown(cfg)
	return Elements.Dropdown(self.Ctx, cfg or {})
end

function Tab:Keybind(cfg)
	return Elements.Keybind(self.Ctx, cfg or {})
end

function Tab:Colorpicker(cfg)
	return Elements.Colorpicker(self.Ctx, cfg or {})
end

function Tab:Paragraph(cfg)
	return Elements.Paragraph(self.Ctx, cfg or {})
end

function Tab:Code(cfg)
	return Elements.Code(self.Ctx, cfg or {})
end

function Tab:Destroy()
	if self.Page then self.Page:Destroy() end
	if self.TabButton then self.TabButton:Destroy() end
	self.Elements = {}
end

--=====================================================================
-- 元素通用外壳
--=====================================================================

local function rowBase(ctx, opts, height, asButton)
	local win = ctx.window
	local th = win.Theme

	local row = create(asButton and "TextButton" or "Frame", {
		Name = opts.Title or "Row",
		Size = UDim2.new(1, 0, 0, height or 46),
		BackgroundColor3 = th.Card,
		BorderSizePixel = 0,
		LayoutOrder = ctx.next(),
		Text = asButton and "" or nil,
		AutoButtonColor = asButton and false or nil,
		Parent = ctx.parent,
	})
	corner(row, 10)
	local st = stroke(row, th.Stroke, 1, th.StrokeTransparency)
	win:Bind(row, "BackgroundColor3", "Card")
	win:Bind(st, "Transparency", "StrokeTransparency")

	local hasDesc = opts.Desc and opts.Desc ~= ""
	local pad = 14

	if hasDesc then
		local title = create("TextLabel", {
			Text = opts.Title or "",
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = th.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -200, 0, 16),
			Position = UDim2.new(0, pad, 0, 9),
			Parent = row,
		})
		local desc = create("TextLabel", {
			Text = opts.Desc,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextColor3 = th.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -200, 0, 13),
			Position = UDim2.new(0, pad, 0, 26),
			Parent = row,
		})
		win:Bind(title, "TextColor3", "Text")
		win:Bind(desc, "TextColor3", "SubText")
		row.TitleLabel = title
		row.DescLabel = desc
	else
		local title = create("TextLabel", {
			Text = opts.Title or "",
			Font = Enum.Font.GothamMedium,
			TextSize = 13,
			TextColor3 = th.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -200, 0, 16),
			Position = UDim2.new(0, pad, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Parent = row,
		})
		win:Bind(title, "TextColor3", "Text")
		row.TitleLabel = title
	end

	local holder = create("Frame", {
		Name = "Holder",
		Size = UDim2.new(0, 0, 1, 0),
		Position = UDim2.new(1, -pad, 0, 0),
		AnchorPoint = Vector2.new(1, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Parent = row,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
		Parent = holder,
	})

	return row, holder
end

local function hoverRow(ctx, row)
	row.MouseEnter:Connect(function()
		tween(row, TWEEN_FAST, { BackgroundColor3 = ctx.window.Theme.CardHover })
	end)
	row.MouseLeave:Connect(function()
		tween(row, TWEEN_FAST, { BackgroundColor3 = ctx.window.Theme.Card })
	end)
end

local function finish(ctx, el, opts)
	el.Kind = el.Kind or "Element"
	el.Title = opts.Title
	el.Flag = opts.Flag
	el.SearchText = opts.Title
	table.insert(ctx.tab.Elements, el)
	ctx.window:Register(el)
	return el
end

--=====================================================================
-- 元素：Section / Divider / Space
--=====================================================================

function Elements.Section(ctx, opts)
	local th = ctx.window.Theme
	local wrap = create("Frame", {
		Name = "Section",
		Size = UDim2.new(1, 0, 0, opts.Desc and 42 or 26),
		BackgroundTransparency = 1,
		LayoutOrder = ctx.next(),
		Parent = ctx.parent,
	})

	local lbl = create("TextLabel", {
		Text = opts.Title or "分组",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = th.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 16),
		Position = UDim2.new(0, 4, 0, 6),
		Parent = wrap,
	})
	ctx.window:Bind(lbl, "TextColor3", "SubText")

	if opts.Desc then
		local d = create("TextLabel", {
			Text = opts.Desc,
			Font = Enum.Font.Gotham,
			TextSize = 10.5,
			TextColor3 = th.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 13),
			Position = UDim2.new(0, 4, 0, 24),
			Parent = wrap,
		})
		ctx.window:Bind(d, "TextColor3", "Muted")
	end

	return finish(ctx, { Row = wrap, Kind = "Section" }, opts)
end

function Elements.Divider(ctx, opts)
	local th = ctx.window.Theme
	local line = create("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = th.Stroke,
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		LayoutOrder = ctx.next(),
		Parent = ctx.parent,
	})
	ctx.window:Bind(line, "BackgroundColor3", "Stroke")
	return finish(ctx, { Row = line, Kind = "Divider" }, opts)
end

function Elements.Space(ctx, opts)
	local box = create("Frame", {
		Name = "Space",
		Size = UDim2.new(1, 0, 0, opts.Height or 6),
		BackgroundTransparency = 1,
		LayoutOrder = ctx.next(),
		Parent = ctx.parent,
	})
	return finish(ctx, { Row = box, Kind = "Space" }, opts)
end

--=====================================================================
-- 元素：Button
--=====================================================================

function Elements.Button(ctx, opts)
	local win = ctx.window
	local th = win.Theme

	local btn = create("TextButton", {
		Name = opts.Title or "Button",
		Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = th.Card,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = ctx.next(),
		Parent = ctx.parent,
	})
	corner(btn, 10)
	local st = stroke(btn, th.Stroke, 1, th.StrokeTransparency)
	win:Bind(btn, "BackgroundColor3", "Card")
	win:Bind(st, "Transparency", "StrokeTransparency")

	local title = create("TextLabel", {
		Text = opts.Title or "",
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = th.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -60, 0, 16),
		Position = UDim2.new(0, 14, 0.5, opts.Desc and -8 or 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Parent = btn,
	})
	win:Bind(title, "TextColor3", "Text")

	if opts.Desc then
		local desc = create("TextLabel", {
			Text = opts.Desc,
			Font = Enum.Font.Gotham,
			TextSize = 10.5,
			TextColor3 = th.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -60, 0, 13),
			Position = UDim2.new(0, 14, 0.5, 8),
			AnchorPoint = Vector2.new(0, 0.5),
			Parent = btn,
		})
		win:Bind(desc, "TextColor3", "SubText")
	end

	if opts.Icon then
		makeIcon(btn, opts.Icon, 14, th.SubText, Vector2.new(1, 0.5)).Position =
			UDim2.new(1, -14, 0.5, 0)
	else
		makeIcon(btn, "right", 14, th.Muted, Vector2.new(1, 0.5)).Position =
			UDim2.new(1, -14, 0.5, 0)
	end

	local pressScale = create("UIScale", { Scale = 1, Parent = btn })

	btn.MouseEnter:Connect(function()
		tween(btn, TWEEN_FAST, { BackgroundColor3 = win.Theme.CardHover })
	end)
	btn.MouseLeave:Connect(function()
		tween(btn, TWEEN_FAST, { BackgroundColor3 = win.Theme.Card })
		tween(pressScale, TWEEN_SLOW, { Scale = 1 })
	end)
	btn.MouseButton1Down:Connect(function()
		tween(pressScale, TWEEN_FAST, { Scale = 0.98 })
	end)
	btn.MouseButton1Up:Connect(function()
		tween(pressScale, TWEEN_SLOW, { Scale = 1 })
	end)
	btn.MouseButton1Click:Connect(function()
		if opts.Callback then
			task.spawn(opts.Callback)
		end
	end)

	return finish(ctx, {
		Row = btn,
		GetValue = function() return nil end,
		SetValue = function() end,
	}, opts)
end

--=====================================================================
-- 元素：Toggle
--=====================================================================

function Elements.Toggle(ctx, opts)
	local win = ctx.window
	local th = win.Theme
	local row, holder = rowBase(ctx, opts, 46, true)
	hoverRow(ctx, row)

	local value = opts.Default
	if value == nil then value = opts.Value end
	if value == nil then value = false end

	local track = create("Frame", {
		Size = UDim2.fromOffset(38, 21),
		BackgroundColor3 = value and th.Accent or th.Input,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = holder,
	})
	corner(track, 11)
	local trackStroke = stroke(track, th.Stroke, 1, value and 1 or 0.2)

	local thumb = create("Frame", {
		Size = UDim2.fromOffset(15, 15),
		Position = value and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(thumb, 8)

	local el = {
		Row = row,
		Value = value,
	}

	local TWEEN_KNOB = TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local squishToken = 0

	local function paint(v, animate)
		el.Value = v
		local targetPos = v and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
		local targetColor = v and win.Theme.Accent or win.Theme.Input
		if animate then
			squishToken = squishToken + 1
			local token = squishToken
			tween(thumb, TWEEN_KNOB, { Position = targetPos })
			tween(track, TWEEN_KNOB, { BackgroundColor3 = targetColor })
			tween(trackStroke, TWEEN_FAST, { Transparency = v and 1 or 0.2 })
			-- 滑块先横向拉伸再回弹，像 iOS 开关
			tween(thumb, TWEEN_FAST, { Size = UDim2.fromOffset(19, 15) })
			task.delay(0.1, function()
				if token == squishToken and thumb.Parent then
					tween(thumb, TWEEN_FAST, { Size = UDim2.fromOffset(15, 15) })
				end
			end)
		else
			thumb.Position = targetPos
			thumb.Size = UDim2.fromOffset(15, 15)
			track.BackgroundColor3 = targetColor
			trackStroke.Transparency = v and 1 or 0.2
		end
	end

	function el:GetValue()
		return self.Value
	end

	function el:SetValue(v, silent)
		paint(v and true or false, true)
		if not silent and opts.Callback then
			task.spawn(opts.Callback, self.Value)
		end
	end

	local function toggle()
		el:SetValue(not el.Value)
	end

	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			toggle()
		end
	end)
	row.MouseButton1Click:Connect(toggle)

	if win.Watch then
		win:Watch(function()
			paint(el.Value, false)
		end)
	end

	paint(value, false)
	return finish(ctx, el, opts)
end

--=====================================================================
-- 元素：Slider
--=====================================================================

function Elements.Slider(ctx, opts)
	local win = ctx.window
	local th = win.Theme

	local legacy = type(opts.Value) == "table" and opts.Value or nil
	local minV = opts.Min or (legacy and legacy.Min) or 0
	local maxV = opts.Max or (legacy and legacy.Max) or 100
	local defV = opts.Default or (legacy and legacy.Default) or minV
	local step = opts.Step or 1
	local suffix = opts.Suffix or ""

	local row = create("Frame", {
		Name = opts.Title or "Slider",
		Size = UDim2.new(1, 0, 0, 62),
		BackgroundColor3 = th.Card,
		BorderSizePixel = 0,
		LayoutOrder = ctx.next(),
		Parent = ctx.parent,
	})
	corner(row, 10)
	local st = stroke(row, th.Stroke, 1, th.StrokeTransparency)
	win:Bind(row, "BackgroundColor3", "Card")
	win:Bind(st, "Transparency", "StrokeTransparency")

	local title = create("TextLabel", {
		Text = opts.Title or "",
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = th.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -100, 0, 16),
		Position = UDim2.new(0, 14, 0, 12),
		Parent = row,
	})
	win:Bind(title, "TextColor3", "Text")

	local valueLabel = create("TextLabel", {
		Text = "0",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = th.Accent,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 80, 0, 16),
		Position = UDim2.new(1, -14, 0, 12),
		AnchorPoint = Vector2.new(1, 0),
		Parent = row,
	})
	win:Bind(valueLabel, "TextColor3", "Accent")

	local track = create("Frame", {
		Size = UDim2.new(1, -28, 0, 5),
		Position = UDim2.new(0, 14, 1, -18),
		BackgroundColor3 = th.Input,
		BorderSizePixel = 0,
		Parent = row,
	})
	corner(track, 3)
	win:Bind(track, "BackgroundColor3", "Input")

	local fill = create("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = th.Accent,
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(fill, 3)
	win:Bind(fill, "BackgroundColor3", "Accent")

	local thumb = create("Frame", {
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Parent = track,
	})
	corner(thumb, 6)

	local hit = create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		Position = UDim2.new(0, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		Parent = track,
	})

	local el = { Row = row, Value = defV }

	local function apply(v, silent)
		v = math.clamp(trim(v, step), minV, maxV)
		el.Value = v
		local ratio = 0
		if maxV > minV then
			ratio = (v - minV) / (maxV - minV)
		end
		fill.Size = UDim2.new(ratio, 0, 1, 0)
		thumb.Position = UDim2.new(ratio, 0, 0.5, 0)
		valueLabel.Text = shortNum(v) .. suffix
		if not silent and opts.Callback then
			task.spawn(opts.Callback, v)
		end
	end

	function el:GetValue()
		return self.Value
	end

	function el:SetValue(v, silent)
		apply(tonumber(v) or minV, silent)
	end

	local function handleX(x)
		local absX = track.AbsolutePosition.X
		local w = track.AbsoluteSize.X
		if w <= 0 then return end
		local ratio = math.clamp((x - absX) / w, 0, 1)
		apply(minV + ratio * (maxV - minV))
	end

	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			handleX(input.Position.X)
			beginDrag(function(pos)
				handleX(pos.X)
			end)
		end
	end)

	apply(defV, true)
	return finish(ctx, el, opts)
end


--=====================================================================
-- 弹层（下拉菜单 / 取色器共用）
--=====================================================================

local popupLayer = nil

local function closePopup()
	if popupLayer and popupLayer.Parent then
		popupLayer:Destroy()
	end
	popupLayer = nil
end

local function openPopup(w, h, x, y)
	closePopup()
	local th = CurrentTheme
	local layer = create("Frame", {
		Name = "MyUI_Popup",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 300,
		Parent = Root,
	})
	create("TextButton", {
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Parent = layer,
	}).MouseButton1Click:Connect(closePopup)

	local panel = create("Frame", {
		Size = UDim2.fromOffset(w, h),
		Position = UDim2.fromOffset(x, y),
		BackgroundColor3 = th.Surface,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = layer,
	})
	corner(panel, 10)
	stroke(panel, th.Stroke, 1, th.StrokeTransparency)
	local popScale = create("UIScale", { Scale = 0.92, Parent = panel })
	tween(popScale, TWEEN_FAST, { Scale = 1 })
	popupLayer = layer
	return panel
end

--=====================================================================
-- 元素：Input
--=====================================================================

function Elements.Input(ctx, opts)
	local win = ctx.window
	local th = win.Theme
	local row, holder = rowBase(ctx, opts, 46)

	local box = create("Frame", {
		Size = UDim2.fromOffset(opts.Width or 160, 30),
		BackgroundColor3 = th.Input,
		BorderSizePixel = 0,
		Parent = holder,
	})
	corner(box, 8)
	local boxStroke = stroke(box, th.Stroke, 1, 0.5)
	win:Bind(box, "BackgroundColor3", "Input")

	local textbox = create("TextBox", {
		Text = opts.Default or opts.Value or "",
		PlaceholderText = opts.Placeholder or "输入…",
		PlaceholderColor3 = th.Muted,
		TextColor3 = th.Text,
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.new(0, 8, 0, 0),
		Parent = box,
	})
	win:Bind(textbox, "TextColor3", "Text")

	textbox.Focused:Connect(function()
		tween(boxStroke, TWEEN_FAST, { Transparency = 0, Color = win.Theme.Accent })
	end)
	textbox.FocusLost:Connect(function()
		tween(boxStroke, TWEEN_FAST, {
			Transparency = 0.5,
			Color = win.Theme.Stroke,
		})
		if opts.Callback then
			task.spawn(opts.Callback, textbox.Text)
		end
	end)

	local el = { Row = row }
	function el:GetValue()
		return textbox.Text
	end
	function el:SetValue(v, silent)
		textbox.Text = tostring(v or "")
		if not silent and opts.Callback then
			task.spawn(opts.Callback, textbox.Text)
		end
	end

	return finish(ctx, el, opts)
end

--=====================================================================
-- 元素：Dropdown
--=====================================================================

function Elements.Dropdown(ctx, opts)
	local win = ctx.window
	local th = win.Theme
	local options = opts.Options or opts.Values or {}
	local multi = opts.Multi == true
	local row, holder = rowBase(ctx, opts, 46)
	hoverRow(ctx, row)

	local selected
	if multi then
		if type(opts.Default) == "table" then
			selected = {}
			for i, v in ipairs(opts.Default) do selected[i] = v end
		elseif type(opts.Value) == "table" then
			selected = {}
			for i, v in ipairs(opts.Value) do selected[i] = v end
		else
			selected = {}
		end
	else
		selected = opts.Default or opts.Value or options[1]
		if type(selected) == "table" then selected = selected[1] end
	end

	local box = create("TextButton", {
		Size = UDim2.fromOffset(opts.Width or 160, 30),
		BackgroundColor3 = th.Input,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = holder,
	})
	corner(box, 8)
	local boxStroke = stroke(box, th.Stroke, 1, 0.5)
	win:Bind(box, "BackgroundColor3", "Input")

	local valueLabel = create("TextLabel", {
		Text = "",
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextColor3 = th.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -34, 1, 0),
		Position = UDim2.new(0, 9, 0, 0),
		Parent = box,
	})
	win:Bind(valueLabel, "TextColor3", "Text")

	makeIcon(box, "down", 11, th.SubText, Vector2.new(1, 0.5)).Position =
		UDim2.new(1, -9, 0.5, 0)

	local el = { Row = row }

	local function display()
		if multi then
			if #selected == 0 then
				valueLabel.Text = "未选择"
				valueLabel.TextColor3 = win.Theme.Muted
			else
				valueLabel.Text = table.concat(selected, ", ")
				valueLabel.TextColor3 = win.Theme.Text
			end
		else
			valueLabel.Text = tostring(selected or "未选择")
		end
	end

	local function fire()
		if opts.Callback then
			if multi then
				local copy = {}
				for i, v in ipairs(selected) do copy[i] = v end
				task.spawn(opts.Callback, copy)
			else
				task.spawn(opts.Callback, selected)
			end
		end
	end

	local function buildMenu()
		local vp = workspace.CurrentCamera.ViewportSize
		local pos = box.AbsolutePosition
		local size = box.AbsoluteSize
		local menuW = math.max(opts.MenuWidth or 160, size.X)
		local menuH = math.min(#options * 30 + 8, 232)
		local x = math.clamp(pos.X + size.X - menuW, 8, math.max(8, vp.X - menuW - 8))
		local y = pos.Y + size.Y + 6
		if y + menuH > vp.Y - 8 then
			y = math.max(8, pos.Y - menuH - 6)
		end

		local panel = openPopup(menuW, menuH, x, y)
		local scroll = create("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			ScrollBarImageTransparency = 0.5,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = panel,
		})
		create("UIListLayout", {
			Padding = UDim.new(0, 2),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = scroll,
		})
		create("UIPadding", {
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 4),
			Parent = scroll,
		})

		local function isSelected(v)
			if multi then
				return table.find(selected, v) ~= nil
			end
			return selected == v
		end

		for i, opt in ipairs(options) do
			local item = create("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BackgroundColor3 = th.Card,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Size = UDim2.new(1, 0, 0, 28),
				LayoutOrder = i,
				Parent = scroll,
			})
			corner(item, 6)

			local label = create("TextLabel", {
				Text = tostring(opt),
				Font = Enum.Font.Gotham,
				TextSize = 12,
				TextColor3 = isSelected(opt) and th.Text or th.SubText,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
				BackgroundTransparency = 1,
				Size = UDim2.new(1, -30, 1, 0),
				Position = UDim2.new(0, 9, 0, 0),
				Parent = item,
			})

			local check = makeIcon(item, "check", 12, th.Accent, Vector2.new(1, 0.5))
			check.Position = UDim2.new(1, -9, 0.5, 0)
			check.Visible = isSelected(opt)

			item.MouseEnter:Connect(function()
				tween(item, TWEEN_FAST, { BackgroundTransparency = 0, BackgroundColor3 = th.CardHover })
			end)
			item.MouseLeave:Connect(function()
				tween(item, TWEEN_FAST, { BackgroundTransparency = 1 })
			end)
			item.MouseButton1Click:Connect(function()
				if multi then
					local idx = table.find(selected, opt)
					if idx then
						table.remove(selected, idx)
					else
						table.insert(selected, opt)
					end
					check.Visible = isSelected(opt)
					label.TextColor3 = isSelected(opt) and th.Text or th.SubText
					display()
					fire()
				else
					selected = opt
					display()
					closePopup()
					fire()
				end
			end)
		end
	end

	box.MouseButton1Click:Connect(buildMenu)
	box.MouseEnter:Connect(function()
		tween(boxStroke, TWEEN_FAST, { Transparency = 0.15 })
	end)
	box.MouseLeave:Connect(function()
		tween(boxStroke, TWEEN_FAST, { Transparency = 0.5 })
	end)

	function el:GetValue()
		if multi then
			local copy = {}
			for i, v in ipairs(selected) do copy[i] = v end
			return copy
		end
		return selected
	end

	function el:SetValue(v, silent)
		if multi then
			selected = {}
			if type(v) == "table" then
				for i, item in ipairs(v) do selected[i] = item end
			elseif v ~= nil then
				selected = { v }
			end
		else
			selected = v
		end
		display()
		if not silent then fire() end
	end

	display()
	return finish(ctx, el, opts)
end

--=====================================================================
-- 元素：Keybind
--=====================================================================

local MOUSE_KEYS = {
	MouseLeftButton = true,
	MouseRightButton = true,
	MouseMiddleButton = true,
}

local KEY_ALIASES = {
	MouseLeft = "MouseLeftButton",
	LeftClick = "MouseLeftButton",
	MouseRight = "MouseRightButton",
	RightClick = "MouseRightButton",
	MouseMiddle = "MouseMiddleButton",
	MiddleClick = "MouseMiddleButton",
}

local KEY_LABELS = {
	MouseLeftButton = "左键",
	MouseRightButton = "右键",
	MouseMiddleButton = "中键",
	None = "未绑定",
}

local function enumName(v)
	if type(v) == "table" and type(v.Name) == "string" then
		return v.Name
	end
	return nil
end

-- 接受 "F" / "f" / Enum.KeyCode.F / "LeftControl" / "MouseLeft" 等写法
local function normalizeKey(v)
	local name = enumName(v)
	if not name then
		if type(v) == "string" and v ~= "" then
			name = v
		else
			return "None"
		end
	end
	if KEY_ALIASES[name] then
		return KEY_ALIASES[name]
	end
	if MOUSE_KEYS[name] then
		return name
	end
	if #name == 1 then
		return name:upper()
	end
	local ok, items = pcall(function()
		return Enum.KeyCode:GetEnumItems()
	end)
	if ok and type(items) == "table" then
		local lower = name:lower()
		for _, item in ipairs(items) do
			if item.Name:lower() == lower then
				return item.Name
			end
		end
	end
	return name
end

local function keyLabel(key)
	return KEY_LABELS[key] or key
end

local function inputKey(input)
	local kind = input.UserInputType
	if kind == Enum.UserInputType.Keyboard then
		local kc = input.KeyCode
		return kc and kc.Name or nil
	elseif kind == Enum.UserInputType.MouseButton1 then
		return "MouseLeftButton"
	elseif kind == Enum.UserInputType.MouseButton2 then
		return "MouseRightButton"
	elseif kind == Enum.UserInputType.MouseButton3 then
		return "MouseMiddleButton"
	end
	return nil
end

local function inputIsKey(input, key)
	local k = inputKey(input)
	return k ~= nil and k == key
end

function Elements.Keybind(ctx, opts)
	local win = ctx.window
	local th = win.Theme

	local row, holder = rowBase(ctx, opts, 46, true)
	hoverRow(ctx, row)

	local value = normalizeKey(opts.Default or opts.Value or "K")
	local canChange = opts.CanChange ~= false
	local locked = opts.Locked == true
	local picking = false
	local candidate = nil
	local lastDone = 0

	local blacklist = { Escape = true }
	for _, k in ipairs(opts.Blacklist or {}) do
		blacklist[normalizeKey(k)] = true
	end

	local btn = create("TextButton", {
		Size = UDim2.fromOffset(56, 26),
		BackgroundColor3 = th.Input,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = holder,
	})
	corner(btn, 7)
	local btnStroke = stroke(btn, th.Stroke, 1, 0.5)
	win:Bind(btn, "BackgroundColor3", "Input")

	local lbl = create("TextLabel", {
		Text = "",
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextColor3 = th.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -18, 1, 0),
		Parent = btn,
	})
	win:Bind(lbl, "TextColor3", "Text")

	-- 按钮宽度跟着键名长度走，像 WindUI 那样自适应
	local function measure(text)
		local ok, res = pcall(function()
			return game:GetService("TextService"):GetTextSize(
				text, 12, Enum.Font.GothamBold, Vector2.new(400, 100)
			)
		end)
		if ok and type(res) == "table" and res.X then
			return res.X
		end
		local w = 0
		for _, code in utf8.codes(text) do
			if code > 127 then
				w = w + 12
			else
				w = w + 7
			end
		end
		return w
	end

	local function fitWidth()
		local w = measure(lbl.Text) + 24
		if w < 54 then w = 54 end
		if w > 160 then w = 160 end
		tween(btn, TWEEN_FAST, { Size = UDim2.fromOffset(w, 26) })
	end

	local function paint()
		if picking then
			lbl.Text = "..."
			lbl.TextColor3 = win.Theme.Accent
			tween(btnStroke, TWEEN_FAST, { Transparency = 0, Color = win.Theme.Accent })
		else
			lbl.Text = keyLabel(value)
			if locked or value == "None" then
				lbl.TextColor3 = win.Theme.SubText
			else
				lbl.TextColor3 = win.Theme.Text
			end
			tween(btnStroke, TWEEN_FAST, { Transparency = 0.5, Color = win.Theme.Stroke })
		end
		fitWidth()
	end

	local beginConn, endConn

	local function stopCapture()
		if beginConn then
			beginConn:Disconnect()
			beginConn = nil
		end
		if endConn then
			endConn:Disconnect()
			endConn = nil
		end
		candidate = nil
	end

	local function cancel()
		if not picking then return end
		picking = false
		lastDone = os.clock()
		stopCapture()
		paint()
	end

	local function commit()
		local key = candidate
		picking = false
		lastDone = os.clock()
		stopCapture()
		if key and key ~= value then
			local old = value
			value = key
			paint()
			if opts.Changed then
				task.spawn(opts.Changed, key, old)
			end
		else
			paint()
		end
	end

	local function startPicking()
		if locked or picking or not canChange then return end
		picking = true
		candidate = nil
		paint()
		-- 延后一帧再监听，避免把"点进来"的这次鼠标点击当成绑定
		task.defer(function()
			if not picking then return end
			beginConn = UserInputService.InputBegan:Connect(function(input)
				if not picking then return end
				local key = inputKey(input)
				if not key then return end
				if key == "Escape" then
					cancel()
					return
				end
				if blacklist[key] then return end
				candidate = key
			end)
			endConn = UserInputService.InputEnded:Connect(function(input)
				if picking and candidate and inputIsKey(input, candidate) then
					commit()
				end
			end)
		end)
	end

	local function onClick()
		if locked or not canChange then return end
		if picking then
			cancel()
			return
		end
		if lastDone > 0 and os.clock() - lastDone < 0.2 then return end
		startPicking()
	end

	btn.MouseButton1Click:Connect(onClick)
	row.MouseButton1Click:Connect(onClick)

	-- 按到已绑定的键时触发 Callback（与 WindUI 一致：绑定变更不会触发它）
	local pressConn
	pressConn = UserInputService.InputBegan:Connect(function(input, processed)
		if picking or locked or win.Closed then return end
		if not row.Parent then
			if pressConn then pressConn:Disconnect() end
			return
		end
		if opts.IgnoreProcessed ~= false and processed then return end
		local ok, focused = pcall(function()
			return UserInputService:GetFocusedTextBox()
		end)
		if ok and focused then return end
		if inputIsKey(input, value) then
			if opts.Callback then
				task.spawn(opts.Callback, value)
			end
		end
	end)

	win:OnDestroy(function()
		stopCapture()
		if pressConn then
			pressConn:Disconnect()
			pressConn = nil
		end
	end)

	if win.Watch then
		win:Watch(function()
			if picking then
				lbl.TextColor3 = win.Theme.Accent
				btnStroke.Color = win.Theme.Accent
			else
				if locked or value == "None" then
					lbl.TextColor3 = win.Theme.SubText
				else
					lbl.TextColor3 = win.Theme.Text
				end
				btnStroke.Color = win.Theme.Stroke
			end
		end)
	end

	local el = { Row = row, Kind = "Keybind" }

	function el:GetValue()
		return value
	end

	function el:SetValue(v, silent)
		local key = normalizeKey(v)
		if key == value then
			paint()
			return
		end
		local old = value
		value = key
		paint()
		if not silent and opts.Changed then
			task.spawn(opts.Changed, key, old)
		end
	end

	function el:Clear(silent)
		el:SetValue("None", silent)
	end

	function el:Lock(title)
		locked = true
		cancel()
		paint()
		if title then
			lbl.Text = title
			fitWidth()
		end
	end

	function el:Unlock()
		locked = false
		paint()
	end

	function el:IsPicking()
		return picking
	end

	function el:Destroy()
		stopCapture()
		if pressConn then
			pressConn:Disconnect()
			pressConn = nil
		end
		row:Destroy()
	end

	paint()
	return finish(ctx, el, opts)
end

--=====================================================================
-- 元素：Colorpicker
--=====================================================================

function Elements.Colorpicker(ctx, opts)
	local win = ctx.window
	local th = win.Theme
	local row, holder = rowBase(ctx, opts, 46)

	local color = opts.Default or opts.Value or Color3.fromRGB(108, 140, 255)
	local hue, sat, vib = Color3.toHSV(color)

	local swatch = create("TextButton", {
		Size = UDim2.fromOffset(30, 26),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Parent = holder,
	})
	corner(swatch, 7)
	stroke(swatch, Color3.new(1, 1, 1), 1, 0.75)

	local el = { Row = row }

	local function apply(c, silent)
		color = c
		hue, sat, vib = Color3.toHSV(c)
		swatch.BackgroundColor3 = c
		if not silent and opts.Callback then
			task.spawn(opts.Callback, c)
		end
	end

	local function buildPanel()
		local vp = workspace.CurrentCamera.ViewportSize
		local pos = swatch.AbsolutePosition
		local size = swatch.AbsoluteSize
		local w, h = 200, 196
		local x = math.clamp(pos.X + size.X - w, 8, math.max(8, vp.X - w - 8))
		local y = pos.Y + size.Y + 6
		if y + h > vp.Y - 8 then
			y = math.max(8, pos.Y - h - 6)
		end

		local panel = openPopup(w, h, x, y)

		local sv = create("Frame", {
			Size = UDim2.fromOffset(176, 112),
			Position = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Color3.fromHSV(hue, 1, 1),
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Parent = panel,
		})
		corner(sv, 6)

		local white = create("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Parent = sv,
		})
		create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Rotation = 0,
			Parent = white,
		})

		local black = create("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BorderSizePixel = 0,
			Parent = sv,
		})
		create("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Rotation = 90,
			Parent = black,
		})

		local svRing = create("Frame", {
			Size = UDim2.fromOffset(10, 10),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Parent = sv,
			ZIndex = 3,
		})
		corner(svRing, 5)
		stroke(svRing, Color3.new(1, 1, 1), 2, 0.15)

		local hueBar = create("Frame", {
			Size = UDim2.fromOffset(176, 12),
			Position = UDim2.fromOffset(12, 134),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Parent = panel,
		})
		corner(hueBar, 6)

		local keys = {}
		for i = 0, 6 do
			keys[#keys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))
		end
		create("UIGradient", {
			Color = ColorSequence.new(keys),
			Rotation = 0,
			Parent = hueBar,
		})

		local hueRing = create("Frame", {
			Size = UDim2.fromOffset(10, 14),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(hue, 0, 0.5, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Parent = hueBar,
		})
		corner(hueRing, 5)
		stroke(hueRing, Color3.new(0, 0, 0), 1, 0.55)

		local hexLabel = create("TextLabel", {
			Text = toHex(color),
			Font = Enum.Font.Code,
			TextSize = 11.5,
			TextColor3 = CurrentTheme.SubText,
			TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -24, 0, 16),
			Position = UDim2.fromOffset(12, 154),
			Parent = panel,
		})

		local preview = create("Frame", {
			Size = UDim2.fromOffset(52, 18),
			Position = UDim2.fromOffset(136, 152),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = panel,
		})
		corner(preview, 5)
		stroke(preview, CurrentTheme.Stroke, 1, 0.4)

		local function refresh()
			sv.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
			svRing.Position = UDim2.new(sat, 0, 1 - vib, 0)
			hueRing.Position = UDim2.new(hue, 0, 0.5, 0)
			local c = Color3.fromHSV(hue, sat, vib)
			preview.BackgroundColor3 = c
			hexLabel.Text = toHex(c)
			swatch.BackgroundColor3 = c
		end

		local function handleSV(xp, yp)
			local relX = math.clamp((xp - sv.AbsolutePosition.X) / math.max(1, sv.AbsoluteSize.X), 0, 1)
			local relY = math.clamp((yp - sv.AbsolutePosition.Y) / math.max(1, sv.AbsoluteSize.Y), 0, 1)
			sat = relX
			vib = 1 - relY
			refresh()
			apply(Color3.fromHSV(hue, sat, vib))
		end

		local function handleHue(xp)
			local relX = math.clamp((xp - hueBar.AbsolutePosition.X) / math.max(1, hueBar.AbsoluteSize.X), 0, 1)
			hue = relX
			refresh()
			apply(Color3.fromHSV(hue, sat, vib))
		end

		local svHit = create("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 0),
			Parent = sv,
			ZIndex = 4,
		})
		svHit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				handleSV(input.Position.X, input.Position.Y)
				beginDrag(function(p)
					handleSV(p.X, p.Y)
				end)
			end
		end)

		local hueHit = create("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 1, 20),
			Position = UDim2.new(0, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Parent = hueBar,
		})
		hueHit.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch then
				handleHue(input.Position.X)
				beginDrag(function(p)
					handleHue(p.X)
				end)
			end
		end)

		refresh()
	end

	swatch.MouseButton1Click:Connect(buildPanel)

	function el:GetValue()
		return toHex(color)
	end

	function el:SetValue(v, silent)
		local c = color
		if type(v) == "string" then
			c = hex(v)
		elseif typeof(v) == "Color3" then
			c = v
		end
		apply(c, silent)
	end

	return finish(ctx, el, opts)
end

--=====================================================================
-- 元素：Paragraph / Code
--=====================================================================

function Elements.Paragraph(ctx, opts)
	local win = ctx.window
	local th = win.Theme

	local row = create("Frame", {
		Name = "Paragraph",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = th.Card,
		BorderSizePixel = 0,
		LayoutOrder = ctx.next(),
		Parent = ctx.parent,
	})
	corner(row, 10)
	local st = stroke(row, th.Stroke, 1, th.StrokeTransparency)
	win:Bind(row, "BackgroundColor3", "Card")
	win:Bind(st, "Transparency", "StrokeTransparency")

	create("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})
	create("UIPadding", {
		PaddingTop = UDim.new(0, 12),
		PaddingBottom = UDim.new(0, 12),
		PaddingLeft = UDim.new(0, 14),
		PaddingRight = UDim.new(0, 14),
		Parent = row,
	})

	local title = create("TextLabel", {
		Text = opts.Title or "",
		Font = Enum.Font.GothamBold,
		TextSize = 12.5,
		TextColor3 = th.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
		Parent = row,
	})
	win:Bind(title, "TextColor3", "Text")

	local body = create("TextLabel", {
		Text = opts.Body or opts.Content or opts.Desc or "",
		Font = Enum.Font.Gotham,
		TextSize = 11.5,
		TextColor3 = th.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		LineHeight = 1.2,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = row,
	})
	win:Bind(body, "TextColor3", "SubText")

	local el = { Row = row }
	function el:GetValue() return nil end
	function el:SetValue() end
	function el:SetBody(t) body.Text = t end
	function el:SetTitle(t) title.Text = t end

	return finish(ctx, el, opts)
end

function Elements.Code(ctx, opts)
	local win = ctx.window
	local th = win.Theme

	local row = create("Frame", {
		Name = "Code",
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = th.Card,
		BorderSizePixel = 0,
		LayoutOrder = ctx.next(),
		Parent = ctx.parent,
	})
	corner(row, 10)
	local st = stroke(row, th.Stroke, 1, th.StrokeTransparency)
	win:Bind(row, "BackgroundColor3", "Card")
	win:Bind(st, "Transparency", "StrokeTransparency")

	create("UIPadding", {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		Parent = row,
	})

	create("UIListLayout", {
		Padding = UDim.new(0, 7),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = row,
	})

	local header = create("Frame", {
		Size = UDim2.new(1, 0, 0, 16),
		BackgroundTransparency = 1,
		LayoutOrder = 1,
		Parent = row,
	})

	create("TextLabel", {
		Text = opts.Title or "代码",
		Font = Enum.Font.GothamBold,
		TextSize = 11.5,
		TextColor3 = th.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -46, 1, 0),
		Parent = header,
	})

	local copyBtn = create("TextButton", {
		Text = "复制",
		Font = Enum.Font.GothamMedium,
		TextSize = 10.5,
		TextColor3 = th.Accent,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 40, 1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		AnchorPoint = Vector2.new(1, 0),
		AutoButtonColor = false,
		Parent = header,
	})

	local code = create("TextLabel", {
		Text = opts.Code or "",
		Font = Enum.Font.Code,
		TextSize = 11.5,
		TextColor3 = th.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextWrapped = true,
		LineHeight = 1.2,
		BackgroundColor3 = th.Input,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 2,
		Parent = row,
	})
	corner(code, 6)
	create("UIPadding", {
		PaddingTop = UDim.new(0, 7),
		PaddingBottom = UDim.new(0, 7),
		PaddingLeft = UDim.new(0, 9),
		PaddingRight = UDim.new(0, 9),
		Parent = code,
	})
	win:Bind(code, "BackgroundColor3", "Input")
	win:Bind(code, "TextColor3", "Text")

	copyBtn.MouseButton1Click:Connect(function()
		if setclipboard then
			setclipboard(opts.Code or "")
			copyBtn.Text = "已复制"
			task.delay(1.2, function()
				copyBtn.Text = "复制"
			end)
		else
			Lib:Notify({ Title = "复制失败", Content = "执行器不支持 setclipboard", Duration = 3 })
		end
	end)

	local el = { Row = row }
	function el:GetValue() return nil end
	function el:SetValue() end

	return finish(ctx, el, opts)
end

--=====================================================================
-- 配置存取
--=====================================================================

local function configPath(win, name)
	return "MyUI/" .. tostring(win.Folder) .. "/" .. tostring(name) .. ".json"
end

function Window:SaveConfig(name)
	name = name or "default"
	if not (writefile and isfolder and makefolder) then
		return false, "执行器不支持文件读写"
	end
	local data = {}
	for flag, el in pairs(self.Flags) do
		if el.GetValue then
			local ok, v = pcall(el.GetValue, el)
			if ok and v ~= nil then
				data[flag] = v
			end
		end
	end
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if not ok then
		return false, "序列化失败"
	end

	pcall(function()
		if not isfolder("MyUI") then makefolder("MyUI") end
		if not isfolder("MyUI/" .. self.Folder) then makefolder("MyUI/" .. self.Folder) end
	end)

	local ok2 = pcall(writefile, configPath(self, name), encoded)
	if not ok2 then
		return false, "写入失败"
	end
	return true, #encoded
end

function Window:LoadConfig(name)
	name = name or "default"
	if not (isfile and readfile) then
		return false, "执行器不支持文件读取"
	end
	local path = configPath(self, name)
	local exists = false
	pcall(function() exists = isfile(path) end)
	if not exists then
		return false, "配置不存在"
	end
	local ok, raw = pcall(readfile, path)
	if not ok or type(raw) ~= "string" then
		return false, "读取失败"
	end
	local ok2, data = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok2 or type(data) ~= "table" then
		return false, "解析失败"
	end

	for flag, v in pairs(data) do
		local el = self.Flags[flag]
		if el and el.SetValue then
			pcall(el.SetValue, el, v, true)
		end
	end
	return true
end

function Window:DeleteConfig(name)
	name = name or "default"
	if not delfile then return false, "不支持删除" end
	local ok = pcall(delfile, configPath(self, name))
	return ok
end

function Window:ListConfigs()
	if not (listfiles and isfolder) then return {} end
	local dir = "MyUI/" .. self.Folder
	local exists = false
	pcall(function() exists = isfolder(dir) end)
	if not exists then return {} end
	local out = {}
	local ok, files = pcall(listfiles, dir)
	if ok and type(files) == "table" then
		for _, f in ipairs(files) do
			local n = string.match(f, "([^/\\]+)%.json$")
			if n then table.insert(out, n) end
		end
	end
	table.sort(out)
	return out
end

return Lib

