--[[
	NovaUI v2 — Roblox UI library (Luau)

	Setup:
	  1. ModuleScript named "NovaUI" in ReplicatedStorage  ← paste this file
	  2. LocalScript in StarterPlayer > StarterPlayerScripts that requires it

	API (dot or colon calls both work):
	  local MainUI = NovaUI.Load("Title", {Subtitle = "...", ToggleKey = Enum.KeyCode.RightShift, Accent = Color3, Accent2 = Color3})
	  local Page   = MainUI.AddPage("Home")
	  Page.AddSection("Header")
	  Page.AddLabel("Text")                                           -> :Set(text) :Get()
	  Page.AddButton("Name", callback)                                -> :Fire() :SetText(text)
	  Page.AddToggle("Name", default, callback)                       -> :Set(bool, silent) :Get()
	  Page.AddSlider("Name", {Min, Max, Default, Increment, Suffix}, callback) -> :Set(n, silent) :Get()
	  Page.AddDropdown("Name", {"A","B"}, callback, default)          -> :Set(v, silent) :Get() :Refresh(list)
	  Page.AddColourPicker("Name", Color3, callback)                  -> :Set(color, silent) :Get()
	  Page.AddTextbox("Name", placeholder, callback)                  -> :Set(text) :Get()
	  Page.AddKeybind("Name", Enum.KeyCode.F, callback)               -> :Set(keycode) :Get()
	  MainUI.Notify(title, text, duration, "Info"|"Success"|"Warning"|"Error")
	  MainUI.Toggle(visible?)   MainUI.Destroy()
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")

local LocalPlayer = Players.LocalPlayer

local NovaUI = {}
NovaUI.Version = "2.0.0"
NovaUI._windows = {}

local FONT = Enum.Font.Gotham
local FONT_MED = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

local DEFAULT_THEME = {
	Background   = Color3.fromRGB(13, 14, 19),
	Sidebar      = Color3.fromRGB(17, 18, 25),
	Element      = Color3.fromRGB(23, 25, 33),
	ElementHover = Color3.fromRGB(30, 32, 43),
	Field        = Color3.fromRGB(15, 16, 22),
	Stroke       = Color3.fromRGB(40, 43, 56),
	Text         = Color3.fromRGB(236, 238, 245),
	SubText      = Color3.fromRGB(138, 143, 163),
	Accent       = Color3.fromRGB(124, 92, 255),
	Accent2      = Color3.fromRGB(56, 189, 248),
	Success      = Color3.fromRGB(34, 197, 94),
	Warning      = Color3.fromRGB(245, 158, 11),
	Error        = Color3.fromRGB(239, 68, 68),
}

---------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------

local function create(className, props, children)
	local inst = Instance.new(className)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	if inst:IsA("TextButton") then
		inst.Text = ""
		inst.AutoButtonColor = false
	end
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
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

local function addStroke(parent, color, transparency, thickness)
	return create("UIStroke", {
		Color = color,
		Transparency = transparency or 0,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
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

local function addGradient(parent, theme, rotation)
	return create("UIGradient", {
		Color = ColorSequence.new(theme.Accent, theme.Accent2),
		Rotation = rotation or 0,
		Parent = parent,
	})
end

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

local function safeCall(fn, ...)
	if typeof(fn) ~= "function" then
		return
	end
	local args = table.pack(...)
	task.spawn(function()
		local ok, err = pcall(fn, table.unpack(args, 1, args.n))
		if not ok then
			warn("[NovaUI] callback error: " .. tostring(err))
		end
	end)
end

-- lets every method work with both Obj.Method(...) and Obj:Method(...)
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

-- chevron drawn from two bars (no image assets needed)
local CHEVRON = {
	down  = { { UDim2.new(0.5, -2, 0.5, 0), 45 }, { UDim2.new(0.5, 2, 0.5, 0), -45 } },
	up    = { { UDim2.new(0.5, -2, 0.5, 0), -45 }, { UDim2.new(0.5, 2, 0.5, 0), 45 } },
	right = { { UDim2.new(0.5, 0, 0.5, -2), 45 }, { UDim2.new(0.5, 0, 0.5, 2), -45 } },
}

local function makeChevron(parent, color, dir)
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
			BackgroundColor3 = color,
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

local function ripple(button)
	local mouse = UserInputService:GetMouseLocation()
	local abs = button.AbsolutePosition
	local size = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 2.2
	local circle = create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mouse.X - abs.X, mouse.Y - abs.Y),
		Size = UDim2.fromOffset(0, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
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

---------------------------------------------------------------------
-- Window
---------------------------------------------------------------------

NovaUI.Load = bind(NovaUI, function(title, options)
	title = tostring(title or "NovaUI")
	if typeof(options) == "string" then
		options = { Subtitle = options }
	end
	options = options or {}

	local theme = table.clone(DEFAULT_THEME)
	if options.Theme then
		for k, v in pairs(options.Theme) do
			theme[k] = v
		end
	end
	if options.Accent then theme.Accent = options.Accent end
	if options.Accent2 then theme.Accent2 = options.Accent2 end

	local toggleKey = options.ToggleKey or Enum.KeyCode.RightShift
	local windowSize = options.Size or UDim2.fromOffset(640, 430)

	local guiName = "NovaUI_" .. title
	if NovaUI._windows[guiName] then
		NovaUI._windows[guiName].Destroy()
	end

	local Window = { Theme = theme, Pages = {} }
	NovaUI._windows[guiName] = Window

	local connections = {}
	local function connect(signal, fn)
		local c = signal:Connect(fn)
		table.insert(connections, c)
		return c
	end

	local playerGui = LocalPlayer:WaitForChild("PlayerGui")

	local ScreenGui = create("ScreenGui", {
		Name = guiName,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 50,
		Parent = playerGui,
	})

	local Holder = create("Frame", {
		Name = "Holder",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = windowSize,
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
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = 0.4,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		ZIndex = 0,
		Parent = Holder,
	})

	local Main = create("Frame", {
		Name = "Main",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = theme.Background,
		ClipsDescendants = true,
		ZIndex = 1,
		Parent = Holder,
	})
	round(Main, 12)
	addStroke(Main, theme.Stroke, 0)

	-- Sidebar ---------------------------------------------------------
	local Sidebar = create("Frame", {
		Name = "Sidebar",
		Size = UDim2.new(0, 184, 1, 0),
		BackgroundColor3 = theme.Sidebar,
		Parent = Main,
	})
	round(Sidebar, 12)
	create("Frame", { -- squares off the right corners
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 12, 1, 0),
		BackgroundColor3 = theme.Sidebar,
		Parent = Sidebar,
	})
	create("Frame", {
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundColor3 = theme.Stroke,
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
		BackgroundColor3 = Color3.new(1, 1, 1),
		Parent = Brand,
	})
	round(Logo, 9)
	addGradient(Logo, theme, 45)
	label({
		Size = UDim2.fromScale(1, 1),
		Text = string.upper(title:sub(1, 1)),
		Font = FONT_BOLD,
		TextSize = 16,
		TextColor3 = Color3.new(1, 1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = Logo,
	})
	label({
		Position = UDim2.new(0, 58, 0, 15),
		Size = UDim2.new(1, -66, 0, 18),
		Text = title,
		Font = FONT_BOLD,
		TextSize = 15,
		TextColor3 = theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = Brand,
	})
	label({
		Position = UDim2.new(0, 58, 0, 34),
		Size = UDim2.new(1, -66, 0, 14),
		Text = options.Subtitle or ("NovaUI v" .. NovaUI.Version),
		TextSize = 12,
		TextColor3 = theme.SubText,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = Brand,
	})

	local MenuLabel = label({
		Position = UDim2.new(0, 18, 0, 70),
		Size = UDim2.new(1, -36, 0, 12),
		Text = "MENU",
		Font = FONT_BOLD,
		TextSize = 10,
		TextColor3 = theme.SubText,
		TextTransparency = 0.35,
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
		BackgroundColor3 = theme.Element,
		Parent = Sidebar,
	})
	round(Footer, 10)
	addStroke(Footer, theme.Stroke, 0.4)
	local Avatar = create("ImageLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 9, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = theme.Stroke,
		Parent = Footer,
	})
	round(Avatar)
	label({
		Position = UDim2.new(0, 48, 0, 9),
		Size = UDim2.new(1, -56, 0, 15),
		Text = LocalPlayer.DisplayName,
		Font = FONT_MED,
		TextSize = 13,
		TextColor3 = theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = Footer,
	})
	label({
		Position = UDim2.new(0, 48, 0, 25),
		Size = UDim2.new(1, -56, 0, 13),
		Text = "@" .. LocalPlayer.Name,
		TextSize = 11,
		TextColor3 = theme.SubText,
		TextTruncate = Enum.TextTruncate.AtEnd,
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
		Size = UDim2.new(1, 0, 0, 58),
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
		TextColor3 = theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = Header,
	})
	create("Frame", {
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = theme.Stroke,
		BackgroundTransparency = 0.3,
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

	local function controlButton(order, hoverColor)
		local b = create("TextButton", {
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = theme.Element,
			BackgroundTransparency = 1,
			LayoutOrder = order,
			Parent = Controls,
		})
		round(b, 8)
		local st = addStroke(b, theme.Stroke, 1)
		local glyphs = {}
		b.MouseEnter:Connect(function()
			tween(b, 0.2, { BackgroundTransparency = 0, BackgroundColor3 = hoverColor or theme.ElementHover })
			tween(st, 0.2, { Transparency = hoverColor and 1 or 0.2 })
			for _, g in ipairs(glyphs) do
				tween(g, 0.2, { BackgroundColor3 = theme.Text })
			end
		end)
		b.MouseLeave:Connect(function()
			tween(b, 0.2, { BackgroundTransparency = 1, BackgroundColor3 = theme.Element })
			tween(st, 0.2, { Transparency = 1 })
			for _, g in ipairs(glyphs) do
				tween(g, 0.2, { BackgroundColor3 = theme.SubText })
			end
		end)
		local function glyph(w, rot)
			local g = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(w, 2),
				Rotation = rot or 0,
				BackgroundColor3 = theme.SubText,
				Parent = b,
			})
			round(g)
			table.insert(glyphs, g)
		end
		return b, glyph
	end

	local MinBtn, minGlyph = controlButton(1)
	minGlyph(10)
	local CloseBtn, closeGlyph = controlButton(2, theme.Error)
	closeGlyph(12, 45)
	closeGlyph(12, -45)

	local PagesHolder = create("Frame", {
		Name = "Pages",
		Position = UDim2.new(0, 0, 0, 58),
		Size = UDim2.new(1, 0, 1, -58),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = Content,
	})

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

	local function notify(nTitle, text, duration, kind)
		if typeof(nTitle) == "table" then
			local o = nTitle
			nTitle, text, duration, kind = o.Title, o.Content or o.Text, o.Duration, o.Type
		end
		duration = duration or 4
		local color = theme[kind or ""] or theme.Accent
		if kind == "Info" then color = theme.Accent end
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
			BackgroundColor3 = theme.Element,
			Parent = slot,
		})
		round(card, 10)
		addStroke(card, theme.Stroke, 0)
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
			BackgroundColor3 = color,
			Parent = row,
		})
		round(dot)
		label({
			Position = UDim2.new(0, 16, 0, 0),
			Size = UDim2.new(1, -16, 1, 0),
			Text = tostring(nTitle or "Notification"),
			Font = FONT_BOLD,
			TextSize = 14,
			TextColor3 = theme.Text,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = row,
		})
		if text and text ~= "" then
			label({
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = tostring(text),
				TextSize = 13,
				TextColor3 = theme.SubText,
				TextWrapped = true,
				RichText = true,
				LayoutOrder = 2,
				Parent = card,
			})
		end
		local track = create("Frame", {
			Size = UDim2.new(1, 0, 0, 2),
			BackgroundColor3 = theme.Stroke,
			LayoutOrder = 3,
			Parent = card,
		})
		round(track)
		local fill = create("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = color,
			Parent = track,
		})
		round(fill)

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
	Window.Notify = bind(Window, notify)

	-- Dragging --------------------------------------------------------
	local dragging, dragStart, startPos = false, nil, nil
	local function beginDrag(input)
		if isPress(input) then
			dragging = true
			dragStart = input.Position
			startPos = Holder.Position
		end
	end
	Brand.InputBegan:Connect(beginDrag)
	Header.InputBegan:Connect(beginDrag)
	connect(UserInputService.InputChanged, function(input)
		if dragging and isMove(input) then
			local d = input.Position - dragStart
			tween(Holder, 0.09, {
				Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + d.X,
					startPos.Y.Scale, startPos.Y.Offset + d.Y
				),
			}, Enum.EasingStyle.Sine)
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if isPress(input) then
			dragging = false
		end
	end)

	-- Minimise / visibility ------------------------------------------
	local minimized = false
	MinBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		if minimized then
			TabList.Visible, Footer.Visible, MenuLabel.Visible = false, false, false
			tween(Holder, 0.4, { Size = UDim2.new(windowSize.X.Scale, windowSize.X.Offset, 0, 58) })
		else
			tween(Holder, 0.4, { Size = windowSize })
			task.delay(0.15, function()
				if not minimized then
					TabList.Visible, Footer.Visible, MenuLabel.Visible = true, true, true
				end
			end)
		end
	end)

	local visible = true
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
	Window.Toggle = bind(Window, setVisible)

	CloseBtn.MouseButton1Click:Connect(function()
		setVisible(false)
		notify("UI hidden", "Press <b>" .. toggleKey.Name .. "</b> to open it again.", 3)
	end)

	connect(UserInputService.InputBegan, function(input, gameProcessed)
		if gameProcessed then return end
		if input.KeyCode == toggleKey then
			setVisible()
		end
	end)

	Window.Destroy = bind(Window, function()
		for _, c in ipairs(connections) do
			c:Disconnect()
		end
		table.clear(connections)
		ScreenGui:Destroy()
		if NovaUI._windows[guiName] == Window then
			NovaUI._windows[guiName] = nil
		end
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

	Window.AddPage = bind(Window, function(name, a, b)
		name = tostring(name or "Page")
		-- supports AddPage(name, icon) and the old AddPage(name, searchBar, icon)
		local icon = a
		if typeof(a) == "boolean" or a == nil then
			icon = b
		end
		if typeof(icon) ~= "string" or icon == "" then
			icon = nil
		end
		local iconIsImage = icon ~= nil and (icon:find("^rbxassetid://") or icon:find("^http")) ~= nil
		pageCount += 1

		local Page = { Name = name }
		table.insert(Window.Pages, Page)

		-- tab button
		local Tab = create("TextButton", {
			Size = UDim2.new(1, 0, 0, 38),
			BackgroundColor3 = theme.Element,
			BackgroundTransparency = 1,
			LayoutOrder = pageCount,
			Parent = TabList,
		})
		round(Tab, 8)
		local TabStroke = addStroke(Tab, theme.Stroke, 1)

		local Indicator = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, -10, 0.5, 0),
			Size = UDim2.fromOffset(3, 0),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = Tab,
		})
		round(Indicator, 2)
		addGradient(Indicator, theme, 90)

		local IconBox = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 8, 0.5, 0),
			Size = UDim2.fromOffset(24, 24),
			BackgroundColor3 = theme.Element,
			Parent = Tab,
		})
		round(IconBox, 7)
		local IconFill = create("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			Parent = IconBox,
		})
		round(IconFill, 7)
		addGradient(IconFill, theme, 45)

		local IconGlyph
		if iconIsImage then
			IconGlyph = create("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(14, 14),
				BackgroundTransparency = 1,
				Image = icon,
				ImageColor3 = theme.SubText,
				ZIndex = 2,
				Parent = IconBox,
			})
		else
			IconGlyph = label({
				Size = UDim2.fromScale(1, 1),
				Text = icon or string.upper(name:sub(1, 1)),
				Font = FONT_BOLD,
				TextSize = 12,
				TextColor3 = theme.SubText,
				TextXAlignment = Enum.TextXAlignment.Center,
				ZIndex = 2,
				Parent = IconBox,
			})
		end

		local TabLabel = label({
			Position = UDim2.new(0, 42, 0, 0),
			Size = UDim2.new(1, -48, 1, 0),
			Text = name,
			Font = FONT_MED,
			TextSize = 13,
			TextColor3 = theme.SubText,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = Tab,
		})

		-- page container
		local PageFrame = create("ScrollingFrame", {
			Name = name,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = theme.Stroke,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Visible = false,
			Parent = PagesHolder,
		})
		local PagePadding = addPadding(PageFrame, 14, 16, 18, 18)
		create("UIListLayout", {
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = PageFrame,
		})

		local active = false
		Page._setActive = function(on)
			active = on
			local iconProp = iconIsImage and "ImageColor3" or "TextColor3"
			tween(Tab, 0.25, { BackgroundTransparency = on and 0 or 1 })
			tween(TabStroke, 0.25, { Transparency = on and 0.4 or 1 })
			tween(Indicator, 0.3, { Size = UDim2.fromOffset(3, on and 20 or 0) })
			tween(IconFill, 0.25, { BackgroundTransparency = on and 0 or 1 })
			tween(IconGlyph, 0.25, { [iconProp] = on and Color3.new(1, 1, 1) or theme.SubText })
			tween(TabLabel, 0.25, { TextColor3 = on and theme.Text or theme.SubText })
			PageFrame.Visible = on
			if on then
				PagePadding.PaddingTop = UDim.new(0, 30)
				tween(PagePadding, 0.4, { PaddingTop = UDim.new(0, 14) })
			end
		end

		Tab.MouseEnter:Connect(function()
			if not active then
				tween(Tab, 0.2, { BackgroundTransparency = 0.5 })
				tween(TabLabel, 0.2, { TextColor3 = theme.Text })
			end
		end)
		Tab.MouseLeave:Connect(function()
			if not active then
				tween(Tab, 0.2, { BackgroundTransparency = 1 })
				tween(TabLabel, 0.2, { TextColor3 = theme.SubText })
			end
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

		local function baseElement(height, asButton)
			local el = create(asButton and "TextButton" or "Frame", {
				Size = UDim2.new(1, 0, 0, height),
				BackgroundColor3 = theme.Element,
				LayoutOrder = nextOrder(),
				Parent = PageFrame,
			})
			round(el, 8)
			local st = addStroke(el, theme.Stroke, 0.35)
			return el, st
		end

		local function hoverEffect(target, st)
			target.MouseEnter:Connect(function()
				tween(target, 0.2, { BackgroundColor3 = theme.ElementHover })
				tween(st, 0.2, { Transparency = 0 })
			end)
			target.MouseLeave:Connect(function()
				tween(target, 0.2, { BackgroundColor3 = theme.Element })
				tween(st, 0.2, { Transparency = 0.35 })
			end)
		end

		local function titleText(parent, text, height, widthOffset)
			return label({
				Position = UDim2.new(0, 14, 0, 0),
				Size = UDim2.new(1, widthOffset or -28, 0, height or 42),
				Text = tostring(text),
				Font = FONT_MED,
				TextSize = 14,
				TextColor3 = theme.Text,
				TextTruncate = Enum.TextTruncate.AtEnd,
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
			local lbl = label({
				Position = UDim2.new(0, 2, 0, 6),
				Size = UDim2.new(0, 0, 0, 14),
				Text = text,
				Font = FONT_BOLD,
				TextSize = 11,
				TextColor3 = theme.SubText,
				Parent = sec,
			})
			local line = create("Frame", {
				BackgroundColor3 = theme.Stroke,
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
			return obj
		end)

		-- Label -------------------------------------------------------
		Page.AddLabel = bind(Page, function(text)
			local el = create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = theme.Element,
				BackgroundTransparency = 0.5,
				LayoutOrder = nextOrder(),
				Parent = PageFrame,
			})
			round(el, 8)
			addStroke(el, theme.Stroke, 0.6)
			addPadding(el, 11, 11, 14, 14)
			local lbl = label({
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Text = tostring(text or ""),
				TextSize = 13,
				TextColor3 = theme.SubText,
				TextWrapped = true,
				RichText = true,
				Parent = el,
			})
			local obj = {}
			obj.Set = bind(obj, function(t) lbl.Text = tostring(t) end)
			obj.Get = bind(obj, function() return lbl.Text end)
			return obj
		end)

		-- Button ------------------------------------------------------
		Page.AddButton = bind(Page, function(name, callback)
			local el, st = baseElement(42, true)
			el.ClipsDescendants = true
			local title = titleText(el, name, 42, -50)
			local chev = makeChevron(el, theme.SubText, "right")
			chev.Position = UDim2.new(1, -22, 0.5, 0)
			local press = create("UIScale", { Parent = el })

			hoverEffect(el, st)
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
			return obj
		end)

		-- Toggle ------------------------------------------------------
		Page.AddToggle = bind(Page, function(name, default, callback)
			if typeof(default) == "function" then
				callback, default = default, false
			end
			local el, st = baseElement(42, true)
			titleText(el, name, 42, -80)
			hoverEffect(el, st)

			local switch = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -14, 0.5, 0),
				Size = UDim2.fromOffset(40, 22),
				BackgroundColor3 = theme.Field,
				Parent = el,
			})
			round(switch)
			local swStroke = addStroke(switch, theme.Stroke, 0)
			local fill = create("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1,
				Parent = switch,
			})
			round(fill)
			addGradient(fill, theme, 0)
			local knob = create("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 4, 0.5, 0),
				Size = UDim2.fromOffset(14, 14),
				BackgroundColor3 = theme.SubText,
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
					BackgroundColor3 = state and Color3.new(1, 1, 1) or theme.SubText,
				})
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
			return obj
		end)

		-- Slider ------------------------------------------------------
		Page.AddSlider = bind(Page, function(name, a, b, c, d)
			local opts, callback
			if typeof(a) == "table" then
				opts, callback = a, b
			else
				opts, callback = { Min = a, Max = b, Default = c }, d
			end
			local min = opts.Min or 0
			local max = opts.Max or 100
			if max <= min then max = min + 1 end
			local inc = opts.Increment or (opts.Decimals and 10 ^ -opts.Decimals) or 1
			local suffix = opts.Suffix or ""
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

			local value = snap(opts.Default or opts.Def or min)

			local el, st = baseElement(58, false)
			titleText(el, name, 38, -110)
			hoverEffect(el, st)

			local valueBox = create("TextBox", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -14, 0, 10),
				Size = UDim2.new(0, 0, 0, 20),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = theme.Field,
				Font = FONT_MED,
				TextSize = 12,
				TextColor3 = theme.Text,
				ClearTextOnFocus = false,
				Text = fmt(value) .. suffix,
				Parent = el,
			})
			round(valueBox, 6)
			local vbStroke = addStroke(valueBox, theme.Stroke, 0)
			addPadding(valueBox, 0, 0, 8, 8)
			create("UISizeConstraint", { MinSize = Vector2.new(44, 20), Parent = valueBox })

			local track = create("Frame", {
				Position = UDim2.new(0, 14, 0, 40),
				Size = UDim2.new(1, -28, 0, 6),
				BackgroundColor3 = theme.Field,
				Parent = el,
			})
			round(track)
			local fill = create("Frame", {
				Size = UDim2.fromScale(0, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Parent = track,
			})
			round(fill)
			addGradient(fill, theme, 0)
			local knob = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.fromOffset(14, 14),
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 2,
				Parent = track,
			})
			round(knob)
			addStroke(knob, theme.Accent, 0, 2)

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
				tween(vbStroke, 0.2, { Color = theme.Accent })
			end)
			valueBox.FocusLost:Connect(function()
				tween(vbStroke, 0.2, { Color = theme.Stroke })
				local n = tonumber((valueBox.Text:gsub("[^%d%.%-]", "")))
				if n then
					obj.Set(n)
				end
				valueBox.Text = fmt(value) .. suffix
			end)

			return obj
		end)

		-- Dropdown ----------------------------------------------------
		Page.AddDropdown = bind(Page, function(name, list, callback, default)
			local options = list or {}
			local selected = default
			local open = false
			local ITEM_H, MAX_SHOWN = 30, 6

			local el, st = baseElement(42, false)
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
				Text = tostring(name),
				Font = FONT_MED,
				TextSize = 14,
				TextColor3 = theme.Text,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = header,
			})
			local valueLbl = label({
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -38, 0.5, 0),
				Size = UDim2.new(0.5, -30, 0, 16),
				Text = selected ~= nil and tostring(selected) or "Select...",
				TextSize = 13,
				TextColor3 = theme.SubText,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Parent = header,
			})
			local chev, setChev = makeChevron(header, theme.SubText, "down")
			chev.Position = UDim2.new(1, -22, 0.5, 0)

			create("Frame", {
				Position = UDim2.new(0, 12, 0, 42),
				Size = UDim2.new(1, -24, 0, 1),
				BackgroundColor3 = theme.Stroke,
				BackgroundTransparency = 0.3,
				Parent = el,
			})

			local listFrame = create("ScrollingFrame", {
				Position = UDim2.new(0, 8, 0, 50),
				Size = UDim2.new(1, -16, 0, 0),
				BackgroundTransparency = 1,
				ScrollBarThickness = 2,
				ScrollBarImageColor3 = theme.Stroke,
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				Parent = el,
			})
			create("UIListLayout", {
				Padding = UDim.new(0, 3),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = listFrame,
			})

			local items = {}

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

			local function paint(animate)
				local t = animate and 0.2 or 0
				for _, item in ipairs(items) do
					local isSel = item.Value == selected
					tween(item.Label, t, { TextColor3 = isSel and theme.Text or theme.SubText })
					tween(item.Dot, t, { Size = isSel and UDim2.fromOffset(6, 6) or UDim2.fromOffset(0, 0) })
					tween(item.Button, t, { BackgroundTransparency = isSel and 0.2 or 1 })
				end
			end

			local obj = {}

			local function build()
				for _, item in ipairs(items) do
					item.Button:Destroy()
				end
				table.clear(items)
				for i, opt in ipairs(options) do
					local btn = create("TextButton", {
						Size = UDim2.new(1, -4, 0, ITEM_H),
						BackgroundColor3 = theme.Field,
						BackgroundTransparency = 1,
						LayoutOrder = i,
						Parent = listFrame,
					})
					round(btn, 6)
					local dot = create("Frame", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(0, 13, 0.5, 0),
						Size = UDim2.fromOffset(0, 0),
						BackgroundColor3 = Color3.new(1, 1, 1),
						Parent = btn,
					})
					round(dot)
					addGradient(dot, theme, 0)
					local lbl = label({
						Position = UDim2.new(0, 24, 0, 0),
						Size = UDim2.new(1, -30, 1, 0),
						Text = tostring(opt),
						TextSize = 13,
						TextColor3 = theme.SubText,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Parent = btn,
					})
					local item = { Value = opt, Button = btn, Dot = dot, Label = lbl }
					table.insert(items, item)

					btn.MouseEnter:Connect(function()
						if item.Value ~= selected then
							tween(btn, 0.15, { BackgroundTransparency = 0.5 })
							tween(lbl, 0.15, { TextColor3 = theme.Text })
						end
					end)
					btn.MouseLeave:Connect(function()
						if item.Value ~= selected then
							tween(btn, 0.15, { BackgroundTransparency = 1 })
							tween(lbl, 0.15, { TextColor3 = theme.SubText })
						end
					end)
					btn.MouseButton1Click:Connect(function()
						obj.Set(opt)
						open = false
						resize(true)
					end)
				end
				paint(false)
			end

			obj.Set = bind(obj, function(v, silent)
				selected = v
				valueLbl.Text = v ~= nil and tostring(v) or "Select..."
				paint(true)
				if not silent then safeCall(callback, v) end
			end)
			obj.Get = bind(obj, function() return selected end)
			obj.Refresh = bind(obj, function(newList, keepSelection)
				options = newList or {}
				if not (keepSelection and table.find(options, selected)) then
					selected = nil
					valueLbl.Text = "Select..."
				end
				build()
				resize(true)
			end)
			obj.Open = bind(obj, function(v)
				open = v == nil and true or v
				resize(true)
			end)

			header.MouseButton1Click:Connect(function()
				open = not open
				resize(true)
			end)

			build()
			resize(false)
			return obj
		end)

		-- Colour picker -----------------------------------------------
		Page.AddColourPicker = bind(Page, function(name, default, callback)
			if typeof(default) == "function" then
				callback, default = default, nil
			end
			local color = default or Color3.fromRGB(255, 255, 255)
			local h, s, v = color:ToHSV()
			local open = false
			local OPEN_H = 246

			local el, st = baseElement(42, false)
			el.ClipsDescendants = true
			hoverEffect(el, st)

			local header = create("TextButton", {
				Size = UDim2.new(1, 0, 0, 42),
				BackgroundTransparency = 1,
				Parent = el,
			})
			titleText(header, name, 42, -100)
			local swatch = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -38, 0.5, 0),
				Size = UDim2.fromOffset(38, 20),
				BackgroundColor3 = color,
				Parent = header,
			})
			round(swatch, 6)
			addStroke(swatch, theme.Stroke, 0)
			local chev, setChev = makeChevron(header, theme.SubText, "down")
			chev.Position = UDim2.new(1, -22, 0.5, 0)

			create("Frame", {
				Position = UDim2.new(0, 12, 0, 42),
				Size = UDim2.new(1, -24, 0, 1),
				BackgroundColor3 = theme.Stroke,
				BackgroundTransparency = 0.3,
				Parent = el,
			})

			-- saturation / value square
			local svBox = create("Frame", {
				Position = UDim2.new(0, 14, 0, 54),
				Size = UDim2.new(1, -28, 0, 120),
				BackgroundColor3 = Color3.fromHSV(h, 1, 1),
				Parent = el,
			})
			round(svBox, 6)
			local satLayer = create("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Parent = svBox,
			})
			round(satLayer, 6)
			create("UIGradient", {
				Transparency = NumberSequence.new(0, 1),
				Parent = satLayer,
			})
			local valLayer = create("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(0, 0, 0),
				Parent = svBox,
			})
			round(valLayer, 6)
			create("UIGradient", {
				Transparency = NumberSequence.new(1, 0),
				Rotation = 90,
				Parent = valLayer,
			})
			local svCursor = create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromOffset(12, 12),
				BackgroundColor3 = color,
				ZIndex = 5,
				Parent = svBox,
			})
			round(svCursor)
			addStroke(svCursor, Color3.new(1, 1, 1), 0, 2)
			local svHit = create("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 4,
				Parent = svBox,
			})

			-- hue bar
			local hueBar = create("Frame", {
				Position = UDim2.new(0, 14, 0, 184),
				Size = UDim2.new(1, -28, 0, 10),
				BackgroundColor3 = Color3.new(1, 1, 1),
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
				BackgroundColor3 = Color3.new(1, 1, 1),
				ZIndex = 3,
				Parent = hueBar,
			})
			round(hueCursor, 3)
			addStroke(hueCursor, theme.Background, 0, 1)
			local hueHit = create("TextButton", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.fromScale(0, 0.5),
				Size = UDim2.new(1, 0, 0, 22),
				BackgroundTransparency = 1,
				ZIndex = 4,
				Parent = hueBar,
			})

			-- hex + rgb row
			local hexBox = create("TextBox", {
				Position = UDim2.new(0, 14, 0, 206),
				Size = UDim2.fromOffset(100, 26),
				BackgroundColor3 = theme.Field,
				Font = FONT_MED,
				TextSize = 12,
				TextColor3 = theme.Text,
				ClearTextOnFocus = false,
				Text = "",
				Parent = el,
			})
			round(hexBox, 6)
			local hexStroke = addStroke(hexBox, theme.Stroke, 0)
			local rgbLbl = label({
				Position = UDim2.new(0, 122, 0, 206),
				Size = UDim2.new(1, -136, 0, 26),
				Text = "",
				TextSize = 12,
				TextColor3 = theme.SubText,
				TextXAlignment = Enum.TextXAlignment.Right,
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
				tween(hexStroke, 0.2, { Color = theme.Accent })
			end)
			hexBox.FocusLost:Connect(function()
				tween(hexStroke, 0.2, { Color = theme.Stroke })
				local ok, parsed = pcall(Color3.fromHex, (hexBox.Text:gsub("#", "")))
				if ok and parsed then
					h, s, v = parsed:ToHSV()
				end
				hexBox.Text = ""
				apply(not ok)
			end)

			local function setOpen(o)
				open = o
				tween(el, 0.35, { Size = UDim2.new(1, 0, 0, open and OPEN_H or 42) })
				setChev(open and "up" or "down", true)
			end
			header.MouseButton1Click:Connect(function()
				setOpen(not open)
			end)

			local obj = {}
			obj.Set = bind(obj, function(c, silent)
				h, s, v = c:ToHSV()
				apply(silent)
			end)
			obj.Get = bind(obj, function() return color end)
			return obj
		end)
		Page.AddColorPicker = Page.AddColourPicker

		-- Textbox -----------------------------------------------------
		Page.AddTextbox = bind(Page, function(name, placeholder, callback)
			if typeof(placeholder) == "function" then
				callback, placeholder = placeholder, nil
			end
			local el, st = baseElement(42, false)
			titleText(el, name, 42, -190)
			hoverEffect(el, st)

			local field = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.fromOffset(160, 26),
				BackgroundColor3 = theme.Field,
				ClipsDescendants = true,
				Parent = el,
			})
			round(field, 6)
			local fStroke = addStroke(field, theme.Stroke, 0)
			local box = create("TextBox", {
				Position = UDim2.new(0, 8, 0, 0),
				Size = UDim2.new(1, -16, 1, 0),
				BackgroundTransparency = 1,
				Font = FONT,
				TextSize = 12,
				TextColor3 = theme.Text,
				PlaceholderText = placeholder or "Type here...",
				PlaceholderColor3 = theme.SubText,
				TextXAlignment = Enum.TextXAlignment.Left,
				ClearTextOnFocus = false,
				Text = "",
				Parent = field,
			})
			box.Focused:Connect(function()
				tween(fStroke, 0.2, { Color = theme.Accent })
			end)
			box.FocusLost:Connect(function(enterPressed)
				tween(fStroke, 0.2, { Color = theme.Stroke })
				safeCall(callback, box.Text, enterPressed)
			end)

			local obj = {}
			obj.Set = bind(obj, function(t) box.Text = tostring(t) end)
			obj.Get = bind(obj, function() return box.Text end)
			return obj
		end)

		-- Keybind -----------------------------------------------------
		Page.AddKeybind = bind(Page, function(name, default, callback)
			if typeof(default) == "function" then
				callback, default = default, nil
			end
			local key = default
			local listening = false

			local el, st = baseElement(42, false)
			titleText(el, name, 42, -130)
			hoverEffect(el, st)

			local pill = create("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -12, 0.5, 0),
				Size = UDim2.new(0, 0, 0, 24),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = theme.Field,
				Font = FONT_MED,
				TextSize = 12,
				TextColor3 = theme.Text,
				Text = key and key.Name or "None",
				Parent = el,
			})
			round(pill, 6)
			local pStroke = addStroke(pill, theme.Stroke, 0)
			addPadding(pill, 0, 0, 10, 10)
			create("UISizeConstraint", { MinSize = Vector2.new(44, 24), Parent = pill })

			local function refresh()
				pill.Text = listening and "..." or (key and key.Name or "None")
				tween(pStroke, 0.2, { Color = listening and theme.Accent or theme.Stroke })
			end

			pill.MouseButton1Click:Connect(function()
				listening = true
				refresh()
			end)

			connect(UserInputService.InputBegan, function(input, gameProcessed)
				if listening then
					if input.UserInputType == Enum.UserInputType.Keyboard then
						if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
							key = nil
						else
							key = input.KeyCode
						end
						listening = false
						refresh()
					end
					return
				end
				if not gameProcessed and key and input.KeyCode == key then
					safeCall(callback, key)
				end
			end)

			local obj = {}
			obj.Set = bind(obj, function(k) key = k; refresh() end)
			obj.Get = bind(obj, function() return key end)
			return obj
		end)

		if not currentPage then
			selectPage(Page)
		end
		return Page
	end)

	Window.SelectPage = bind(Window, function(page)
		selectPage(page)
	end)

	-- open animation
	tween(WindowScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)

	return Window
end)

return NovaUI
