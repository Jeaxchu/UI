-- NovaUI v2 demo
-- Load the library straight from GitHub:
local UILibrary = loadstring(game:HttpGet("https://raw.githubusercontent.com/Jeaxchu/UI/refs/heads/main/NovaUI.lua"))()
-- (or, with the ModuleScript in ReplicatedStorage:  local UILibrary = require(game.ReplicatedStorage.NovaUI))

local Tabs = UILibrary.Load("NovaUI Demo", { Subtitle = "v" .. UILibrary.Version, Theme = "Dark" })

---------------------------------------------------------------- Home
local Home = Tabs.AddPage("Home", false, "🏠")

Home.AddSection("Welcome")
Home.AddLabel("A clean, modern UI library. Press RightShift to hide or show it. Drag the corner ◢ to resize.")

Home.AddButtonRow({
	{ Text = "Notify", Style = "Primary", Callback = function()
		Tabs.Notify({ Title = "It works!", Content = "Notifications slide in and auto-dismiss.", Type = "Success" })
	end },
	{ Text = "Dialog", Callback = function()
		Tabs.Dialog({
			Title = "Are you sure?",
			Content = "This is a modal dialog.",
			Buttons = {
				{ Text = "Cancel" },
				{ Text = "Confirm", Style = "Primary", Callback = function()
					Tabs.Notify({ Title = "Confirmed" })
				end },
			},
		})
	end },
})

Home.AddButton("Auto Skip", function()
	local Players = game:GetService("Players")

	local player = Players.LocalPlayer
	local character = player.Character or player.CharacterAdded:Wait()

	local destination = workspace:WaitForChild("Section1"):WaitForChild("OfficeTeleA")
	local rootPart = character:WaitForChild("HumanoidRootPart")

	-- Teleport the player to OfficeTeleA
	rootPart.CFrame = destination.CFrame * CFrame.new(0, 3, 0)

	-- Stop any leftover movement
	rootPart.AssemblyLinearVelocity = Vector3.zero
	rootPart.AssemblyAngularVelocity = Vector3.zero
end)

local Loading = Home.AddProgress("Loading", 0.25)
Home.AddButton("Advance progress", function()
	Loading:Set((Loading:Get() + 0.25) % 1.25)
end, "Secondary")

---------------------------------------------------------------- Player (with search bar)
local Player = Tabs.AddPage("Player", true, "🎛")

Player.AddSection("Movement")
Player.AddToggle("God mode", false, function(on)
	print("God mode:", on)
end)
Player.AddCheckbox("Auto sprint", true, function(on)
	print("Auto sprint:", on)
end)
Player.AddSlider("Walk speed", { Min = 8, Max = 100, Def = 16 }, function(value)
	local char = game.Players.LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = value
	end
end)
Player.AddKeybind("Dash key", Enum.KeyCode.Q, function()
	Tabs.Notify({ Title = "Dash!", Duration = 1.5 })
end)

Player.AddSection("Loadout")
Player.AddDropdown("Weapon", { "Rifle", "Shotgun", "Bow", "Sniper", "Pistol" }, function(choice)
	print("Weapon:", choice)
end)
Player.AddDropdown("Perks", { "Speed", "Jump", "Armor", "Stealth", Multipleselection = true }, function(list)
	print("Perks:", table.concat(list, ", "))
end)
Player.AddColourPicker("Crosshair colour", Color3.fromRGB(110, 106, 255), function(colour)
	print("Colour:", colour)
end)
Player.AddInput("Player name", "Enter name…", function(text)
	print("Name:", text)
end)

---------------------------------------------------------------- Settings (theme, accent, toggle key, resize, config, close)
Tabs.AddSettingsPage()

Tabs.Notify({ Title = "Welcome", Content = "NovaUI v" .. UILibrary.Version .. " loaded." })
