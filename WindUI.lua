-- WindUI (Inspired by Footagesus / TreeHub WindUI)
-- Complete Standalone Roblox Luau UI Library
-- Supports: Window, Tabs, Sections, Divider, Button, Toggle, Slider, Dropdown, Input, Keybind, Paragraph, Notify

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local WindUI = {}
WindUI.__index = WindUI

-- Modern Dark Theme Palette (WindUI Style)
local Theme = {
    Background = Color3.fromRGB(16, 16, 20),
    Sidebar = Color3.fromRGB(20, 20, 25),
    Topbar = Color3.fromRGB(22, 22, 28),
    Element = Color3.fromRGB(26, 26, 33),
    ElementHover = Color3.fromRGB(33, 33, 42),
    Divider = Color3.fromRGB(45, 45, 56),
    Accent = Color3.fromRGB(88, 130, 255),
    TextPrimary = Color3.fromRGB(240, 240, 245),
    TextSecondary = Color3.fromRGB(155, 158, 172),
    TextMuted = Color3.fromRGB(100, 104, 118),
    Success = Color3.fromRGB(72, 199, 142),
    Warning = Color3.fromRGB(255, 184, 77),
    Danger = Color3.fromRGB(241, 90, 90),
}

local function Create(className, props, children)
    local inst = Instance.new(className)
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then
            inst[k] = v
        end
    end
    for _, child in ipairs(children or {}) do
        child.Parent = inst
    end
    if props and props.Parent then
        inst.Parent = props.Parent
    end
    return inst
end

local function Tween(inst, props, duration)
    local info = TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local t = TweenService:Create(inst, info, props)
    t:Play()
    return t
end

local function MakeDraggable(dragHandle, frame)
    local dragging, dragInput, dragStart, startPos
    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    dragHandle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end
    end)
end

-- Get Safe Parent
local function GetGuiParent()
    local ok, gui = pcall(function()
        if gethui then return gethui() end
        return CoreGui
    end)
    if ok and gui then return gui end
    return LocalPlayer:WaitForChild("PlayerGui")
end

-- Notification Container
local NotifyHolder
local function EnsureNotifyHolder(screenGui)
    if NotifyHolder and NotifyHolder.Parent then return NotifyHolder end
    NotifyHolder = Create("Frame", {
        Name = "Notifications",
        Parent = screenGui,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -20, 1, -20),
        AnchorPoint = Vector2.new(1, 1),
        Size = UDim2.new(0, 300, 1, -40),
        ZIndex = 100
    }, {
        Create("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 8)
        })
    })
    return NotifyHolder
end

function WindUI:Notify(config)
    config = config or {}
    local title = config.Title or "Notification"
    local content = config.Content or ""
    local duration = config.Duration or 4
    local accentColor = config.Color or Theme.Accent

    if not self._ScreenGui then
        self._ScreenGui = Create("ScreenGui", {
            Name = "WindUI_Standalone",
            Parent = GetGuiParent(),
            ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        })
    end

    local holder = EnsureNotifyHolder(self._ScreenGui)

    local card = Create("Frame", {
        Parent = holder,
        BackgroundColor3 = Theme.Element,
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        ClipsDescendants = true
    }, {
        Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
        Create("UIStroke", { Color = Theme.Divider, Thickness = 1 }),
        Create("Frame", {
            Name = "AccentBar",
            BackgroundColor3 = accentColor,
            Size = UDim2.new(0, 3, 1, 0),
            BorderSizePixel = 0
        }),
        Create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 12, 0, 0),
            Size = UDim2.new(1, -20, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y
        }, {
            Create("UIPadding", {
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 10)
            }),
            Create("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 4)
            }),
            Create("TextLabel", {
                Text = title,
                Font = Enum.Font.GothamBold,
                TextSize = 14,
                TextColor3 = Theme.TextPrimary,
                TextXAlignment = Enum.TextXAlignment.Left,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 16),
                LayoutOrder = 1
            }),
            Create("TextLabel", {
                Text = content,
                Font = Enum.Font.Gotham,
                TextSize = 12,
                TextColor3 = Theme.TextSecondary,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true,
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 2
            })
        })
    })

    task.delay(duration, function()
        if card and card.Parent then
            Tween(card, { BackgroundTransparency = 1 }, 0.25)
            task.wait(0.26)
            card:Destroy()
        end
    end)
