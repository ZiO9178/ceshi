-- WindUI Example Script (Demonstrating Divider & All Core Elements)
-- Replace the loadstring URL below with your hosted WindUI.lua or paste WindUI.lua directly above this script.

-- Option A: Load from local file / ModuleScript
-- local WindUI = require(script.Parent.WindUI)

-- Option B: Load via loadstring (if hosted on GitHub Raw)
-- local WindUI = loadstring(game:HttpGet("YOUR_RAW_URL_HERE"))()

local WindUI = loadstring(readfile("WindUI.lua"))() -- Works in environments with readfile, or paste WindUI above

-- 1. Create Main Window
local Window = WindUI:CreateWindow({
    Title = "TreeHub | WindUI",
    Subtitle = "v1.0.0",
    Size = UDim2.fromOffset(580, 410),
    Accent = Color3.fromRGB(88, 130, 255),
    ToggleKey = Enum.KeyCode.RightControl
})

-- 2. Create First Tab
local MainTab = Window:Tab({
    Title = "Main Features",
    Icon = "⚡"
})

-- Paragraph Introduction
MainTab:Paragraph({
    Title = "Welcome to WindUI",
    Desc = "Clean, modern Roblox Luau UI library featuring plain and labeled Dividers, Sections, Sliders, Toggles, and Notifications."
})

-- Plain Divider (No Text)
MainTab:Divider()

-- Movement Toggle & Slider
local WalkSpeedEnabled = false
local TargetSpeed = 32

MainTab:Toggle({
    Title = "Enable Custom WalkSpeed",
    Desc = "Overrides the default humanoid WalkSpeed",
    Default = false,
    Callback = function(state)
        WalkSpeedEnabled = state
        local char = game.Players.LocalPlayer.Character
        if char and char:FindFirstChildOfClass("Humanoid") then
            char:FindFirstChildOfClass("Humanoid").WalkSpeed = state and TargetSpeed or 16
        end
        WindUI:Notify({
            Title = "WalkSpeed",
            Content = state and ("Enabled (" .. TargetSpeed .. ")") or "Restored to default (16)",
            Duration = 2.5
        })
    end
})

MainTab:Slider({
    Title = "WalkSpeed Value",
    Step = 1,
    Value = {
        Min = 16,
        Max = 150,
        Default = 32
    },
    Callback = function(val)
        TargetSpeed = val
        if WalkSpeedEnabled then
            local char = game.Players.LocalPlayer.Character
            if char and char:FindFirstChildOfClass("Humanoid") then
                char:FindFirstChildOfClass("Humanoid").WalkSpeed = val
            end
        end
    end
})

-- Labeled Divider (WindUI Docs Style: Tab:Divider({ Text = "..." }))
MainTab:Divider({
    Text = "Combat & Automation"
})

MainTab:Dropdown({
    Title = "Target Priority",
    Values = { "Closest Player", "Lowest Health", "Random", "FOV Center" },
    Default = "Closest Player",
    Callback = function(selected)
        print("[WindUI] Selected target mode:", selected)
    end
})

MainTab:Input({
    Title = "Custom Prefix",
    Placeholder = "e.g. ! or /",
    Default = "!",
    Callback = function(text, enterPressed)
        if enterPressed then
            WindUI:Notify({
                Title = "Prefix Updated",
                Content = "Command prefix set to: " .. text,
                Duration = 3
            })
        end
    end
})

-- Sidebar Divider separating Main Tabs from Settings
Window:Divider()

-- 3. Settings Tab with Collapsible Sections
local SettingsTab = Window:Tab({
    Title = "Settings",
    Icon = "⚙"
})

local UISection = SettingsTab:Section({
    Title = "Interface Controls",
    Opened = true
})

UISection:Button({
    Title = "Send Test Notification",
    Desc = "Triggers a sleek bottom-right toast alert",
    Callback = function()
        WindUI:Notify({
            Title = "System Alert",
            Content = "WindUI notification is working smoothly!",
            Color = Color3.fromRGB(72, 199, 142),
            Duration = 3.5
        })
    end
})

UISection:Divider({
    Text = "Danger Zone"
})

UISection:Button({
    Title = "Reset Configuration",
    Desc = "Resets all local script settings to default",
    Callback = function()
        WindUI:Notify({
            Title = "Reset Complete",
            Content = "All settings have been restored to factory defaults.",
            Color = Color3.fromRGB(241, 90, 90),
            Duration = 3
        })
    end
})
