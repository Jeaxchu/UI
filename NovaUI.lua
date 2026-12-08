--[[
	NovaUI v2  -  clean, modern Roblox UI library (Luau)

	LOAD
	  local UILibrary = loadstring(game:HttpGet("https://raw.githubusercontent.com/Jeaxchu/UI/refs/heads/main/NovaUI.lua"))()
	  -- or, as a ModuleScript in ReplicatedStorage:
	  local UILibrary = require(game.ReplicatedStorage.NovaUI)

	USAGE
	  local Tabs = UILibrary.Load("My GUI", {Subtitle=, Theme="Dark", Accent=Color3, ToggleKey=Enum.KeyCode.RightShift, Size=Vector2.new(640, 430)})
	  local Page = Tabs.AddPage("Main", true, "🏠")          -- (Title, SearchBar, Icon: emoji or rbxassetid://)

	  Page.AddSection("Header")   Page.AddDivider()   Page.AddLabel("Text")
	  Page.AddButton("Text", function() end, "Primary" | "Secondary" | "Danger")
	  Page.AddButtonRow({ {Text="A", Callback=fn}, {Text="B", Style="Primary", Callback=fn} })
	  Page.AddToggle("Text", false, function(on) end)
	  Page.AddCheckbox("Text", false, function(on) end)
	  Page.AddSlider("Text", {Min=0, Max=100, Def=50, Increment=1, Suffix=""}, function(v) end)
	  Page.AddDropdown("Text", {"A", "B", "C", Multipleselection=false, Default="A"}, function(choice_or_list) end)
	  Page.AddColourPicker("Text", Color3.fromRGB(255,255,255), function(color) end)
	  Page.AddInput("Text", "placeholder", function(text, enterPressed) end, numeric?)
	  Page.AddKeybind("Text", Enum.KeyCode.Q, function() end, function(newKey) end)
	  Page.AddProgress("Text", 0.5)

	  Tabs.AddSettingsPage()                                  -- theme, accent, toggle key, size, config, close
	  Tabs.Notify({Title=, Content=, Type="Info"|"Success"|"Warning"|"Error", Duration=})
	  Tabs.Dialog({Title=, Content=, Buttons={{Text=, Style=, Callback=}}})
	  Tabs.Show() Tabs.Hide() Tabs.Toggle() Tabs.Close() Tabs.Destroy()
	  Tabs.SetMinimized(bool) Tabs.Resize(w, h) Tabs.SetToggleKey(key) Tabs.SetTitle(title, subtitle)
	  Tabs.GetConfig() Tabs.LoadConfig(t) Tabs.ExportConfig() Tabs.ImportConfig(json)
	  UILibrary.SetTheme("Dark"|"Midnight"|"Ocean"|"Forest"|"Rose"|"Sunset"|"Light")  UILibrary.SetAccent(Color3)

	Every Add* returns a control with :Set() / :Get() where that makes sense.
	Dot calls and colon calls both work.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

local NovaUI = {}
NovaUI.Version = "2.0.0"

local FONT = Enum.Font.Gotham
local FONT_MED = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

---------------------------------------------------------------------
-- Themes
---------------------------------------------------------------------

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function theme(t)
	t.Success = t.Success or rgb(34, 197, 94)
	t.Warning = t.Warning or rgb(245, 158, 11)
	t.Error = t.Error or rgb(239, 68, 68)
	return t
end

NovaUI.Themes = {
	Dark = theme({
		Background = rgb(13, 14, 19), Sidebar = rgb(17, 18, 25), Element = rgb(23, 25, 33),
		ElementHover = rgb(30, 32, 43), Field = rgb(15, 16, 22), Stroke = rgb(40, 43, 56),
		Text = rgb(236, 238, 245), SubText = rgb(138, 143, 163),
		Accent = rgb(124, 92, 255), Accent2 = rgb(56, 189, 248),
	}),
	Midnight = theme({
		Background = rgb(6, 6, 10), Sidebar = rgb(10, 10, 16), Element = rgb(16, 16, 25),
		ElementHover = rgb(22, 22, 34), Field = rgb(8, 8, 13), Stroke = rgb(32, 32, 50),
		Text = rgb(236, 236, 248), SubText = rgb(130, 130, 160),
		Accent = rgb(139, 92, 246), Accent2 = rgb(236, 72, 153),
	}),
	Ocean = theme({
		Background = rgb(9, 16, 26), Sidebar = rgb(12, 22, 35), Element = rgb(17, 31, 48),
		ElementHover = rgb(23, 41, 62), Field = rgb(10, 19, 30), Stroke = rgb(34, 57, 84),
		Text = rgb(232, 242, 252), SubText = rgb(128, 156, 184),
		Accent = rgb(56, 189, 248), Accent2 = rgb(45, 212, 191),
	}),
	Forest = theme({
		Background = rgb(11, 17, 14), Sidebar = rgb(15, 23, 19), Element = rgb(21, 32, 26),
		ElementHover = rgb(28, 42, 35), Field = rgb(12, 19, 15), Stroke = rgb(40, 60, 49),
		Text = rgb(232, 245, 237), SubText = rgb(134, 164, 146),
		Accent = rgb(74, 222, 128), Accent2 = rgb(45, 212, 191),
	}),
	Rose = theme({
		Background = rgb(19, 12, 16), Sidebar = rgb(25, 15, 20), Element = rgb(33, 21, 28),
		ElementHover = rgb(43, 28, 37), Field = rgb(21, 13, 18), Stroke = rgb(64, 40, 53),
		Text = rgb(250, 238, 243), SubText = rgb(172, 142, 155),
		Accent = rgb(244, 63, 120), Accent2 = rgb(251, 146, 60),
	}),
	Sunset = theme({
		Background = rgb(21, 13, 11), Sidebar = rgb(27, 17, 14), Element = rgb(36, 22, 18),
		ElementHover = rgb(47, 29, 24), Field = rgb(23, 14, 12), Stroke = rgb(70, 44, 36),
		Text = rgb(252, 240, 232), SubText = rgb(178, 146, 130),
		Accent = rgb(251, 146, 60), Accent2 = rgb(244, 63, 94),
	}),
	Light = theme({
		Background = rgb(244, 245, 250), Sidebar = rgb(255, 255, 255), Element = rgb(255, 255, 255),
		ElementHover = rgb(246, 247, 252), Field = rgb(238, 240, 246), Stroke = rgb(222, 225, 236),
		Text = rgb(24, 24, 36), SubText = rgb(110, 115, 138),
		Accent = rgb(99, 102, 241), Accent2 = rgb(14, 165, 233),
	}),
}
NovaUI.ThemeOrder = { "Dark", "Midnight", "Ocean", "Forest", "Rose", "Sunset", "Light" }

-- the live theme every element reads from
local T = table.clone(NovaUI.Themes.Dark)
local currentThemeName = "Dark"
NovaUI.Theme = T

---------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------

local function tween(obj, t, props, style, dir)
	if t <= 0 then
		for k, v in pairs(props) do
			obj[k] = v
		end
		return nil
	end
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(t, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

-- theme registry: painted props + re-render hooks + accent gradients
local painted, hooks, gradients, tracked = {}, {}, {}, {}

local function track(inst)
	if tracked[inst] then return end
	tracked[inst] = true
	inst.Destroying:Connect(function()
		painted[inst], hooks[inst], gradients[inst], tracked[inst] = nil, nil, nil, nil
	end)
end

local function paint(inst, prop, key)
	inst[prop] = T[key]
	track(inst)
	painted[inst] = painted[inst] or {}
	painted[inst][prop] = key
	return inst
end

local function onTheme(inst, fn)
	track(inst)
	hooks[inst] = hooks[inst] or {}
	table.insert(hooks[inst], fn)
end

local function accentSequence()
	return ColorSequence.new(T.Accent, T.Accent2)
end

local function refreshTheme()
	for inst, props in pairs(painted) do
		local goal = {}
		for prop, key in pairs(props) do
			goal[prop] = T[key]
		end
		tween(inst, 0.3, goal, Enum.EasingStyle.Quad)
	end
	for g in pairs(gradients) do
		g.Color = accentSequence()
	end
	for _, fns in pairs(hooks) do
		for _, fn in ipairs(fns) do
			task.spawn(fn)
		end
	end
end

local function create(className, props, children)
	local inst = Instance.new(className)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	if inst:IsA("TextButton") then
		inst.Text = ""
		inst.AutoButtonColor = false
	end
	local parent, paints
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		elseif k == "Paint" then
			paints = v
		else
			inst[k] = v
		end
	end
	if paints then
		for prop, key in pairs(paints) do
			paint(inst, prop, key)
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function label(props)
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or FONT
	props.TextSize = props.TextSize or 13
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return create("TextLabel", props)
end

local function round(parent, radius)
	return create("UICorner", {
		CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0),
		Parent = parent,
	})
end

local function addStroke(parent, key, transparency, thickness)
	return create("UIStroke", {
		Transparency = transparency or 0,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Paint = { Color = key },
		Parent = parent,
	})
end

local function addPadding(parent, top, bottom, left, right)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, top),
		PaddingBottom = UDim.new(0, bottom or top),
		PaddingLeft = UDim.new(0, left or top),
		PaddingRight = UDim.new(0, right or left or top),
		Parent = parent,
	})
end

local function addGradient(parent, rotation)
	local g = create("UIGradient", {
		Color = accentSequence(),
		Rotation = rotation or 0,
		Parent = parent,
	})
	track(g)
	gradients[g] = true
	return g
end

local function safeCall(fn, ...)
	if typeof(fn) ~= "function" then return end
	local args = table.pack(...)
	task.spawn(function()
		local ok, err = pcall(fn, table.unpack(args, 1, args.n))
		if not ok then
			warn("[NovaUI] callback error: " .. tostring(err))
		end
	end)
end

-- lets every function work with both Obj.Method(...) and Obj:Method(...)
local function bind(obj, fn)
	return function(first, ...)
		if first == obj then
			return fn(...)
		end
		return fn(first, ...)
	end
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function isMove(input)
	return input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
