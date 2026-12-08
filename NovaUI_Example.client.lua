-- LocalScript → StarterPlayer > StarterPlayerScripts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NovaUI = require(ReplicatedStorage:WaitForChild("NovaUI"))
local LocalPlayer = Players.LocalPlayer

local MainUI = NovaUI.Load("Nova Hub", {
	Subtitle = "Premium edition",
	ToggleKey = Enum.KeyCode.RightShift,
	-- Accent = Color3.fromRGB(255, 90, 140), Accent2 = Color3.fromRGB(255, 180, 80), -- try other gradients
})

-- HOME ----------------------------------------------------------------
local Home = MainUI.AddPage("Home")

Home.AddSection("Welcome")
Home.AddLabel("Welcome to <b>NovaUI v2</b>. Drag the window from the top bar, press <b>RightShift</b> to hide or show it.")

Home.AddButton("Send a notification", function()
	MainUI.Notify("Hello!", "Everything is working.", 3, "Success")
end)

local GodToggle = Home.AddToggle("God mode", false, function(on)
	print("God mode:", on)
end)

Home.AddSection("Movement")
Home.AddSlider("WalkSpeed", { Min = 16, Max = 100, Default = 16 }, function(value)
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = value end
end)
Home.AddSlider("JumpPower", { Min = 0, Max = 200, Default = 50, Increment = 5 }, function(value)
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = value
	end
end)

-- VISUALS -------------------------------------------------------------
local Visuals = MainUI.AddPage("Visuals")

Visuals.AddSection("Camera")
Visuals.AddSlider("Field of view", { Min = 50, Max = 120, Default = 70, Suffix = "°" }, function(value)
	workspace.CurrentCamera.FieldOfView = value
end)

Visuals.AddSection("World")
Visuals.AddDropdown("Time of day", { "Morning", "Noon", "Sunset", "Night" }, function(choice)
	local times = { Morning = 8, Noon = 12, Sunset = 18, Night = 0 }
	game:GetService("Lighting").ClockTime = times[choice]
end, "Noon")

Visuals.AddColourPicker("Ambient colour", Color3.fromRGB(124, 92, 255), function(colour)
	game:GetService("Lighting").Ambient = colour
end)

-- SETTINGS ------------------------------------------------------------
local Settings = MainUI.AddPage("Settings")

Settings.AddSection("General")
Settings.AddTextbox("Nickname", "Type a name...", function(text, enterPressed)
	if enterPressed then
		MainUI.Notify("Nickname set", text, 3)
	end
end)
Settings.AddKeybind("Toggle god mode", Enum.KeyCode.G, function()
	GodToggle.Toggle()
end)

Settings.AddSection("Danger zone")
Settings.AddButton("Destroy UI", function()
	MainUI.Destroy()
end)