end

function WindUI:CreateWindow(config)
    config = config or {}
    local title = config.Title or "WindUI"
    local subtitle = config.Subtitle or "v1.0"
    local size = config.Size or UDim2.fromOffset(580, 400)
    local toggleKey = config.ToggleKey or Enum.KeyCode.RightControl

    if config.Accent then
        Theme.Accent = config.Accent
    end

    local screenGui = Create("ScreenGui", {
        Name = "WindUI_" .. title,
        Parent = GetGuiParent(),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })
    self._ScreenGui = screenGui

    local mainFrame = Create("Frame", {
        Name = "Main",
        Parent = screenGui,
        BackgroundColor3 = Theme.Background,
        Position = UDim2.new(0.5, -size.X.Offset / 2, 0.5, -size.Y.Offset / 2),
        Size = size,
        ClipsDescendants = true
    }, {
        Create("UICorner", { CornerRadius = UDim.new(0, 10) }),
        Create("UIStroke", { Color = Theme.Divider, Thickness = 1 })
    })

    -- Topbar
    local topbar = Create("Frame", {
        Name = "Topbar",
        Parent = mainFrame,
        BackgroundColor3 = Theme.Topbar,
        Size = UDim2.new(1, 0, 0, 44),
        BorderSizePixel = 0
    }, {
        Create("Frame", {
            Name = "BottomLine",
            BackgroundColor3 = Theme.Divider,
            Position = UDim2.new(0, 0, 1, -1),
            Size = UDim2.new(1, 0, 0, 1),
            BorderSizePixel = 0
        }),
        Create("TextLabel", {
            Name = "Title",
            Text = title,
            Font = Enum.Font.GothamBold,
            TextSize = 15,
            TextColor3 = Theme.TextPrimary,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 16, 0, 0),
            Size = UDim2.new(0, 200, 1, 0)
        }),
        Create("TextLabel", {
            Name = "Subtitle",
            Text = subtitle,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            TextColor3 = Theme.TextMuted,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 16 + (#title * 8) + 12, 0, 1),
            Size = UDim2.new(0, 150, 1, 0)
        })
    })

    -- Close & Minimize buttons
    local closeBtn = Create("TextButton", {
        Name = "Close",
        Parent = topbar,
        Text = "×",
        Font = Enum.Font.GothamBold,
        TextSize = 18,
        TextColor3 = Theme.TextSecondary,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -36, 0.5, -12),
        Size = UDim2.new(0, 24, 0, 24)
    })
    closeBtn.MouseEnter:Connect(function() Tween(closeBtn, { TextColor3 = Theme.Danger }) end)
    closeBtn.MouseLeave:Connect(function() Tween(closeBtn, { TextColor3 = Theme.TextSecondary }) end)
    closeBtn.MouseButton1Click:Connect(function()
        screenGui:Destroy()
    end)

    local minimized = false
    local minBtn = Create("TextButton", {
        Name = "Minimize",
        Parent = topbar,
        Text = "−",
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        TextColor3 = Theme.TextSecondary,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -64, 0.5, -12),
        Size = UDim2.new(0, 24, 0, 24)
    })
    minBtn.MouseEnter:Connect(function() Tween(minBtn, { TextColor3 = Theme.TextPrimary }) end)
    minBtn.MouseLeave:Connect(function() Tween(minBtn, { TextColor3 = Theme.TextSecondary }) end)
    minBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        Tween(mainFrame, {
            Size = minimized and UDim2.new(0, size.X.Offset, 0, 44) or size
        }, 0.22)
    end)

    MakeDraggable(topbar, mainFrame)

    UserInputService.InputBegan:Connect(function(input, gpe)
        if not gpe and input.KeyCode == toggleKey then
            mainFrame.Visible = not mainFrame.Visible
        end
    end)

    -- Sidebar
    local sidebar = Create("ScrollingFrame", {
        Name = "Sidebar",
        Parent = mainFrame,
        BackgroundColor3 = Theme.Sidebar,
        Position = UDim2.new(0, 0, 0, 44),
        Size = UDim2.new(0, 155, 1, -44),
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = Theme.Divider,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y
    }, {
        Create("UIPadding", {
            PaddingTop = UDim.new(0, 10),
            PaddingBottom = UDim.new(0, 10),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8)
        }),
        Create("UIListLayout", {
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 4)
        })
    })

    Create("Frame", {
        Name = "SidebarDivider",
        Parent = mainFrame,
        BackgroundColor3 = Theme.Divider,
        Position = UDim2.new(0, 155, 0, 44),
        Size = UDim2.new(0, 1, 1, -44),
        BorderSizePixel = 0
    })

    -- Content Container
    local contentContainer = Create("Frame", {
        Name = "ContentContainer",
        Parent = mainFrame,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 156, 0, 44),
        Size = UDim2.new(1, -156, 1, -44)
    })

    local Window = {
        _Tabs = {},
        _ActiveTab = nil
    }

    function Window:SelectTab(tabObj)
        if self._ActiveTab then
            Tween(self._ActiveTab._Button, { BackgroundColor3 = Theme.Sidebar, BackgroundTransparency = 1 })
            Tween(self._ActiveTab._Label, { TextColor3 = Theme.TextSecondary })
            self._ActiveTab._Indicator.Visible = false
            self._ActiveTab._Page.Visible = false
        end
        self._ActiveTab = tabObj
        Tween(tabObj._Button, { BackgroundColor3 = Theme.Element, BackgroundTransparency = 0 })
        Tween(tabObj._Label, { TextColor3 = Theme.TextPrimary })
        tabObj._Indicator.Visible = true
        tabObj._Page.Visible = true
    end

    -- Sidebar Divider (Matches WindUI Tab Divider)
    function Window:Divider()
        Create("Frame", {
            Name = "SidebarDividerItem",
            Parent = sidebar,
            BackgroundColor3 = Theme.Divider,
            Size = UDim2.new(1, -8, 0, 1),
            BorderSizePixel = 0
        })
    end

    function Window:Tab(tabConfig)
        tabConfig = tabConfig or {}
        local tabTitle = tabConfig.Title or "Tab"
        local tabIcon = tabConfig.Icon or "•"

        local tabBtn = Create("TextButton", {
            Name = "Tab_" .. tabTitle,
            Parent = sidebar,
            BackgroundColor3 = Theme.Element,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 32),
            Text = "",
            AutoButtonColor = false
        }, {
            Create("UICorner", { CornerRadius = UDim.new(0, 6) })
        })

        local indicator = Create("Frame", {
            Name = "Indicator",
            Parent = tabBtn,
            BackgroundColor3 = Theme.Accent,
            Position = UDim2.new(0, 0, 0.2, 0),
            Size = UDim2.new(0, 3, 0.6, 0),
            BorderSizePixel = 0,
            Visible = false
        }, {
            Create("UICorner", { CornerRadius = UDim.new(1, 0) })
        })

        local tabLabel = Create("TextLabel", {
            Name = "Label",
            Parent = tabBtn,
            Text = tabIcon .. "  " .. tabTitle,
            Font = Enum.Font.GothamMedium,
            TextSize = 13,
            TextColor3 = Theme.TextSecondary,
            TextXAlignment = Enum.TextXAlignment.Left,
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 12, 0, 0),
            Size = UDim2.new(1, -16, 1, 0)
        })

        local page = Create("ScrollingFrame", {
            Name = "Page_" .. tabTitle,
            Parent = contentContainer,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 1, 0),
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Theme.Divider,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false
        }, {
            Create("UIPadding", {
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 14),
                PaddingLeft = UDim.new(0, 14),
                PaddingRight = UDim.new(0, 14)
            }),
            Create("UIListLayout", {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8)
            })
        })

        local Tab = {
            _Button = tabBtn,
            _Label = tabLabel,
            _Indicator = indicator,
            _Page = page
        }

        tabBtn.MouseEnter:Connect(function()
            if Window._ActiveTab ~= Tab then
                Tween(tabBtn, { BackgroundTransparency = 0.5 })
            end
        end)
        tabBtn.MouseLeave:Connect(function()
            if Window._ActiveTab ~= Tab then
                Tween(tabBtn, { BackgroundTransparency = 1 })
            end
        end)
        tabBtn.MouseButton1Click:Connect(function()
            Window:SelectTab(Tab)
        end)

        table.insert(Window._Tabs, Tab)
        if #Window._Tabs == 1 then
            Window:SelectTab(Tab)
        end

        -- Helper to attach components to any container (Tab Page or Section)
        local function AttachComponentBuilders(targetObj, parentContainer)
            -- =========================================================
            -- 1. DIVIDER (Exact WindUI Docs Style: Tab:Divider({ Text = ... }) or Tab:Divider())
            -- =========================================================
            function targetObj:Divider(divConfig)
                local text = nil
                if type(divConfig) == "string" then
                    text = divConfig
                elseif type(divConfig) == "table" then
                    text = divConfig.Text or divConfig.Title
                end

                local holder = Create("Frame", {
                    Name = "Divider",
                    Parent = parentContainer,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, text and 20 or 10)
                })

                if text and text ~= "" then
                    local leftLine = Create("Frame", {
                        Parent = holder,
                        BackgroundColor3 = Theme.Divider,
                        Position = UDim2.new(0, 0, 0.5, 0),
                        Size = UDim2.new(0, 16, 0, 1),
                        BorderSizePixel = 0
                    })

                    local label = Create("TextLabel", {
                        Parent = holder,
                        Text = text,
                        Font = Enum.Font.GothamMedium,
                        TextSize = 11,
                        TextColor3 = Theme.TextMuted,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 22, 0, 0),
                        Size = UDim2.new(0, 0, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.X
                    })

                    local rightLine = Create("Frame", {
                        Parent = holder,
                        BackgroundColor3 = Theme.Divider,
                        Position = UDim2.new(0, 28, 0.5, 0),
                        Size = UDim2.new(1, -28, 0, 1),
                        BorderSizePixel = 0
                    })

                    label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                        local offset = 22 + label.AbsoluteSize.X + 8
                        rightLine.Position = UDim2.new(0, offset, 0.5, 0)
                        rightLine.Size = UDim2.new(1, -offset, 0, 1)
                    end)
                    task.defer(function()
                        if label and label.Parent then
                            local offset = 22 + label.AbsoluteSize.X + 8
                            rightLine.Position = UDim2.new(0, offset, 0.5, 0)
                            rightLine.Size = UDim2.new(1, -offset, 0, 1)
                        end
                    end)
                else
                    Create("Frame", {
                        Parent = holder,
                        BackgroundColor3 = Theme.Divider,
                        Position = UDim2.new(0, 0, 0.5, 0),
                        Size = UDim2.new(1, 0, 0, 1),
                        BorderSizePixel = 0
                    })
                end

                return holder
            end

            -- =========================================================
            -- 2. PARAGRAPH
            -- =========================================================
            function targetObj:Paragraph(cfg)
                cfg = cfg or {}
                local frame = Create("Frame", {
                    Name = "Paragraph",
                    Parent = parentContainer,
                    BackgroundColor3 = Theme.Element,
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
                    Create("UIStroke", { Color = Theme.Divider, Thickness = 1 }),
                    Create("UIPadding", {
                        PaddingTop = UDim.new(0, 10),
                        PaddingBottom = UDim.new(0, 10),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    }),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 4)
                    })
                })

                local titleLbl = Create("TextLabel", {
                    Parent = frame,
                    Text = cfg.Title or "Paragraph",
                    Font = Enum.Font.GothamBold,
                    TextSize = 13,
                    TextColor3 = Theme.TextPrimary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 16),
                    LayoutOrder = 1
                })

                local descLbl = Create("TextLabel", {
                    Parent = frame,
                    Text = cfg.Desc or cfg.Content or "",
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextColor3 = Theme.TextSecondary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    LayoutOrder = 2
                })

                return {
                    SetTitle = function(_, t) titleLbl.Text = t end,
                    SetDesc = function(_, d) descLbl.Text = d end
                }
            end

            -- =========================================================
            -- 3. BUTTON
            -- =========================================================
            function targetObj:Button(cfg)
                cfg = cfg or {}
                local callback = cfg.Callback or function() end

                local btn = Create("TextButton", {
                    Name = "Button",
                    Parent = parentContainer,
                    BackgroundColor3 = Theme.Element,
                    Size = UDim2.new(1, 0, 0, cfg.Desc and 50 or 38),
                    Text = "",
                    AutoButtonColor = false
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
                    Create("UIStroke", { Color = Theme.Divider, Thickness = 1 }),
                    Create("TextLabel", {
                        Text = cfg.Title or "Button",
                        Font = Enum.Font.GothamMedium,
                        TextSize = 13,
                        TextColor3 = Theme.TextPrimary,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, cfg.Desc and 8 or 0),
                        Size = UDim2.new(1, -60, 0, cfg.Desc and 18 or 38)
                    }),
                    cfg.Desc and Create("TextLabel", {
                        Text = cfg.Desc,
                        Font = Enum.Font.Gotham,
                        TextSize = 11,
                        TextColor3 = Theme.TextSecondary,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 26),
                        Size = UDim2.new(1, -60, 0, 16)
                    }) or nil,
                    Create("TextLabel", {
                        Text = "→",
                        Font = Enum.Font.GothamBold,
                        TextSize = 14,
                        TextColor3 = Theme.TextMuted,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(1, -30, 0.5, -10),
                        Size = UDim2.new(0, 20, 0, 20)
                    })
                })

                btn.MouseEnter:Connect(function() Tween(btn, { BackgroundColor3 = Theme.ElementHover }) end)
                btn.MouseLeave:Connect(function() Tween(btn, { BackgroundColor3 = Theme.Element }) end)
                btn.MouseButton1Click:Connect(function()
                    task.spawn(callback)
                end)
            end

            -- =========================================================
            -- 4. TOGGLE
            -- =========================================================
            function targetObj:Toggle(cfg)
                cfg = cfg or {}
                local value = cfg.Default or cfg.Value or false
                local callback = cfg.Callback or function() end

                local frame = Create("TextButton", {
                    Name = "Toggle",
                    Parent = parentContainer,
                    BackgroundColor3 = Theme.Element,
                    Size = UDim2.new(1, 0, 0, cfg.Desc and 50 or 38),
                    Text = "",
                    AutoButtonColor = false
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
                    Create("UIStroke", { Color = Theme.Divider, Thickness = 1 }),
                    Create("TextLabel", {
                        Text = cfg.Title or "Toggle",
                        Font = Enum.Font.GothamMedium,
                        TextSize = 13,
                        TextColor3 = Theme.TextPrimary,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, cfg.Desc and 8 or 0),
                        Size = UDim2.new(1, -70, 0, cfg.Desc and 18 or 38)
                    }),
                    cfg.Desc and Create("TextLabel", {
                        Text = cfg.Desc,
                        Font = Enum.Font.Gotham,
                        TextSize = 11,
                        TextColor3 = Theme.TextSecondary,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 26),
                        Size = UDim2.new(1, -70, 0, 16)
                    }) or nil
                })

                local switch = Create("Frame", {
                    Parent = frame,
                    BackgroundColor3 = value and Theme.Accent or Theme.Divider,
                    Position = UDim2.new(1, -50, 0.5, -10),
                    Size = UDim2.new(0, 38, 0, 20)
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(1, 0) })
                })

                local knob = Create("Frame", {
                    Parent = switch,
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    Position = value and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
                    Size = UDim2.new(0, 16, 0, 16)
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(1, 0) })
                })

                local function Set(state)
                    value = state
                    Tween(switch, { BackgroundColor3 = value and Theme.Accent or Theme.Divider })
                    Tween(knob, { Position = value and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8) })
                    task.spawn(callback, value)
                end

                frame.MouseButton1Click:Connect(function()
                    Set(not value)
                end)

                return { Set = function(_, v) Set(v) end, Get = function() return value end }
            end

            -- =========================================================
            -- 5. SLIDER
            -- =========================================================
            function targetObj:Slider(cfg)
                cfg = cfg or {}
                local valCfg = cfg.Value or {}
                local min = cfg.Min or valCfg.Min or 0
                local max = cfg.Max or valCfg.Max or 100
                local default = cfg.Default or valCfg.Default or min
                local step = cfg.Step or 1
                local callback = cfg.Callback or function() end

                local current = math.clamp(default, min, max)

                local frame = Create("Frame", {
                    Name = "Slider",
                    Parent = parentContainer,
                    BackgroundColor3 = Theme.Element,
                    Size = UDim2.new(1, 0, 0, 54)
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
                    Create("UIStroke", { Color = Theme.Divider, Thickness = 1 }),
                    Create("TextLabel", {
                        Text = cfg.Title or "Slider",
                        Font = Enum.Font.GothamMedium,
                        TextSize = 13,
                        TextColor3 = Theme.TextPrimary,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 8),
                        Size = UDim2.new(1, -80, 0, 18)
                    })
                })

                local valLabel = Create("TextLabel", {
                    Parent = frame,
                    Text = tostring(current),
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    TextColor3 = Theme.Accent,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(1, -72, 0, 8),
                    Size = UDim2.new(0, 60, 0, 18)
                })

                local track = Create("TextButton", {
                    Parent = frame,
                    BackgroundColor3 = Theme.Divider,
                    Position = UDim2.new(0, 12, 0, 34),
                    Size = UDim2.new(1, -24, 0, 6),
                    Text = "",
                    AutoButtonColor = false
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(1, 0) })
                })

                local initialAlpha = (current - min) / math.max(max - min, 0.0001)
                local fill = Create("Frame", {
                    Parent = track,
                    BackgroundColor3 = Theme.Accent,
                    Size = UDim2.new(initialAlpha, 0, 1, 0)
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(1, 0) })
                })

                local sliding = false
                local function UpdateFromX(x)
                    local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
                    local raw = min + (max - min) * alpha
                    local snapped = math.floor((raw / step) + 0.5) * step
                    snapped = math.clamp(tonumber(string.format("%.4f", snapped)), min, max)
                    current = snapped
                    valLabel.Text = tostring(current)
                    fill.Size = UDim2.new((current - min) / math.max(max - min, 0.0001), 0, 1, 0)
                    task.spawn(callback, current)
                end

                track.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        sliding = true
                        UpdateFromX(input.Position.X)
                    end
                end)
                UserInputService.InputChanged:Connect(function(input)
                    if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        UpdateFromX(input.Position.X)
                    end
                end)
                UserInputService.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        sliding = false
                    end
                end)
            end

            -- =========================================================
            -- 6. INPUT
            -- =========================================================
            function targetObj:Input(cfg)
                cfg = cfg or {}
                local callback = cfg.Callback or function() end

                local frame = Create("Frame", {
                    Name = "Input",
                    Parent = parentContainer,
                    BackgroundColor3 = Theme.Element,
                    Size = UDim2.new(1, 0, 0, 42)
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
                    Create("UIStroke", { Color = Theme.Divider, Thickness = 1 }),
                    Create("TextLabel", {
                        Text = cfg.Title or "Input",
                        Font = Enum.Font.GothamMedium,
                        TextSize = 13,
                        TextColor3 = Theme.TextPrimary,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 0),
                        Size = UDim2.new(0.45, 0, 1, 0)
                    })
                })

                local box = Create("TextBox", {
                    Parent = frame,
                    BackgroundColor3 = Theme.Background,
                    Position = UDim2.new(0.48, 0, 0.5, -13),
                    Size = UDim2.new(0.52, -12, 0, 26),
                    Text = cfg.Default or "",
                    PlaceholderText = cfg.Placeholder or "Type here...",
                    PlaceholderColor3 = Theme.TextMuted,
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextColor3 = Theme.TextPrimary,
                    ClearTextOnFocus = false
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(0, 6) }),
                    Create("UIStroke", { Color = Theme.Divider, Thickness = 1 }),
                    Create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) })
                })

                box.FocusLost:Connect(function(enterPressed)
                    task.spawn(callback, box.Text, enterPressed)
                end)
            end

            -- =========================================================
            -- 7. DROPDOWN
            -- =========================================================
            function targetObj:Dropdown(cfg)
                cfg = cfg or {}
                local values = cfg.Values or cfg.Options or {}
                local selected = cfg.Value or cfg.Default or values[1] or "None"
                local callback = cfg.Callback or function() end
                local opened = false

                local wrapper = Create("Frame", {
                    Name = "Dropdown",
                    Parent = parentContainer,
                    BackgroundColor3 = Theme.Element,
                    Size = UDim2.new(1, 0, 0, 38),
                    ClipsDescendants = true
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
                    Create("UIStroke", { Color = Theme.Divider, Thickness = 1 })
                })

                local header = Create("TextButton", {
                    Parent = wrapper,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 38),
                    Text = ""
                }, {
                    Create("TextLabel", {
                        Text = cfg.Title or "Dropdown",
                        Font = Enum.Font.GothamMedium,
                        TextSize = 13,
                        TextColor3 = Theme.TextPrimary,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        BackgroundTransparency = 1,
                        Position = UDim2.new(0, 12, 0, 0),
                        Size = UDim2.new(0.5, 0, 1, 0)
                    })
                })

                local selectedLbl = Create("TextLabel", {
                    Parent = header,
                    Text = tostring(selected) .. "  ▾",
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    TextColor3 = Theme.TextSecondary,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0.5, 0, 0, 0),
                    Size = UDim2.new(0.5, -12, 1, 0)
                })

                local listContainer = Create("Frame", {
                    Parent = wrapper,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 8, 0, 40),
                    Size = UDim2.new(1, -16, 0, #values * 28)
                }, {
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 4)
                    })
                })

                local function RebuildOptions(newValues)
                    for _, c in ipairs(listContainer:GetChildren()) do
                        if c:IsA("TextButton") then c:Destroy() end
                    end
                    for _, item in ipairs(newValues) do
                        local optBtn = Create("TextButton", {
                            Parent = listContainer,
                            BackgroundColor3 = Theme.Background,
                            Size = UDim2.new(1, 0, 0, 24),
                            Text = "  " .. tostring(item),
                            Font = Enum.Font.Gotham,
                            TextSize = 12,
                            TextColor3 = (item == selected) and Theme.Accent or Theme.TextSecondary,
                            TextXAlignment = Enum.TextXAlignment.Left
                        }, {
                            Create("UICorner", { CornerRadius = UDim.new(0, 5) })
                        })
                        optBtn.MouseButton1Click:Connect(function()
                            selected = item
                            selectedLbl.Text = tostring(selected) .. "  ▾"
                            opened = false
                            Tween(wrapper, { Size = UDim2.new(1, 0, 0, 38) }, 0.16)
                            RebuildOptions(newValues)
                            task.spawn(callback, selected)
                        end)
                    end
                end

                RebuildOptions(values)

                header.MouseButton1Click:Connect(function()
                    opened = not opened
                    local targetHeight = opened and (44 + (#values * 28)) or 38
                    Tween(wrapper, { Size = UDim2.new(1, 0, 0, targetHeight) }, 0.18)
                end)
            end

            -- =========================================================
            -- 8. SECTION (Collapsible Group)
            -- =========================================================
            function targetObj:Section(secConfig)
                secConfig = secConfig or {}
                local secTitle = secConfig.Title or "Section"
                local isOpened = (secConfig.Opened ~= false)

                local secFrame = Create("Frame", {
                    Name = "Section_" .. secTitle,
                    Parent = parentContainer,
                    BackgroundColor3 = Color3.fromRGB(21, 21, 27),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y
                }, {
                    Create("UICorner", { CornerRadius = UDim.new(0, 8) }),
                    Create("UIStroke", { Color = Theme.Divider, Thickness = 1 }),
                    Create("UIPadding", {
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    }),
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 6)
                    })
                })

                local secHeader = Create("TextButton", {
                    Parent = secFrame,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 24),
                    Text = "",
                    LayoutOrder = 0
                })

                local titleLbl = Create("TextLabel", {
                    Parent = secHeader,
                    Text = secTitle,
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    TextColor3 = Theme.TextSecondary,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(0, 4, 0, 0),
                    Size = UDim2.new(1, -24, 1, 0)
                })

                local arrowLbl = Create("TextLabel", {
                    Parent = secHeader,
                    Text = isOpened and "▾" or "▸",
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    TextColor3 = Theme.TextMuted,
                    BackgroundTransparency = 1,
                    Position = UDim2.new(1, -20, 0, 0),
                    Size = UDim2.new(0, 16, 1, 0)
                })

                local body = Create("Frame", {
                    Parent = secFrame,
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Visible = isOpened,
                    LayoutOrder = 1
                }, {
                    Create("UIListLayout", {
                        SortOrder = Enum.SortOrder.LayoutOrder,
                        Padding = UDim.new(0, 6)
                    })
                })

                secHeader.MouseButton1Click:Connect(function()
                    isOpened = not isOpened
                    body.Visible = isOpened
                    arrowLbl.Text = isOpened and "▾" or "▸"
                end)

                local SectionObj = {}
                AttachComponentBuilders(SectionObj, body)
                return SectionObj
            end
        end

        AttachComponentBuilders(Tab, page)
        return Tab
    end

    return Window
end

return WindUI