end

local function toColor3(v)
	if typeof(v) == "Color3" then
		return v
	elseif type(v) == "table" then
		return Color3.fromRGB(v[1] or v.R or 255, v[2] or v.G or 255, v[3] or v.B or 255)
	elseif type(v) == "string" then
		local ok, c = pcall(Color3.fromHex, (v:gsub("#", "")))
		if ok then return c end
	end
	return WHITE
end

-- chevron drawn from two bars (no image assets needed)
local CHEVRON = {
	down  = { { UDim2.new(0.5, -2, 0.5, 0), 45 }, { UDim2.new(0.5, 2, 0.5, 0), -45 } },
	up    = { { UDim2.new(0.5, -2, 0.5, 0), -45 }, { UDim2.new(0.5, 2, 0.5, 0), 45 } },
	right = { { UDim2.new(0.5, 0, 0.5, -2), 45 }, { UDim2.new(0.5, 0, 0.5, 2), -45 } },
}

local function makeChevron(parent, colorKey, dir)
	local holder = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		BackgroundTransparency = 1,
		Parent = parent,
	})
	local bars = {}
	for i = 1, 2 do
		bars[i] = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(7, 2),
			Paint = colorKey and { BackgroundColor3 = colorKey } or nil,
			Parent = holder,
		})
		round(bars[i])
	end
	local function set(d, animate)
		local layout = CHEVRON[d]
		for i = 1, 2 do
			tween(bars[i], animate and 0.3 or 0, { Position = layout[i][1], Rotation = layout[i][2] })
		end
	end
	set(dir or "down", false)
	return holder, set, bars
end

local function ripple(button, color)
	local mouse = UserInputService:GetMouseLocation()
	local abs = button.AbsolutePosition
	local size = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2.2
	local circle = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mouse.X - abs.X, mouse.Y - abs.Y),
		Size = UDim2.fromOffset(0, 0),
		BackgroundColor3 = color or WHITE,
		BackgroundTransparency = 0.86,
		ZIndex = button.ZIndex + 5,
		Parent = button,
	})
	round(circle)
	tween(circle, 0.55, { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1 })
	task.delay(0.6, function()
		circle:Destroy()
	end)
end

-- Secondary / Primary / Danger look for any TextButton
local function buttonVisual(btn, style, textLabel, glyphs)
	glyphs = glyphs or {}
	style = style or "Secondary"
	local st = create("UIStroke", {
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = btn,
	})
	local grad
	if style == "Primary" then
		grad = addGradient(btn, 0)
	end
	local function render(hover)
		local t = 0.2
		local fg
		if style == "Primary" then
			tween(btn, t, { BackgroundColor3 = WHITE, BackgroundTransparency = hover and 0.12 or 0 })
			st.Transparency = 1
			fg = WHITE
		elseif style == "Danger" then
			tween(btn, t, { BackgroundColor3 = T.Error, BackgroundTransparency = hover and 0.72 or 0.85 })
			st.Color = T.Error
			tween(st, t, { Transparency = hover and 0.2 or 0.55 })
			fg = T.Error
		else
			tween(btn, t, { BackgroundColor3 = hover and T.ElementHover or T.Element, BackgroundTransparency = 0 })
			st.Color = T.Stroke
			tween(st, t, { Transparency = hover and 0 or 0.35 })
			fg = nil
		end
		if textLabel then
			textLabel.TextColor3 = fg or T.Text
		end
		for _, g in ipairs(glyphs) do
			g.BackgroundColor3 = fg or T.SubText
		end
	end
	render(false)
	btn.MouseEnter:Connect(function() render(true) end)
	btn.MouseLeave:Connect(function() render(false) end)
	onTheme(btn, function() render(false) end)
	return render, grad
end

---------------------------------------------------------------------
-- Global theme API
---------------------------------------------------------------------

NovaUI.SetTheme = bind(NovaUI, function(t)
	if type(t) == "string" then
		local preset = NovaUI.Themes[t]
		if not preset then
			warn("[NovaUI] unknown theme: " .. t)
			return
		end
		for k, v in pairs(preset) do
			T[k] = v
		end
		currentThemeName = t
	elseif type(t) == "table" then
		for k, v in pairs(t) do
			T[k] = v
		end
	end
	refreshTheme()
end)

NovaUI.SetAccent = bind(NovaUI, function(c, c2)
	c = toColor3(c)
	T.Accent = c
	if c2 then
		T.Accent2 = toColor3(c2)
	else
		local h, s, v = c:ToHSV()
		T.Accent2 = Color3.fromHSV((h + 0.13) % 1, math.clamp(s * 0.85, 0, 1), math.clamp(v * 1.05 + 0.05, 0, 1))
	end
	refreshTheme()
end)

NovaUI.GetTheme = bind(NovaUI, function()
	return currentThemeName, T
end)

---------------------------------------------------------------------
-- Window
---------------------------------------------------------------------

local windows = {}

NovaUI.Load = bind(NovaUI, function(title, options)
	title = tostring(title or "NovaUI")
	if typeof(options) == "string" then
		options = { Subtitle = options }
	end
	options = options or {}

	if options.Theme then
		NovaUI.SetTheme(options.Theme)
	end
	if options.Accent then
		NovaUI.SetAccent(options.Accent, options.Accent2)
	end

	local toggleKey = options.ToggleKey or Enum.KeyCode.RightShift
	local size
	if typeof(options.Size) == "Vector2" then
		size = options.Size
	elseif typeof(options.Size) == "UDim2" then
		size = Vector2.new(options.Size.X.Offset, options.Size.Y.Offset)
	else
		size = Vector2.new(640, 430)
	end
	local defaultSize = size
	local HEADER_H = 58

	local guiName = "NovaUI_" .. title
	if windows[guiName] then
		windows[guiName].Destroy()
	end

	local Tabs = { Pages = {} }
	windows[guiName] = Tabs

	local connections = {}
	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(connections, c)
		return c
	end

	local flags = {}
	local function reg(kind, text, obj)
		flags[tostring(text)] = { kind = kind, obj = obj }
		return obj
	end

	local ScreenGui = create("ScreenGui", {
		Name = guiName,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 100,
		Parent = LocalPlayer:WaitForChild("PlayerGui"),
	})

	local Holder = create("Frame", {
		Name = "Holder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size.X, size.Y),
		BackgroundTransparency = 1,
		Parent = ScreenGui,
	})
	local WindowScale = create("UIScale", { Scale = 0.9, Parent = Holder })

	create("ImageLabel", {
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 6),
		Size = UDim2.new(1, 70, 1, 70),
		BackgroundTransparency = 1,
		Image = "rbxassetid://6014261993",
		ImageColor3 = BLACK,
		ImageTransparency = 0.4,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		ZIndex = 0,
		Parent = Holder,
	})

	local Main = create("Frame", {
		Name = "Main",
		Size = UDim2.fromScale(1, 1),
		ClipsDescendants = true,
		ZIndex = 1,
		Paint = { BackgroundColor3 = "Background" },
		Parent = Holder,
	})
	round(Main, 12)
	addStroke(Main, "Stroke", 0)

	-- Sidebar ---------------------------------------------------------
	local Sidebar = create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 184, 1, 0),
		Paint = { BackgroundColor3 = "Sidebar" },
		Parent = Main,
	})
	round(Sidebar, 12)
	create("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 12, 1, 0),
		Paint = { BackgroundColor3 = "Sidebar" },
		Parent = Sidebar,
	})
	create("Frame", {
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 1, 1, 0),
		Paint = { BackgroundColor3 = "Stroke" },
		Parent = Sidebar,
	})

	local Brand = create("Frame", {
		Name = "Brand",
		Size = UDim2.new(1, 0, 0, 64),
		BackgroundTransparency = 1,
		Active = true,
		Parent = Sidebar,
	})
	local Logo = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = WHITE,
		Parent = Brand,
	})
	round(Logo, 9)
	addGradient(Logo, 45)
	local LogoLetter = label({
		Size = UDim2.fromScale(1, 1),
		Text = string.upper(title:sub(1, 1)),
		Font = FONT_BOLD,
		TextSize = 16,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = Logo,
	})
	local TitleLabel = label({
		Position = UDim2.new(0, 58, 0, 15),
		Size = UDim2.new(1, -66, 0, 18),
		Text = title,
		Font = FONT_BOLD,
		TextSize = 15,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Paint = { TextColor3 = "Text" },
		Parent = Brand,
	})
	local SubtitleLabel = label({
		Position = UDim2.new(0, 58, 0, 34),
		Size = UDim2.new(1, -66, 0, 14),
		Text = options.Subtitle or ("NovaUI v" .. NovaUI.Version),
		TextSize = 12,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Paint = { TextColor3 = "SubText" },
		Parent = Brand,
	})

	local MenuLabel = label({
		Position = UDim2.new(0, 18, 0, 70),
		Size = UDim2.new(1, -36, 0, 12),
		Text = "MENU",
		Font = FONT_BOLD,
		TextSize = 10,
		TextTransparency = 0.35,
		Paint = { TextColor3 = "SubText" },
		Parent = Sidebar,
	})

	local TabList = create("ScrollingFrame", {
		Name = "Tabs",
		Position = UDim2.new(0, 0, 0, 88),
		Size = UDim2.new(1, 0, 1, -152),
		BackgroundTransparency = 1,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = Sidebar,
	})
	addPadding(TabList, 2, 2, 10, 10)
	create("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = TabList,
	})

	local Footer = create("Frame", {
		Name = "Footer",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 10, 1, -10),
		Size = UDim2.new(1, -20, 0, 48),
		Paint = { BackgroundColor3 = "Element" },
		Parent = Sidebar,
	})
	round(Footer, 10)
	addStroke(Footer, "Stroke", 0.4)
	local Avatar = create("ImageLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 9, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		Paint = { BackgroundColor3 = "Stroke" },
		Parent = Footer,
	})
	round(Avatar)
	label({
		Position = UDim2.new(0, 48, 0, 9),
		Size = UDim2.new(1, -56, 0, 15),
		Text = LocalPlayer.DisplayName,
		Font = FONT_MED,
		TextSize = 13,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Paint = { TextColor3 = "Text" },
		Parent = Footer,
	})
	label({
		Position = UDim2.new(0, 48, 0, 25),
		Size = UDim2.new(1, -56, 0, 13),
		Text = "@" .. LocalPlayer.Name,
		TextSize = 11,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Paint = { TextColor3 = "SubText" },
		Parent = Footer,
	})
	task.spawn(function()
		local ok, img = pcall(function()
			return Players:GetUserThumbnailAsync(
				LocalPlayer.UserId,
				Enum.ThumbnailType.HeadShot,
				Enum.ThumbnailSize.Size48x48
			)
		end)
		if ok and Avatar.Parent then
			Avatar.Image = img
		end
	end)

	-- Content ---------------------------------------------------------
	local Content = create("Frame", {
		Name = "Content",
		Position = UDim2.new(0, 185, 0, 0),
		Size = UDim2.new(1, -185, 1, 0),
		BackgroundTransparency = 1,
		Parent = Main,
	})

	local Header = create("Frame", {
		Name = "Header",
		Size = UDim2.new(1, 0, 0, HEADER_H),
		BackgroundTransparency = 1,
		Active = true,
		Parent = Content,
	})
	local PageTitle = label({
		Position = UDim2.new(0, 20, 0, 0),
		Size = UDim2.new(1, -110, 1, 0),
		Text = "",
		Font = FONT_BOLD,
		TextSize = 19,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Paint = { TextColor3 = "Text" },
		Parent = Header,
	})
	create("Frame", {
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundTransparency = 0.3,
		Paint = { BackgroundColor3 = "Stroke" },
		Parent = Header,
	})

	local Controls = create("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(64, 28),
		BackgroundTransparency = 1,
		Parent = Header,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = Controls,
	})

	local function controlButton(order, danger)
		local b = create("TextButton", {
			Size = UDim2.fromOffset(28, 28),
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Paint = { BackgroundColor3 = "Element" },
			Parent = Controls,
		})
		round(b, 8)
		local st = addStroke(b, "Stroke", 1)
		local glyphs = {}
		local function render(hover)
			tween(b, 0.2, {
				BackgroundTransparency = hover and 0 or 1,
				BackgroundColor3 = hover and (danger and T.Error or T.ElementHover) or T.Element,
			})
			tween(st, 0.2, { Transparency = (hover and not danger) and 0.2 or 1 })
			for _, g in ipairs(glyphs) do
				tween(g, 0.2, { BackgroundColor3 = hover and (danger and WHITE or T.Text) or T.SubText })
			end
		end
		b.MouseEnter:Connect(function() render(true) end)
		b.MouseLeave:Connect(function() render(false) end)
		onTheme(b, function() render(false) end)
		local function glyph(w, rot)
			local g = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(w, 2),
				Rotation = rot or 0,
				BackgroundColor3 = T.SubText,
				Parent = b,
			})
			round(g)
			table.insert(glyphs, g)
		end
		return b, glyph
	end

	local MinBtn, minGlyph = controlButton(1)
	minGlyph(10)
	local CloseBtn, closeGlyph = controlButton(2, true)
	closeGlyph(12, 45)
	closeGlyph(12, -45)

	local PagesHolder = create("Frame", {
		Name = "Pages",
		Position = UDim2.new(0, 0, 0, HEADER_H),
		Size = UDim2.new(1, 0, 1, -HEADER_H),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = Content,
	})

	local Grip = create("TextButton", {
		Name = "ResizeGrip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -3, 1, -2),
		Size = UDim2.fromOffset(16, 16),
		BackgroundTransparency = 1,
		Text = "◢",
		Font = FONT,
		TextSize = 12,
		TextTransparency = 0.5,
		ZIndex = 20,
		Paint = { TextColor3 = "SubText" },
		Parent = Main,
	})
	Grip.MouseEnter:Connect(function() tween(Grip, 0.2, { TextTransparency = 0 }) end)
	Grip.MouseLeave:Connect(function() tween(Grip, 0.2, { TextTransparency = 0.5 }) end)

	-- Notifications ---------------------------------------------------
	local NotifHolder = create("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -18, 1, -18),
		Size = UDim2.new(0, 300, 1, -36),
		BackgroundTransparency = 1,
		Parent = ScreenGui,
	})
	create("UIListLayout", {
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = NotifHolder,
	})
	local notifCount = 0

	local function notify(o, text, duration, kind)
		if type(o) ~= "table" then
			o = { Title = o, Content = text, Duration = duration, Type = kind }
		end
		local nTitle = o.Title or "Notification"
		local body = o.Content or o.Text
		duration = tonumber(o.Duration) or 4
		local kindKey = ({ Success = "Success", Warning = "Warning", Error = "Error", Danger = "Error" })[o.Type or ""]
		notifCount += 1

		local slot = create("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = notifCount,
			Parent = NotifHolder,
		})
		local card = create("Frame", {
			Position = UDim2.new(1, 30, 0, 0),
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Paint = { BackgroundColor3 = "Element" },
			Parent = slot,
		})
		round(card, 10)
		addStroke(card, "Stroke", 0)
		addPadding(card, 12, 12, 14, 14)
		create("UIListLayout", {
			Padding = UDim.new(0, 5),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = card,
		})

		local row = create("Frame", {
			Size = UDim2.new(1, 0, 0, 18),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			Parent = card,
		})
		local dot = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			Size = UDim2.fromOffset(8, 8),
			BackgroundColor3 = WHITE,
			Parent = row,
		})
		round(dot)
		if kindKey then
			paint(dot, "BackgroundColor3", kindKey)
		else
			addGradient(dot, 45)
		end
		label({
			Position = UDim2.new(0, 16, 0, 0),
			Size = UDim2.new(1, -16, 1, 0),
			Text = tostring(nTitle),
			Font = FONT_BOLD,
			TextSize = 14,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Paint = { TextColor3 = "Text" },
			Parent = row,
		})
		if body and body ~= "" then
			label({
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = tostring(body),
				TextSize = 13,
				TextWrapped = true,
				RichText = true,
				LayoutOrder = 2,
				Paint = { TextColor3 = "SubText" },
				Parent = card,
			})
		end
		local track2 = create("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			LayoutOrder = 3,
			Paint = { BackgroundColor3 = "Stroke" },
			Parent = card,
		})
		round(track2)
		local fill = create("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = WHITE,
			Parent = track2,
		})
		round(fill)
		if kindKey then
			paint(fill, "BackgroundColor3", kindKey)
		else
			addGradient(fill, 0)
		end

		tween(card, 0.45, { Position = UDim2.new(0, 0, 0, 0) })
		tween(fill, duration, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)

		task.delay(duration, function()
			if not slot.Parent then return end
			local out = tween(card, 0.3, { Position = UDim2.new(1, 30, 0, 0) }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			out.Completed:Wait()
			if not slot.Parent then return end
			slot.AutomaticSize = Enum.AutomaticSize.None
			slot.Size = UDim2.new(1, 0, 0, slot.AbsoluteSize.Y)
			slot.ClipsDescendants = true
			local shrink = tween(slot, 0.25, { Size = UDim2.new(1, 0, 0, 0) })
			shrink.Completed:Wait()
			slot:Destroy()
		end)
	end
	Tabs.Notify = bind(Tabs, notify)

	-- Window box (keeps the top-left corner fixed when the size changes)
	local minimized = false
	local curW, curH = size.X, size.Y
	local function setBox(w, h, t)
		local p = Holder.Position
		local dx, dy = (w - curW) / 2, (h - curH) / 2
		curW, curH = w, h
		tween(Holder, t, {
			Size = UDim2.fromOffset(w, h),
			Position = UDim2.new(p.X.Scale, p.X.Offset + dx, p.Y.Scale, p.Y.Offset + dy),
		})
	end

	local function resize(w, h)
		w = math.clamp(math.floor(tonumber(w) or size.X), 520, 1100)
		h = math.clamp(math.floor(tonumber(h) or size.Y), 340, 800)
		size = Vector2.new(w, h)
		setBox(w, minimized and HEADER_H or h, 0)
	end
	Tabs.Resize = bind(Tabs, resize)

	local function setMinimized(v)
		minimized = v and true or false
		Grip.Visible = not minimized
		if minimized then
			TabList.Visible, Footer.Visible, MenuLabel.Visible = false, false, false
			setBox(size.X, HEADER_H, 0.4)
		else
			setBox(size.X, size.Y, 0.4)
			task.delay(0.15, function()
				if not minimized then
					TabList.Visible, Footer.Visible, MenuLabel.Visible = true, true, true
				end
			end)
		end
	end
	Tabs.SetMinimized = bind(Tabs, setMinimized)
	Tabs.ToggleMinimized = bind(Tabs, function() setMinimized(not minimized) end)
	MinBtn.MouseButton1Click:Connect(function()
		setMinimized(not minimized)
	end)

	-- Dragging + resizing --------------------------------------------
	local dragging, dragStart, startPos = false, nil, nil
	local resizing, resizeStart, resizeFrom = false, nil, nil
	local function beginDrag(input)
		if isPress(input) then
			dragging = true
			dragStart = input.Position
			startPos = Holder.Position
		end
	end
	Brand.InputBegan:Connect(beginDrag)
	Header.InputBegan:Connect(beginDrag)
	Grip.InputBegan:Connect(function(input)
		if isPress(input) then
			resizing = true
			resizeStart = input.Position
			resizeFrom = size
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if not isMove(input) then return end
		if dragging then
			local d = input.Position - dragStart
			tween(Holder, 0.09, {
				Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + d.X,
					startPos.Y.Scale, startPos.Y.Offset + d.Y
				),
			}, Enum.EasingStyle.Sine)
		elseif resizing then
			local d = input.Position - resizeStart
			local sc = WindowScale.Scale
			resize(resizeFrom.X + d.X / sc, resizeFrom.Y + d.Y / sc)
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if isPress(input) then
			dragging, resizing = false, false
		end
	end)

	-- Visibility -----------------------------------------------------
	local visible = true
	local closing = false
	local rebinding = false -- true while any keybind is waiting for a key
	local function setVisible(v)
		if v == nil then v = not visible end
		visible = v
		if v then
			Holder.Visible = true
			WindowScale.Scale = 0.92
			tween(WindowScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		else
			local tw = tween(WindowScale, 0.18, { Scale = 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tw.Completed:Connect(function()
				if not visible then
					Holder.Visible = false
				end
			end)
		end
	end
	Tabs.Toggle = bind(Tabs, function() setVisible() end)
	Tabs.Show = bind(Tabs, function() setVisible(true) end)
	Tabs.Hide = bind(Tabs, function() setVisible(false) end)

	Tabs.SetToggleKey = bind(Tabs, function(key)
		if typeof(key) == "EnumItem" then
			toggleKey = key
		end
	end)
	Tabs.GetToggleKey = bind(Tabs, function() return toggleKey end)

	Tabs.SetTitle = bind(Tabs, function(t, sub)
		if t then
			TitleLabel.Text = tostring(t)
			LogoLetter.Text = string.upper(tostring(t):sub(1, 1))
		end
		if sub then
			SubtitleLabel.Text = tostring(sub)
		end
	end)

	CloseBtn.MouseButton1Click:Connect(function()
		setVisible(false)
		notify({ Title = "UI hidden", Content = "Press <b>" .. toggleKey.Name .. "</b> to open it again.", Duration = 3 })
	end)

	connect(UserInputService.InputBegan, function(input, gameProcessed)
		if gameProcessed or closing or rebinding then return end
		if input.KeyCode == toggleKey then
			setVisible()
		end
	end)

	local function destroy()
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		table.clear(connections)
		ScreenGui:Destroy()
		if windows[guiName] == Tabs then
			windows[guiName] = nil
		end
	end
	Tabs.Destroy = bind(Tabs, destroy)
	Tabs.Close = bind(Tabs, function()
		if closing then return end
		closing = true
		tween(WindowScale, 0.2, { Scale = 0.9 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.2, destroy)
	end)

	-- Dialog ---------------------------------------------------------
	Tabs.Dialog = bind(Tabs, function(o)
		o = o or {}
		local buttons = o.Buttons or { { Text = "OK", Style = "Primary" } }

		local overlay = create("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = BLACK,
			BackgroundTransparency = 1,
			ZIndex = 100,
			Parent = Main,
		})
		round(overlay, 12)
		tween(overlay, 0.2, { BackgroundTransparency = 0.45 })

		local card = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(340, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Paint = { BackgroundColor3 = "Element" },
			Parent = overlay,
		})
		round(card, 12)
		addStroke(card, "Stroke", 0)
		addPadding(card, 18, 18, 20, 20)
		create("UIListLayout", {
			Padding = UDim.new(0, 10),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = card,
		})
		local cardScale = create("UIScale", { Scale = 0.9, Parent = card })
		tween(cardScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)

		local accentBar = create("Frame", {
			Size = UDim2.fromOffset(36, 4),
			BackgroundColor3 = WHITE,
			LayoutOrder = 0,
			Parent = card,
		})
		round(accentBar)
		addGradient(accentBar, 0)
		label({
			Size = UDim2.new(1, 0, 0, 20),
			Text = tostring(o.Title or "Dialog"),
			Font = FONT_BOLD,
			TextSize = 17,
			LayoutOrder = 1,
			Paint = { TextColor3 = "Text" },
			Parent = card,
		})
		if o.Content and o.Content ~= "" then
			label({
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = tostring(o.Content),
				TextSize = 13,
				TextWrapped = true,
				RichText = true,
				TextYAlignment = Enum.TextYAlignment.Top,
				LayoutOrder = 2,
				Paint = { TextColor3 = "SubText" },
				Parent = card,
			})
		end
		local bRow = create("Frame", {
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundTransparency = 1,
			LayoutOrder = 3,
			Parent = card,
		})
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = bRow,
		})

		local closed = false
		local function close()
			if closed then return end
			closed = true
			tween(cardScale, 0.15, { Scale = 0.92 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			tween(overlay, 0.15, { BackgroundTransparency = 1 })
			task.delay(0.15, function()
				overlay:Destroy()
			end)
		end

		for i, b in ipairs(buttons) do
			local w = TextService:GetTextSize(tostring(b.Text or "OK"), 13, FONT_MED, Vector2.new(500, 40)).X + 32
			local btn = create("TextButton", {
				Size = UDim2.fromOffset(math.max(w, 80), 34),
				LayoutOrder = i,
				ClipsDescendants = true,
				Parent = bRow,
			})
			round(btn, 8)
			local txt = label({
				Size = UDim2.fromScale(1, 1),
				Text = tostring(b.Text or "OK"),
				Font = FONT_MED,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Center,
				Parent = btn,
			})
			buttonVisual(btn, b.Style, txt)
			btn.MouseButton1Click:Connect(function()
				ripple(btn)
				close()
				safeCall(b.Callback)
			end)
		end

		return { Close = close }
	end)

	-- Pages -----------------------------------------------------------
	local currentPage = nil
	local pageCount = 0

	local function selectPage(page)
		if currentPage == page then return end
		if currentPage then
			currentPage._setActive(false)
		end
		currentPage = page
		page._setActive(true)
		PageTitle.Text = page.Name
		PageTitle.TextTransparency = 1
		tween(PageTitle, 0.35, { TextTransparency = 0 })
	end
	Tabs.SelectPage = bind(Tabs, function(page)
		selectPage(page)
	end)

	Tabs.AddPage = bind(Tabs, function(name, searchBar, icon)
		name = tostring(name or "Page")
		if type(searchBar) == "string" and icon == nil then
			icon, searchBar = searchBar, false -- AddPage(name, icon)
		end
		if type(icon) ~= "string" or icon == "" then
			icon = nil
		end
		local iconIsImage = icon ~= nil and (icon:find("^rbxassetid://") or icon:find("^http")) ~= nil
		pageCount += 1

		local Page = { Name = name }
		table.insert(Tabs.Pages, Page)

		-- tab button
		local Tab = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundTransparency = 1,
			LayoutOrder = pageCount,
			Paint = { BackgroundColor3 = "Element" },
			Parent = TabList,
		})
		round(Tab, 8)
		local TabStroke = addStroke(Tab, "Stroke", 1)

		local Indicator = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -10, 0.5, 0),
			Size = UDim2.fromOffset(3, 0),
			BackgroundColor3 = WHITE,
			Parent = Tab,
		})
		round(Indicator, 2)
		addGradient(Indicator, 90)

		local IconBox = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			Paint = { BackgroundColor3 = "Field" },
			Parent = Tab,
		})
		round(IconBox, 7)
		local IconFill = create("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 1,
			Parent = IconBox,
		})
		round(IconFill, 7)
		addGradient(IconFill, 45)

		local IconGlyph
		if iconIsImage then
			IconGlyph = create("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(14, 14),
				BackgroundTransparency = 1,
				Image = icon,
				ZIndex = 2,
				Parent = IconBox,
			})
		else
			IconGlyph = label({
				Size = UDim2.fromScale(1, 1),
				Text = icon or string.upper(name:sub(1, 1)),
				Font = FONT_BOLD,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 2,
				Parent = IconBox,
			})
		end
		local iconProp = iconIsImage and "ImageColor3" or "TextColor3"

		local TabLabel = label({
			Position = UDim2.new(0, 42, 0, 0),
			Size = UDim2.new(1, -48, 1, 0),
			Text = name,
			Font = FONT_MED,
			TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = Tab,
		})

		-- page container
		local PageFrame = create("ScrollingFrame", {
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScrollBarThickness = 3,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Visible = false,
			Paint = { ScrollBarImageColor3 = "Stroke" },
			Parent = PagesHolder,
		})
		local PagePadding = addPadding(PageFrame, 14, 16, 18, 18)
		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = PageFrame,
		})

		local active = false
		local function renderTab(animate, hover)
			local t = animate and 0.25 or 0
			local on = active
			tween(Tab, t, { BackgroundTransparency = on and 0 or (hover and 0.5 or 1) })
			tween(TabStroke, t, { Transparency = on and 0.4 or 1 })
			tween(Indicator, animate and 0.3 or 0, { Size = UDim2.fromOffset(3, on and 20 or 0) })
			tween(IconFill, t, { BackgroundTransparency = on and 0 or 1 })
			tween(IconGlyph, t, { [iconProp] = on and WHITE or T.SubText })
			tween(TabLabel, t, { TextColor3 = (on or hover) and T.Text or T.SubText })
		end
		renderTab(false)
		onTheme(Tab, function() renderTab(false) end)

		Page._setActive = function(on)
			active = on
			renderTab(true)
			PageFrame.Visible = on
			if on then
				PagePadding.PaddingTop = UDim.new(0, 30)
				tween(PagePadding, 0.4, { PaddingTop = UDim.new(0, 14) })
			end
		end

		Tab.MouseEnter:Connect(function()
			if not active then renderTab(true, true) end
		end)
		Tab.MouseLeave:Connect(function()
			if not active then renderTab(true, false) end
		end)
		Tab.MouseButton1Click:Connect(function()
			selectPage(Page)
		end)
		Page.Select = bind(Page, function()
			selectPage(Page)
		end)

		-- element helpers ---------------------------------------------
		local order = 0
		local function nextOrder()
			order += 1
			return order
		end

		local hosts = {}
		local function host(frame, text, searchable)
			table.insert(hosts, { frame = frame, name = string.lower(tostring(text or "")), searchable = searchable })
		end

		if searchBar then
			local bar = create("Frame", {
				Size = UDim2.new(1, 0, 0, 36),
				LayoutOrder = nextOrder(),
				Paint = { BackgroundColor3 = "Field" },
				Parent = PageFrame,
			})
			round(bar, 8)
			local barStroke = addStroke(bar, "Stroke", 0)
			local glass = create("Frame", {
				Position = UDim2.new(0, 13, 0.5, -7),
				Size = UDim2.fromOffset(10, 10),
				BackgroundTransparency = 1,
				Parent = bar,
			})
			round(glass)
			addStroke(glass, "SubText", 0, 2)
			local handle = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, 24, 0.5, 4),
				Size = UDim2.fromOffset(5, 2),
				Rotation = 45,
				Paint = { BackgroundColor3 = "SubText" },
				Parent = bar,
			})
			round(handle)
			local box = create("TextBox", {
				Position = UDim2.new(0, 36, 0, 0),
				Size = UDim2.new(1, -46, 1, 0),
				BackgroundTransparency = 1,
				Font = FONT,
				TextSize = 13,
				Text = "",
				PlaceholderText = "Search " .. name .. "...",
				ClearTextOnFocus = false,
				ClipsDescendants = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				Paint = { TextColor3 = "Text", PlaceholderColor3 = "SubText" },
				Parent = bar,
			})
			box.Focused:Connect(function()
				tween(barStroke, 0.2, { Color = T.Accent })
			end)
			box.FocusLost:Connect(function()
				tween(barStroke, 0.2, { Color = T.Stroke })
			end)
			box:GetPropertyChangedSignal("Text"):Connect(function()
				local q = string.lower(box.Text)
				for _, h in ipairs(hosts) do
					if q == "" then
						h.frame.Visible = true
					else
						h.frame.Visible = h.searchable and string.find(h.name, q, 1, true) ~= nil
					end
				end
			end)
		end

		local function baseElement(text, height, asButton)
			local el = create(asButton and "TextButton" or "Frame", {
				Size = UDim2.new(1, 0, 0, height),
				LayoutOrder = nextOrder(),
				Paint = { BackgroundColor3 = "Element" },
				Parent = PageFrame,
			})
			round(el, 8)
			local st = addStroke(el, "Stroke", 0.35)
			host(el, text, true)
			return el, st
		end

		local function hoverEffect(target, st)
			target.MouseEnter:Connect(function()
				tween(target, 0.2, { BackgroundColor3 = T.ElementHover })
				tween(st, 0.2, { Transparency = 0 })
			end)
			target.MouseLeave:Connect(function()
				tween(target, 0.2, { BackgroundColor3 = T.Element })
				tween(st, 0.2, { Transparency = 0.35 })
			end)
		end

		local function titleText(parent, text, height, widthOffset, x)
			return label({
				Position = UDim2.new(0, x or 14, 0, 0),
				Size = UDim2.new(1, widthOffset or -28, 0, height or 42),
				Text = tostring(text),
				Font = FONT_MED,
				TextSize = 14,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Paint = { TextColor3 = "Text" },
				Parent = parent,
			})
		end

		-- Section -----------------------------------------------------
		Page.AddSection = bind(Page, function(text)
			text = string.upper(tostring(text or ""))
			local sec = create("Frame", {
				Size = UDim2.new(1, 0, 0, 24),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				Parent = PageFrame,
			})
			host(sec, text, false)
			local lbl = label({
				Position = UDim2.new(0, 2, 0, 6),
				Size = UDim2.new(0, 0, 0, 14),
				Text = text,
				Font = FONT_BOLD,
				TextSize = 11,
				Paint = { TextColor3 = "SubText" },
				Parent = sec,
			})
			local line = create("Frame", {
				Paint = { BackgroundColor3 = "Stroke" },
				Parent = sec,
			})
			local function layout()
				local w = TextService:GetTextSize(lbl.Text, 11, FONT_BOLD, Vector2.new(1000, 100)).X
				lbl.Size = UDim2.new(0, w, 0, 14)
				line.Position = UDim2.new(0, w + 12, 0, 13)
				line.Size = UDim2.new(1, -(w + 14), 0, 1)
			end
			layout()
			local obj = {}
			obj.Set = bind(obj, function(t)
				lbl.Text = string.upper(tostring(t))
				layout()
			end)
			obj.SetText = obj.Set
			return obj
		end)

		-- Divider -----------------------------------------------------
		Page.AddDivider = bind(Page, function()
			local holder = create("Frame", {
				Size = UDim2.new(1, 0, 0, 9),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				Parent = PageFrame,
			})
			host(holder, "", false)
			create("Frame", {
				Position = UDim2.new(0, 0, 0, 4),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundTransparency = 0.2,
				Paint = { BackgroundColor3 = "Stroke" },
				Parent = holder,
			})
			return {}
		end)

		-- Label -------------------------------------------------------
		Page.AddLabel = bind(Page, function(text)
			local el = create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 0.5,
				LayoutOrder = nextOrder(),
				Paint = { BackgroundColor3 = "Element" },
				Parent = PageFrame,
			})
			host(el, text, false)
			round(el, 8)
			addStroke(el, "Stroke", 0.6)
			addPadding(el, 11, 11, 14, 14)
			local lbl = label({
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = tostring(text or ""),
				TextSize = 13,
				TextWrapped = true,
				RichText = true,
				Paint = { TextColor3 = "SubText" },
				Parent = el,
			})
			local obj = {}
			obj.Set = bind(obj, function(t) lbl.Text = tostring(t) end)
			obj.SetText = obj.Set
			obj.Get = bind(obj, function() return lbl.Text end)
			return obj
		end)

		-- Button ------------------------------------------------------
		Page.AddButton = bind(Page, function(text, callback, style)
			if type(style) ~= "string" then style = nil end
			local el = create("TextButton", {
				Size = UDim2.new(1, 0, 0, 42),
				LayoutOrder = nextOrder(),
				ClipsDescendants = true,
				Parent = PageFrame,
			})
			round(el, 8)
			host(el, text, true)
			local title = label({
				Position = UDim2.new(0, 14, 0, 0),
				Size = UDim2.new(1, -50, 1, 0),
				Text = tostring(text),
				Font = FONT_MED,
				TextSize = 14,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = el,
			})
			local chev, _, bars = makeChevron(el, nil, "right")
			chev.Position = UDim2.new(1, -22, 0.5, 0)
			buttonVisual(el, style, title, bars)
			local press = create("UIScale", { Parent = el })

			el.MouseEnter:Connect(function()
				tween(chev, 0.25, { Position = UDim2.new(1, -18, 0.5, 0) })
			end)
			el.MouseLeave:Connect(function()
				tween(chev, 0.25, { Position = UDim2.new(1, -22, 0.5, 0) })
				tween(press, 0.15, { Scale = 1 })
			end)
			el.MouseButton1Down:Connect(function()
				tween(press, 0.1, { Scale = 0.985 })
			end)
			el.MouseButton1Up:Connect(function()
				tween(press, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
			el.MouseButton1Click:Connect(function()
				ripple(el)
				safeCall(callback)
			end)

			local obj = {}
			obj.Fire = bind(obj, function() safeCall(callback) end)
			obj.SetText = bind(obj, function(t) title.Text = tostring(t) end)
			obj.Set = obj.SetText
			return obj
		end)

		-- Button row --------------------------------------------------
		Page.AddButtonRow = bind(Page, function(buttons)
			buttons = buttons or {}
			local names = {}
			for _, b in ipairs(buttons) do
				table.insert(names, tostring(b.Text))
			end
			local row = create("Frame", {
				Size = UDim2.new(1, 0, 0, 40),
				BackgroundTransparency = 1,
				LayoutOrder = nextOrder(),
				Parent = PageFrame,
			})
			host(row, table.concat(names, " "), true)
			create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 8),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = row,
			})
			local n = math.max(#buttons, 1)
			local objs = {}
			for i, b in ipairs(buttons) do
				local btn = create("TextButton", {
					Size = UDim2.new(1 / n, -8 * (n - 1) / n, 1, 0),
					LayoutOrder = i,
					ClipsDescendants = true,
					Parent = row,
				})
				round(btn, 8)
				local txt = label({
					Size = UDim2.fromScale(1, 1),
					Text = tostring(b.Text or "Button"),
					Font = FONT_MED,
					TextSize = 13,
					TextXAlignment = Enum.TextXAlignment.Center,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = btn,
				})
				buttonVisual(btn, b.Style, txt)
				local press = create("UIScale", { Parent = btn })
				btn.MouseButton1Down:Connect(function() tween(press, 0.1, { Scale = 0.97 }) end)
				btn.MouseButton1Up:Connect(function() tween(press, 0.2, { Scale = 1 }, Enum.EasingStyle.Back) end)
				btn.MouseLeave:Connect(function() tween(press, 0.15, { Scale = 1 }) end)
				btn.MouseButton1Click:Connect(function()
					ripple(btn)
					safeCall(b.Callback)
				end)
				local o = {}
				o.SetText = bind(o, function(t) txt.Text = tostring(t) end)
				o.Fire = bind(o, function() safeCall(b.Callback) end)
				objs[i] = o
			end
			return objs
		end)

		-- Toggle ------------------------------------------------------
		Page.AddToggle = bind(Page, function(text, default, callback)
			if typeof(default) == "function" then
				callback, default = default, false
			end
			local el, st = baseElement(text, 42, true)
			titleText(el, text, 42, -80)
			hoverEffect(el, st)

			local switch = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -14, 0.5, 0),
				Size = UDim2.fromOffset(40, 22),
				Paint = { BackgroundColor3 = "Field" },
				Parent = el,
			})
			round(switch)
			local swStroke = addStroke(switch, "Stroke", 0)
			local fill = create("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 1,
				Parent = switch,
			})
			round(fill)
			addGradient(fill, 0)
			local knob = create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 4, 0.5, 0),
				Size = UDim2.fromOffset(14, 14),
				ZIndex = 2,
				Parent = switch,
			})
			round(knob)

			local state = default and true or false
			local function render(animate)
				local t = animate and 0.28 or 0
				tween(fill, t, { BackgroundTransparency = state and 0 or 1 })
				tween(swStroke, t, { Transparency = state and 1 or 0 })
				tween(knob, t, {
					Position = state and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
					BackgroundColor3 = state and WHITE or T.SubText,
				})
			end
			render(false)
			onTheme(el, function() render(false) end)

			local obj = {}
			obj.Set = bind(obj, function(v, silent)
				state = v and true or false
				render(true)
				if not silent then safeCall(callback, state) end
			end)
			obj.Get = bind(obj, function() return state end)
			obj.Toggle = bind(obj, function() obj.Set(not state) end)
			el.MouseButton1Click:Connect(function()
				obj.Set(not state)
			end)
			return reg("toggle", text, obj)
		end)

		-- Checkbox ----------------------------------------------------
		Page.AddCheckbox = bind(Page, function(text, default, callback)
			if typeof(default) == "function" then
				callback, default = default, false
			end
			local el, st = baseElement(text, 42, true)
			titleText(el, text, 42, -60, 46)
			hoverEffect(el, st)

			local box = create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 14, 0.5, 0),
				Size = UDim2.fromOffset(20, 20),
				Paint = { BackgroundColor3 = "Field" },
				Parent = el,
			})
			round(box, 6)
			local boxStroke = addStroke(box, "Stroke", 0)
			local fill = create("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 1,
				Parent = box,
			})
			round(fill, 6)
			addGradient(fill, 45)
			local check = create("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 2,
				Parent = box,
			})
			local checkScale = create("UIScale", { Scale = 0, Parent = check })
			for _, bar in ipairs({
				{ UDim2.fromOffset(7, 11), UDim2.fromOffset(6, 2), 45 },
				{ UDim2.fromOffset(12, 9), UDim2.fromOffset(10, 2), -45 },
			}) do
				local f = create("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = bar[1],
					Size = bar[2],
					Rotation = bar[3],
					BackgroundColor3 = WHITE,
					ZIndex = 2,
					Parent = check,
				})
				round(f)
			end

			local state = default and true or false
			local function render(animate)
				local t = animate and 0.25 or 0
				tween(fill, t, { BackgroundTransparency = state and 0 or 1 })
				tween(boxStroke, t, { Transparency = state and 1 or 0 })
				tween(checkScale, t, { Scale = state and 1 or 0 }, Enum.EasingStyle.Back)
			end
			render(false)

			local obj = {}
			obj.Set = bind(obj, function(v, silent)
				state = v and true or false
				render(true)
				if not silent then safeCall(callback, state) end
			end)
			obj.Get = bind(obj, function() return state end)
			obj.Toggle = bind(obj, function() obj.Set(not state) end)
			el.MouseButton1Click:Connect(function()
				obj.Set(not state)
			end)
			return reg("checkbox", text, obj)
		end)

		-- Slider ------------------------------------------------------
		Page.AddSlider = bind(Page, function(text, a, b, c, d)
			local cfg, callback
			if type(a) == "table" then
				cfg, callback = a, b
			else
				cfg, callback = { Min = a, Max = b, Default = c }, d
			end
			local min = cfg.Minimum or cfg.minimum or cfg.Min or cfg.min or 0
			local max = cfg.Maximum or cfg.maximum or cfg.Max or cfg.max or 100
			if min > max then min, max = max, min end
			if max == min then max = min + 1 end
			local inc = cfg.Increment or cfg.increment or (cfg.Decimals and 10 ^ -cfg.Decimals) or 1
			local suffix = cfg.Suffix or cfg.suffix or ""
			local decimals = 0
			local frac = tostring(inc):match("%.(%d+)$")
			if frac then decimals = #frac end

			local function fmt(v)
				return string.format("%." .. decimals .. "f", v)
			end
			local function snap(v)
				v = math.floor((v - min) / inc + 0.5) * inc + min
				return tonumber(fmt(math.clamp(v, min, max)))
			end

			local value = snap(cfg.Default or cfg.default or cfg.Def or cfg.def or min)

			local el, st = baseElement(text, 58, false)
			titleText(el, text, 38, -110)
			hoverEffect(el, st)

			local valueBox = create("TextBox", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 10),
				Size = UDim2.new(0, 0, 0, 20),
				AutomaticSize = Enum.AutomaticSize.X,
				Font = FONT_MED,
				TextSize = 12,
				ClearTextOnFocus = false,
				Text = fmt(value) .. suffix,
				Paint = { BackgroundColor3 = "Field", TextColor3 = "Text" },
				Parent = el,
			})
			round(valueBox, 6)
			local vbStroke = addStroke(valueBox, "Stroke", 0)
			addPadding(valueBox, 0, 0, 8, 8)
			create("UISizeConstraint", { MinSize = Vector2.new(44, 20), Parent = valueBox })

			local track = create("Frame", {
				Position = UDim2.new(0, 14, 0, 40),
				Size = UDim2.new(1, -28, 0, 6),
				Paint = { BackgroundColor3 = "Field" },
				Parent = el,
			})
			round(track)
			local fill = create("Frame", {
				Size = UDim2.fromScale(0, 1),
				BackgroundColor3 = WHITE,
				Parent = track,
			})
			round(fill)
			addGradient(fill, 0)
			local knob = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromOffset(14, 14),
				BackgroundColor3 = WHITE,
				ZIndex = 2,
				Parent = track,
			})
			round(knob)
			addStroke(knob, "Accent", 0, 2)

			local hit = create("TextButton", {
				Position = UDim2.new(0, 6, 0, 30),
				Size = UDim2.new(1, -12, 0, 26),
				BackgroundTransparency = 1,
				ZIndex = 3,
				Parent = el,
			})

			local obj = {}
			local function render(animate)
				local pct = (value - min) / (max - min)
				tween(fill, animate and 0.12 or 0, { Size = UDim2.fromScale(pct, 1) })
				tween(knob, animate and 0.12 or 0, { Position = UDim2.fromScale(pct, 0.5) })
				if not valueBox:IsFocused() then
					valueBox.Text = fmt(value) .. suffix
				end
			end
			render(false)

			obj.Set = bind(obj, function(v, silent)
				local newValue = snap(tonumber(v) or value)
				local changed = newValue ~= value
				value = newValue
				render(true)
				if changed and not silent then
					safeCall(callback, value)
				end
			end)
			obj.Get = bind(obj, function() return value end)

			local sliding = false
			local function fromX(x)
				local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
				obj.Set(min + rel * (max - min))
			end
			hit.InputBegan:Connect(function(input)
				if isPress(input) then
					sliding = true
					fromX(input.Position.X)
					tween(knob, 0.15, { Size = UDim2.fromOffset(18, 18) })
				end
			end)
			connect(UserInputService.InputChanged, function(input)
				if sliding and isMove(input) then
					fromX(input.Position.X)
				end
			end)
			connect(UserInputService.InputEnded, function(input)
				if sliding and isPress(input) then
					sliding = false
					tween(knob, 0.2, { Size = UDim2.fromOffset(14, 14) })
				end
			end)

			valueBox.Focused:Connect(function()
				valueBox.Text = fmt(value)
				tween(vbStroke, 0.2, { Color = T.Accent })
			end)
			valueBox.FocusLost:Connect(function()
				tween(vbStroke, 0.2, { Color = T.Stroke })
				local n = tonumber((valueBox.Text:gsub("[^%d%.%-]", "")))
				if n then
					obj.Set(n)
				end
				valueBox.Text = fmt(value) .. suffix
			end)

			return reg("slider", text, obj)
		end)

		-- Dropdown ----------------------------------------------------
		Page.AddDropdown = bind(Page, function(text, cfg, callback, defaultArg)
			cfg = cfg or {}
			local options = {}
			for _, v in ipairs(cfg) do
				table.insert(options, v)
			end
			local multi = cfg.Multipleselection == true or cfg.MultipleSelection == true or cfg.Multi == true
			local placeholder = cfg.Placeholder or (multi and "None" or "Select...")
			local default = cfg.Default
			if default == nil then default = defaultArg end

			local selected = nil -- single mode
			local picked = {} -- multi mode: [value] = true
			if multi then
				if type(default) == "table" then
					for _, v in ipairs(default) do picked[v] = true end
				elseif default ~= nil then
					picked[default] = true
				end
			else
				selected = default
			end

			local open = false
			local ITEM_H, MAX_SHOWN = 30, 6

			local el, st = baseElement(text, 42, false)
			el.ClipsDescendants = true
			hoverEffect(el, st)

			local header = create("TextButton", {
				Size = UDim2.new(1, 0, 0, 42),
				BackgroundTransparency = 1,
				Parent = el,
			})
			label({
				Position = UDim2.new(0, 14, 0, 0),
				Size = UDim2.new(0.5, -14, 1, 0),
				Text = tostring(text),
				Font = FONT_MED,
				TextSize = 14,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Paint = { TextColor3 = "Text" },
				Parent = header,
			})
			local valueLbl = label({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -38, 0.5, 0),
				Size = UDim2.new(0.5, -30, 0, 16),
				Text = "",
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Paint = { TextColor3 = "SubText" },
				Parent = header,
			})
			local chev, setChev = makeChevron(header, "SubText", "down")
			chev.Position = UDim2.new(1, -22, 0.5, 0)

			create("Frame", {
				Position = UDim2.new(0, 12, 0, 42),
				Size = UDim2.new(1, -24, 0, 1),
				BackgroundTransparency = 0.3,
				Paint = { BackgroundColor3 = "Stroke" },
				Parent = el,
			})

			local listFrame = create("ScrollingFrame", {
				Position = UDim2.new(0, 8, 0, 50),
				Size = UDim2.new(1, -16, 0, 0),
				BackgroundTransparency = 1,
				ScrollBarThickness = 2,
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				Paint = { ScrollBarImageColor3 = "Stroke" },
				Parent = el,
			})
			create("UIListLayout", {
				Padding = UDim.new(0, 3),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = listFrame,
			})

			local items = {}

			local function isSelected(v)
				if multi then return picked[v] == true end
				return v == selected
			end

			local function pickedList()
				local out = {}
				for _, v in ipairs(options) do
					if picked[v] then table.insert(out, v) end
				end
				return out
			end

			local function renderValue()
				if multi then
					local list = pickedList()
					local strs = {}
					for _, v in ipairs(list) do table.insert(strs, tostring(v)) end
					valueLbl.Text = #strs > 0 and table.concat(strs, ", ") or placeholder
				else
					valueLbl.Text = selected ~= nil and tostring(selected) or placeholder
				end
			end

			local function listHeight()
				local n = math.min(#options, MAX_SHOWN)
				return n * ITEM_H + math.max(n - 1, 0) * 3
			end

			local function resize(animate)
				listFrame.Size = UDim2.new(1, -16, 0, listHeight())
				local h = open and (50 + listHeight() + 8) or 42
				tween(el, animate and 0.35 or 0, { Size = UDim2.new(1, 0, 0, h) })
				setChev(open and "up" or "down", animate)
			end

			local function paintItems(animate)
				local t = animate and 0.2 or 0
				for _, item in ipairs(items) do
					local on = isSelected(item.Value)
					tween(item.Label, t, { TextColor3 = on and T.Text or T.SubText })
					tween(item.Mark, t, { BackgroundTransparency = on and 0 or 1 })
					tween(item.MarkStroke, t, { Transparency = on and 1 or 0 })
					tween(item.Button, t, { BackgroundTransparency = on and 0.2 or 1 })
				end
			end
			onTheme(el, function() paintItems(false) end)

			local obj = {}

			local function fire()
				if multi then
					safeCall(callback, pickedList())
				else
					safeCall(callback, selected)
				end
			end

			local function build()
				for _, item in ipairs(items) do
					item.Button:Destroy()
				end
				table.clear(items)
				for i, opt in ipairs(options) do
					local btn = create("TextButton", {
						Size = UDim2.new(1, -4, 0, ITEM_H),
						BackgroundTransparency = 1,
						LayoutOrder = i,
						Paint = { BackgroundColor3 = "Field" },
						Parent = listFrame,
					})
					round(btn, 6)
					-- dot for single select, square for multi select
					local mark = create("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(0, 14, 0.5, 0),
						Size = multi and UDim2.fromOffset(10, 10) or UDim2.fromOffset(8, 8),
						BackgroundColor3 = WHITE,
						BackgroundTransparency = 1,
						Parent = btn,
					})
					round(mark, multi and 3 or nil)
					addGradient(mark, 45)
					local markStroke = addStroke(mark, "SubText", 0, 1)
					local lbl = label({
						Position = UDim2.new(0, 28, 0, 0),
						Size = UDim2.new(1, -34, 1, 0),
						Text = tostring(opt),
						TextSize = 13,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Parent = btn,
					})
					local item = { Value = opt, Button = btn, Mark = mark, MarkStroke = markStroke, Label = lbl }
					table.insert(items, item)

					btn.MouseEnter:Connect(function()
						if not isSelected(opt) then
							tween(btn, 0.15, { BackgroundTransparency = 0.5 })
							tween(lbl, 0.15, { TextColor3 = T.Text })
						end
					end)
					btn.MouseLeave:Connect(function()
						if not isSelected(opt) then
							tween(btn, 0.15, { BackgroundTransparency = 1 })
							tween(lbl, 0.15, { TextColor3 = T.SubText })
						end
					end)
					btn.MouseButton1Click:Connect(function()
						if multi then
							picked[opt] = not picked[opt] or nil
							renderValue()
							paintItems(true)
							fire()
						else
							selected = opt
							renderValue()
							paintItems(true)
							fire()
							open = false
							resize(true)
						end
					end)
				end
				paintItems(false)
			end

			obj.Set = bind(obj, function(v, silent)
				if multi then
					table.clear(picked)
					if type(v) == "table" then
						for _, x in ipairs(v) do picked[x] = true end
					elseif v ~= nil then
						picked[v] = true
					end
				else
					selected = v
				end
				renderValue()
				paintItems(true)
				if not silent then fire() end
			end)
			obj.Get = bind(obj, function()
				if multi then return pickedList() end
				return selected
			end)
			obj.SetOptions = bind(obj, function(newOptions, keepSelection)
				options = {}
				for _, v in ipairs(newOptions or {}) do
					table.insert(options, v)
				end
				if multi then
					local keep = {}
					if keepSelection then
						for _, v in ipairs(options) do
							if picked[v] then keep[v] = true end
						end
					end
					picked = keep
				elseif not (keepSelection and table.find(options, selected)) then
					selected = nil
				end
				renderValue()
				build()
				resize(true)
			end)
			obj.Refresh = obj.SetOptions
			obj.Open = bind(obj, function(v)
				if v == nil then v = true end
				open = v
				resize(true)
			end)

			header.MouseButton1Click:Connect(function()
				open = not open
				resize(true)
			end)

			renderValue()
			build()
			resize(false)
			return reg("dropdown", text, obj)
		end)

		-- Colour picker -----------------------------------------------
		Page.AddColourPicker = bind(Page, function(text, default, callback)
			if typeof(default) == "function" then
				callback, default = default, nil
			end
			local color = default ~= nil and toColor3(default) or WHITE
			local h, s, v = color:ToHSV()
			local open = false
			local OPEN_H = 246

			local el, st = baseElement(text, 42, false)
			el.ClipsDescendants = true
			hoverEffect(el, st)

			local header = create("TextButton", {
				Size = UDim2.new(1, 0, 0, 42),
				BackgroundTransparency = 1,
				Parent = el,
			})
			titleText(header, text, 42, -100)
			local swatch = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -38, 0.5, 0),
				Size = UDim2.fromOffset(38, 20),
				BackgroundColor3 = color,
				Parent = header,
			})
			round(swatch, 6)
			addStroke(swatch, "Stroke", 0)
			local chev, setChev = makeChevron(header, "SubText", "down")
			chev.Position = UDim2.new(1, -22, 0.5, 0)

			create("Frame", {
				Position = UDim2.new(0, 12, 0, 42),
				Size = UDim2.new(1, -24, 0, 1),
				BackgroundTransparency = 0.3,
				Paint = { BackgroundColor3 = "Stroke" },
				Parent = el,
			})

			local svBox = create("Frame", {
				Position = UDim2.new(0, 14, 0, 54),
				Size = UDim2.new(1, -28, 0, 120),
				BackgroundColor3 = Color3.fromHSV(h, 1, 1),
				Parent = el,
			})
			round(svBox, 6)
			local satLayer = create("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = WHITE,
				Parent = svBox,
			})
			round(satLayer, 6)
			create("UIGradient", { Transparency = NumberSequence.new(0, 1), Parent = satLayer })
			local valLayer = create("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = BLACK,
				Parent = svBox,
			})
			round(valLayer, 6)
			create("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90, Parent = valLayer })
			local svCursor = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(12, 12),
				BackgroundColor3 = color,
				ZIndex = 5,
				Parent = svBox,
			})
			round(svCursor)
			create("UIStroke", { Color = WHITE, Thickness = 2, Parent = svCursor })
			local svHit = create("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 4,
				Parent = svBox,
			})

			local hueBar = create("Frame", {
				Position = UDim2.new(0, 14, 0, 184),
				Size = UDim2.new(1, -28, 0, 10),
				BackgroundColor3 = WHITE,
				Parent = el,
			})
			round(hueBar)
			local hueKeys = {}
			for i = 0, 6 do
				table.insert(hueKeys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 1, 1)))
			end
			create("UIGradient", { Color = ColorSequence.new(hueKeys), Parent = hueBar })
			local hueCursor = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(6, 16),
				BackgroundColor3 = WHITE,
				ZIndex = 3,
				Parent = hueBar,
			})
			round(hueCursor, 3)
			addStroke(hueCursor, "Background", 0, 1)
			local hueHit = create("TextButton", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				ZIndex = 4,
				Parent = hueBar,
			})

			local hexBox = create("TextBox", {
				Position = UDim2.new(0, 14, 0, 206),
				Size = UDim2.fromOffset(100, 26),
				Font = FONT_MED,
				TextSize = 12,
				ClearTextOnFocus = false,
				Text = "",
				Paint = { BackgroundColor3 = "Field", TextColor3 = "Text" },
				Parent = el,
			})
			round(hexBox, 6)
			local hexStroke = addStroke(hexBox, "Stroke", 0)
			local rgbLbl = label({
				Position = UDim2.new(0, 122, 0, 206),
				Size = UDim2.new(1, -136, 0, 26),
				Text = "",
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Right,
				Paint = { TextColor3 = "SubText" },
				Parent = el,
			})

			local function apply(silent)
				color = Color3.fromHSV(h, s, v)
				svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				svCursor.Position = UDim2.fromScale(s, 1 - v)
				svCursor.BackgroundColor3 = color
				hueCursor.Position = UDim2.fromScale(h, 0.5)
				swatch.BackgroundColor3 = color
				if not hexBox:IsFocused() then
					hexBox.Text = "#" .. color:ToHex():upper()
				end
				rgbLbl.Text = string.format(
					"RGB  %d, %d, %d",
					math.floor(color.R * 255 + 0.5),
					math.floor(color.G * 255 + 0.5),
					math.floor(color.B * 255 + 0.5)
				)
				if not silent then safeCall(callback, color) end
			end
			apply(true)

			local dragSV, dragHue = false, false
			local function updateSV(pos)
				s = math.clamp((pos.X - svBox.AbsolutePosition.X) / svBox.AbsoluteSize.X, 0, 1)
				v = 1 - math.clamp((pos.Y - svBox.AbsolutePosition.Y) / svBox.AbsoluteSize.Y, 0, 1)
				apply()
			end
			local function updateHue(pos)
				h = math.clamp((pos.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 0.999)
				apply()
			end
			svHit.InputBegan:Connect(function(input)
				if isPress(input) then
					dragSV = true
					updateSV(input.Position)
				end
			end)
			hueHit.InputBegan:Connect(function(input)
				if isPress(input) then
					dragHue = true
					updateHue(input.Position)
				end
			end)
			connect(UserInputService.InputChanged, function(input)
				if isMove(input) then
					if dragSV then updateSV(input.Position) end
					if dragHue then updateHue(input.Position) end
				end
			end)
			connect(UserInputService.InputEnded, function(input)
				if isPress(input) then
					dragSV, dragHue = false, false
				end
			end)

			hexBox.Focused:Connect(function()
				tween(hexStroke, 0.2, { Color = T.Accent })
			end)
			hexBox.FocusLost:Connect(function()
				tween(hexStroke, 0.2, { Color = T.Stroke })
				local ok, parsed = pcall(Color3.fromHex, (hexBox.Text:gsub("#", "")))
				if ok and parsed then
					h, s, v = parsed:ToHSV()
				end
				hexBox.Text = ""
				apply(not ok)
			end)

			header.MouseButton1Click:Connect(function()
				open = not open
				tween(el, 0.35, { Size = UDim2.new(1, 0, 0, open and OPEN_H or 42) })
				setChev(open and "up" or "down", true)
			end)

			local obj = {}
			obj.Set = bind(obj, function(c, silent)
				h, s, v = toColor3(c):ToHSV()
				apply(silent)
			end)
			obj.Get = bind(obj, function() return color end)
			return reg("colour", text, obj)
		end)
		Page.AddColorPicker = Page.AddColourPicker

		-- Input -------------------------------------------------------
		Page.AddInput = bind(Page, function(text, placeholder, callback, numeric)
			if typeof(placeholder) == "function" then
				callback, placeholder, numeric = placeholder, nil, callback
			end
			local el, st = baseElement(text, 42, false)
			titleText(el, text, 42, -200)
			hoverEffect(el, st)

			local field = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.new(0.5, -10, 0, 26),
				ClipsDescendants = true,
				Paint = { BackgroundColor3 = "Field" },
				Parent = el,
			})
			create("UISizeConstraint", { MaxSize = Vector2.new(220, 26), Parent = field })
			round(field, 6)
			local fStroke = addStroke(field, "Stroke", 0)
			local box = create("TextBox", {
				Position = UDim2.new(0, 8, 0, 0),
				Size = UDim2.new(1, -16, 1, 0),
				BackgroundTransparency = 1,
				Font = FONT,
				TextSize = 12,
				PlaceholderText = placeholder or "Type here...",
				TextXAlignment = Enum.TextXAlignment.Left,
				ClearTextOnFocus = false,
				Text = "",
				Paint = { TextColor3 = "Text", PlaceholderColor3 = "SubText" },
				Parent = field,
			})
			if numeric then
				box:GetPropertyChangedSignal("Text"):Connect(function()
					local cleaned = box.Text:gsub("[^%d%.%-]", "")
					if cleaned ~= box.Text then
						box.Text = cleaned
					end
				end)
			end
			box.Focused:Connect(function()
				tween(fStroke, 0.2, { Color = T.Accent })
			end)
			box.FocusLost:Connect(function(enterPressed)
				tween(fStroke, 0.2, { Color = T.Stroke })
				local out = box.Text
				if numeric then out = tonumber(out) end
				safeCall(callback, out, enterPressed)
			end)

			local obj = {}
			obj.Set = bind(obj, function(t) box.Text = tostring(t or "") end)
			obj.Get = bind(obj, function()
				if numeric then return tonumber(box.Text) end
				return box.Text
			end)
			return reg("input", text, obj)
		end)
		Page.AddTextbox = Page.AddInput

		-- Keybind -----------------------------------------------------
		Page.AddKeybind = bind(Page, function(text, default, callback, onChanged)
			if typeof(default) == "function" then
				callback, default, onChanged = default, nil, callback
			end
			local key = default
			local listening = false

			local el, st = baseElement(text, 42, false)
			titleText(el, text, 42, -130)
			hoverEffect(el, st)

			local pill = create("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.new(0, 0, 0, 24),
				AutomaticSize = Enum.AutomaticSize.X,
				Font = FONT_MED,
				TextSize = 12,
				Text = key and key.Name or "None",
				Paint = { BackgroundColor3 = "Field", TextColor3 = "Text" },
				Parent = el,
			})
			round(pill, 6)
			local pStroke = addStroke(pill, "Stroke", 0)
			addPadding(pill, 0, 0, 10, 10)
			create("UISizeConstraint", { MinSize = Vector2.new(44, 24), Parent = pill })

			local function refresh()
				rebinding = listening
				pill.Text = listening and "..." or (key and key.Name or "None")
				tween(pStroke, 0.2, { Color = listening and T.Accent or T.Stroke })
			end

			local obj = {}
			obj.Set = bind(obj, function(k, silent)
				if type(k) == "string" then
					local ok, e = pcall(function() return Enum.KeyCode[k] end)
					k = ok and e or nil
				end
				key = k
				listening = false
				refresh()
				if not silent then safeCall(onChanged, key) end
			end)
			obj.Get = bind(obj, function() return key end)

			pill.MouseButton1Click:Connect(function()
				listening = true
				refresh()
			end)

			connect(UserInputService.InputBegan, function(input, gameProcessed)
				if listening then
					if input.UserInputType == Enum.UserInputType.Keyboard then
						if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
							obj.Set(nil)
						else
							obj.Set(input.KeyCode)
						end
					end
					return
				end
				if not gameProcessed and key and input.KeyCode == key then
					safeCall(callback, key)
				end
			end)

			return reg("keybind", text, obj)
		end)

		-- Progress ----------------------------------------------------
		Page.AddProgress = bind(Page, function(text, value)
			local alpha = math.clamp(tonumber(value) or 0, 0, 1)
			local el, st = baseElement(text, 58, false)
			titleText(el, text, 38, -90)
			hoverEffect(el, st)

			local pct = label({
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 0),
				Size = UDim2.new(0, 60, 0, 38),
				Font = FONT_MED,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Right,
				Paint = { TextColor3 = "SubText" },
				Parent = el,
			})
			local track = create("Frame", {
				Position = UDim2.new(0, 14, 0, 38),
				Size = UDim2.new(1, -28, 0, 8),
				Paint = { BackgroundColor3 = "Field" },
				Parent = el,
			})
			round(track)
			local fill = create("Frame", {
				Size = UDim2.fromScale(alpha, 1),
				BackgroundColor3 = WHITE,
				Parent = track,
			})
			round(fill)
			addGradient(fill, 0)
			pct.Text = math.floor(alpha * 100 + 0.5) .. "%"

			local obj = {}
			obj.Set = bind(obj, function(a)
				alpha = math.clamp(tonumber(a) or 0, 0, 1)
				tween(fill, 0.4, { Size = UDim2.fromScale(alpha, 1) })
				pct.Text = math.floor(alpha * 100 + 0.5) .. "%"
			end)
			obj.Get = bind(obj, function() return alpha end)
			return obj
		end)

		if not currentPage then
			selectPage(Page)
		end
		return Page
	end)

	-- Config ----------------------------------------------------------
	Tabs.GetConfig = bind(Tabs, function()
		local out = {}
		for name, f in pairs(flags) do
			local v = f.obj.Get()
			if f.kind == "colour" then
				v = { math.floor(v.R * 255 + 0.5), math.floor(v.G * 255 + 0.5), math.floor(v.B * 255 + 0.5) }
			elseif f.kind == "keybind" then
				v = v and v.Name or nil
			end
			out[name] = v
		end
		return out
	end)
	Tabs.LoadConfig = bind(Tabs, function(cfg)
		for name, v in pairs(cfg or {}) do
			local f = flags[name]
			if f then
				if f.kind == "colour" then
					v = toColor3(v)
				end
				f.obj.Set(v)
			end
		end
	end)
	Tabs.ExportConfig = bind(Tabs, function()
		return HttpService:JSONEncode(Tabs.GetConfig())
	end)
	Tabs.ImportConfig = bind(Tabs, function(json)
		local ok, data = pcall(function()
			return HttpService:JSONDecode(json)
		end)
		if ok and type(data) == "table" then
			Tabs.LoadConfig(data)
			return true
		end
		return false
	end)

	-- Ready-made settings page ---------------------------------------
	Tabs.AddSettingsPage = bind(Tabs, function(pageTitle)
		local P = Tabs.AddPage(pageTitle or "Settings", false, "⚙")

		P.AddSection("Appearance")
		local themeOpts = { Default = currentThemeName }
		for _, n in ipairs(NovaUI.ThemeOrder) do
			table.insert(themeOpts, n)
		end
		P.AddDropdown("Theme", themeOpts, function(themeName)
			if themeName then
				NovaUI.SetTheme(themeName)
			end
		end)
		P.AddColourPicker("Accent colour", T.Accent, function(c)
			NovaUI.SetAccent(c)
		end)

		P.AddSection("Window")
		P.AddKeybind("Toggle key", toggleKey, nil, function(k)
			if k then
				toggleKey = k
			end
		end)
		P.AddButtonRow({
			{ Text = "Reset size", Callback = function()
				resize(defaultSize.X, defaultSize.Y)
			end },
			{ Text = "Minimize", Callback = function()
				setMinimized(not minimized)
			end },
		})

		P.AddSection("Config")
		P.AddButton("Export config", function()
			local json = Tabs.ExportConfig()
			if typeof(setclipboard) == "function" then
				setclipboard(json)
				notify({ Title = "Config copied", Content = "Saved to your clipboard.", Type = "Success" })
			else
				print(json)
				notify({ Title = "Config exported", Content = "Copy it from the Output window.", Type = "Success" })
			end
		end, "Secondary")
		P.AddInput("Import config", "Paste JSON...", function(json)
			if json and json ~= "" then
				local ok = Tabs.ImportConfig(json)
				notify({
					Title = ok and "Config imported" or "Invalid config",
					Type = ok and "Success" or "Error",
				})
			end
		end)
		flags["Import config"] = nil -- don't save the paste box itself

		P.AddSection("Danger zone")
		P.AddButton("Close UI", function()
			Tabs.Dialog({
				Title = "Close the UI?",
				Content = "This removes the window until you run the script again.",
				Buttons = {
					{ Text = "Cancel" },
					{ Text = "Close", Style = "Danger", Callback = function()
						Tabs.Close()
					end },
				},
			})
		end, "Danger")
		return P
	end)

	-- open animation
	tween(WindowScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)

	return Tabs
end)

return NovaUI
