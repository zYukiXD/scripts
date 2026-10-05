local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--============================================================
-- CONFIG
--============================================================

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local SpinAura = Remotes:WaitForChild("SpinAura")
local PreviewAura = Remotes:WaitForChild("PreviewAura")
local ConfirmAura = Remotes:WaitForChild("ConfirmAura")
local Hatch = Remotes:WaitForChild("Hatch")
local OpenFrame = ReplicatedStorage:WaitForChild("OpenFrame")

local POSITION_1 = Vector3.new(2076, 5, 7571)
local POSITION_2 = Vector3.new(2076, 6, 7561)

local Auras = {
    "Dust",
    "Ember",
    "Verdant",
    "Azure",
    "Amethyst",
    "Crimson",
    "Solar",
    "Celestial",
    "Void",
    "Ethereal",
    "Astral",
    "Abyssal",
    "Emberveil",
    "Frostbloom",
    "Moonmist",
    "Prism"
}

local LegendaryAuras = {
    Solar = true,
    Celestial = true
}

local MythicAuras = {
    Void = true,
    Ethereal = true,
    Astral = true
}

local SecretAuras = {
    Abyssal = true,
    Emberveil = true,
    Frostbloom = true,
    Moonmist = true,
    Prism = true
}

local selectedAuraIndex = 1
local AutoRolling = false
local RollCount = 0
local RollDelay = 0 -- turbo: no artificial delay between rolls
local AuraHistory = {}
local MaxHistory = 5

local TeleportRunning = false
local TeleportDelay = 1

local HATCH_EGG = "Frost Egg"
local HatchMode = "Three"
local AutoHatching = false
local HatchCount = 0
local HatchDelay = 0.10

local OriginalPower = tonumber(Player:GetAttribute("Power")) or 0
local DesiredPower = OriginalPower > 0 and OriginalPower or 13020
local HideDamagePopups = false

local MIN_SIZE = Vector2.new(610, 390)
local MAX_SIZE = Vector2.new(1100, 760)
local DEFAULT_SIZE = Vector2.new(720, 470)

--============================================================
-- THEME
--============================================================

local COLORS = {
    Background = Color3.fromRGB(10, 9, 15),
    Surface = Color3.fromRGB(15, 13, 22),
    Surface2 = Color3.fromRGB(20, 17, 29),
    Surface3 = Color3.fromRGB(27, 22, 38),
    Border = Color3.fromRGB(64, 51, 85),

    Purple = Color3.fromRGB(137, 86, 255),
    PurpleLight = Color3.fromRGB(190, 132, 255),
    Pink = Color3.fromRGB(229, 105, 255),
    Blue = Color3.fromRGB(93, 143, 255),

    Text = Color3.fromRGB(244, 242, 248),
    Muted = Color3.fromRGB(145, 138, 163),
    Dim = Color3.fromRGB(89, 82, 104),

    Green = Color3.fromRGB(108, 230, 157),
    Red = Color3.fromRGB(255, 105, 128),
    Yellow = Color3.fromRGB(250, 203, 100)
}

--============================================================
-- HELPERS
--============================================================

local function Create(className, properties)
    local object = Instance.new(className)

    for property, value in pairs(properties or {}) do
        object[property] = value
    end

    return object
end

local function Corner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius or 8)
    corner.Parent = parent
    return corner
end

local function Stroke(parent, color, transparency, thickness)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color or COLORS.Border
    stroke.Transparency = transparency or 0
    stroke.Thickness = thickness or 1
    stroke.Parent = parent
    return stroke
end

local function Padding(parent, left, right, top, bottom)
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, left or 0)
    padding.PaddingRight = UDim.new(0, right or 0)
    padding.PaddingTop = UDim.new(0, top or 0)
    padding.PaddingBottom = UDim.new(0, bottom or 0)
    padding.Parent = parent
    return padding
end

local function Tween(object, properties, duration)
    TweenService:Create(
        object,
        TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        properties
    ):Play()
end

local function AddHover(button, normalColor, hoverColor)
    button.MouseEnter:Connect(function()
        Tween(button, { BackgroundColor3 = hoverColor }, 0.14)
    end)

    button.MouseLeave:Connect(function()
        Tween(button, { BackgroundColor3 = normalColor }, 0.14)
    end)
end

local function FormatNumber(value)
    value = tonumber(value)

    if not value then
        return "0"
    end

    local formatted = tostring(math.floor(value + 0.5))
    local sign, integer = formatted:match("^([%-]?)(%d+)$")

    if not integer then
        return formatted
    end

    local reversed = integer:reverse():gsub("(%d%d%d)", "%1,")
    reversed = reversed:reverse():gsub("^,", "")

    return (sign or "") .. reversed
end

local function GetRoot()
    local character = Player.Character or Player.CharacterAdded:Wait()
    return character:WaitForChild("HumanoidRootPart")
end

--============================================================
-- CLEAN OLD UI
--============================================================

local oldGui = PlayerGui:FindFirstChild("PrismaticHub")
if oldGui then
    oldGui:Destroy()
end

--============================================================
-- ROOT UI
--============================================================

local ScreenGui = Create("ScreenGui", {
    Name = "PrismaticHub",
    ResetOnSpawn = false,
    IgnoreGuiInset = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    Parent = PlayerGui
})

local Main = Create("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(DEFAULT_SIZE.X, DEFAULT_SIZE.Y),
    Position = UDim2.new(0.5, -DEFAULT_SIZE.X / 2, 0.5, -DEFAULT_SIZE.Y / 2),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Parent = ScreenGui
})

Corner(Main, 14)

local SizeConstraint = Instance.new("UISizeConstraint")
SizeConstraint.MinSize = MIN_SIZE
SizeConstraint.MaxSize = MAX_SIZE
SizeConstraint.Parent = Main

local MainStroke = Stroke(Main, COLORS.Purple, 0.30, 1)
local MainGradient = Instance.new("UIGradient")
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.00, COLORS.Purple),
    ColorSequenceKeypoint.new(0.34, COLORS.Pink),
    ColorSequenceKeypoint.new(0.68, COLORS.Blue),
    ColorSequenceKeypoint.new(1.00, COLORS.Purple)
})
MainGradient.Parent = MainStroke

local Body = Create("Frame", {
    Name = "Body",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Parent = Main
})

--============================================================
-- SIDEBAR
--============================================================

local SIDEBAR_WIDTH = 182

local Sidebar = Create("Frame", {
    Name = "Sidebar",
    Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0),
    BackgroundColor3 = COLORS.Surface,
    BorderSizePixel = 0,
    Parent = Body
})

local SidebarDivider = Create("Frame", {
    Size = UDim2.new(0, 1, 1, 0),
    Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = COLORS.Border,
    BackgroundTransparency = 0.45,
    BorderSizePixel = 0,
    Parent = Sidebar
})

local SidebarGlow = Create("Frame", {
    Size = UDim2.fromOffset(160, 160),
    Position = UDim2.fromOffset(-70, -40),
    BackgroundColor3 = COLORS.Purple,
    BackgroundTransparency = 0.95,
    BorderSizePixel = 0,
    Parent = Sidebar
})
Corner(SidebarGlow, 999)

local Logo = Create("TextLabel", {
    Size = UDim2.new(1, -28, 0, 28),
    Position = UDim2.fromOffset(16, 16),
    BackgroundTransparency = 1,
    Text = "PRISMATIC",
    TextColor3 = COLORS.Text,
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = Sidebar
})

local LogoGradient = Instance.new("UIGradient")
LogoGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, COLORS.PurpleLight),
    ColorSequenceKeypoint.new(0.5, COLORS.Pink),
    ColorSequenceKeypoint.new(1, COLORS.Blue)
})
LogoGradient.Parent = Logo

local Version = Create("TextLabel", {
    Size = UDim2.new(1, -28, 0, 16),
    Position = UDim2.fromOffset(16, 42),
    BackgroundTransparency = 1,
    Text = "utility panel  •  v3.3",
    TextColor3 = COLORS.Dim,
    TextSize = 9,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = Sidebar
})

local NavCaption = Create("TextLabel", {
    Size = UDim2.new(1, -28, 0, 16),
    Position = UDim2.fromOffset(16, 78),
    BackgroundTransparency = 1,
    Text = "NAVIGATION",
    TextColor3 = COLORS.Dim,
    TextSize = 9,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = Sidebar
})

local NavigationShell = Create("Frame", {
    Size = UDim2.new(1, -20, 0, 210),
    Position = UDim2.fromOffset(10, 100),
    BackgroundColor3 = COLORS.Surface2,
    BorderSizePixel = 0,
    Parent = Sidebar
})
Corner(NavigationShell, 12)
Stroke(NavigationShell, COLORS.Border, 0.55, 1)

local Navigation = Create("Frame", {
    Size = UDim2.new(1, -12, 1, -12),
    Position = UDim2.fromOffset(6, 6),
    BackgroundTransparency = 1,
    Parent = NavigationShell
})

local NavLayout = Instance.new("UIListLayout")
NavLayout.FillDirection = Enum.FillDirection.Vertical
NavLayout.Padding = UDim.new(0, 8)
NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
NavLayout.Parent = Navigation

local Footer = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 46),
    Position = UDim2.new(0, 12, 1, -58),
    BackgroundTransparency = 1,
    Text = "RIGHT SHIFT\nhide / show",
    TextColor3 = COLORS.Dim,
    TextSize = 9,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Bottom,
    Parent = Sidebar
})

--============================================================
-- CONTENT
--============================================================

local Content = Create("Frame", {
    Name = "Content",
    Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, 0),
    Position = UDim2.fromOffset(SIDEBAR_WIDTH, 0),
    BackgroundTransparency = 1,
    Parent = Body
})

local Header = Create("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 66),
    BackgroundTransparency = 1,
    Parent = Content
})

local PageTitle = Create("TextLabel", {
    Size = UDim2.new(1, -115, 0, 25),
    Position = UDim2.fromOffset(20, 12),
    BackgroundTransparency = 1,
    Text = "Aura Roll",
    TextColor3 = COLORS.Text,
    TextSize = 17,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = Header
})

local PageSubtitle = Create("TextLabel", {
    Size = UDim2.new(1, -115, 0, 18),
    Position = UDim2.fromOffset(20, 37),
    BackgroundTransparency = 1,
    Text = "Configure automatic aura rolling",
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = Header
})

local MinimizeButton = Create("TextButton", {
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -70, 0, 16),
    BackgroundColor3 = COLORS.Surface3,
    BorderSizePixel = 0,
    Text = "—",
    TextColor3 = COLORS.Muted,
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = Header
})
Corner(MinimizeButton, 7)
AddHover(MinimizeButton, COLORS.Surface3, Color3.fromRGB(42, 34, 58))

local CloseButton = Create("TextButton", {
    Size = UDim2.fromOffset(28, 28),
    Position = UDim2.new(1, -36, 0, 16),
    BackgroundColor3 = COLORS.Surface3,
    BorderSizePixel = 0,
    Text = "×",
    TextColor3 = COLORS.Muted,
    TextSize = 16,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = Header
})
Corner(CloseButton, 7)
AddHover(CloseButton, COLORS.Surface3, Color3.fromRGB(72, 31, 46))

local Pages = Create("Frame", {
    Name = "Pages",
    Size = UDim2.new(1, -28, 1, -78),
    Position = UDim2.fromOffset(14, 66),
    BackgroundTransparency = 1,
    Parent = Content
})

local function CreatePage(name)
    local page = Create("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = COLORS.Purple,
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        Parent = Pages
    })

    Padding(page, 4, 8, 4, 12)

    local layout = Instance.new("UIListLayout")
    layout.FillDirection = Enum.FillDirection.Vertical
    layout.Padding = UDim.new(0, 10)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page

    return page
end

local AuraPage = CreatePage("AuraPage")
local PowerPage = CreatePage("PowerPage")
local HatchPage = CreatePage("HatchPage")
local TeleportPage = CreatePage("TeleportPage")

--============================================================
-- COMPONENTS
--============================================================

local function CreateCard(parent, height, layoutOrder)
    local card = Create("Frame", {
        Size = UDim2.new(1, -4, 0, height),
        BackgroundColor3 = COLORS.Surface2,
        BorderSizePixel = 0,
        LayoutOrder = layoutOrder or 0,
        Parent = parent
    })

    Corner(card, 10)
    Stroke(card, COLORS.Border, 0.48, 1)

    return card
end

local function CreateSectionHeader(parent, title, description)
    Create("TextLabel", {
        Size = UDim2.new(1, -24, 0, 21),
        Position = UDim2.fromOffset(12, 10),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = COLORS.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = parent
    })

    if description then
        Create("TextLabel", {
            Size = UDim2.new(1, -24, 0, 16),
            Position = UDim2.fromOffset(12, 31),
            BackgroundTransparency = 1,
            Text = description,
            TextColor3 = COLORS.Muted,
            TextSize = 9,
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = parent
        })
    end
end

local function CreateSwitch(parent, text, description, y, defaultValue, callback)
    local state = defaultValue == true

    local holder = Create("Frame", {
        Size = UDim2.new(1, -24, 0, 48),
        Position = UDim2.fromOffset(12, y),
        BackgroundTransparency = 1,
        Parent = parent
    })

    Create("TextLabel", {
        Size = UDim2.new(1, -72, 0, 20),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COLORS.Text,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder
    })

    Create("TextLabel", {
        Size = UDim2.new(1, -72, 0, 17),
        Position = UDim2.fromOffset(0, 21),
        BackgroundTransparency = 1,
        Text = description or "",
        TextColor3 = COLORS.Muted,
        TextSize = 9,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = holder
    })

    local switch = Create("TextButton", {
        Size = UDim2.fromOffset(42, 22),
        Position = UDim2.new(1, -46, 0, 9),
        BackgroundColor3 = state and COLORS.Purple or Color3.fromRGB(48, 43, 58),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        Parent = holder
    })
    Corner(switch, 999)

    local circle = Create("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.fromRGB(248, 246, 251),
        BorderSizePixel = 0,
        Parent = switch
    })
    Corner(circle, 999)

    local function render()
        Tween(switch, {
            BackgroundColor3 = state and COLORS.Purple or Color3.fromRGB(48, 43, 58)
        })

        Tween(circle, {
            Position = state and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
        })
    end

    switch.MouseButton1Click:Connect(function()
        state = not state
        render()

        if callback then
            callback(state)
        end
    end)

    return {
        Get = function()
            return state
        end,
        Set = function(value)
            state = value == true
            render()

            if callback then
                callback(state)
            end
        end
    }
end

local function CreateActionButton(parent, text, y, widthScale, callback)
    local button = Create("TextButton", {
        Size = UDim2.new(widthScale or 1, widthScale == 1 and -24 or -6, 0, 38),
        Position = UDim2.fromOffset(12, y),
        BackgroundColor3 = COLORS.Purple,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
        Parent = parent
    })

    Corner(button, 8)
    AddHover(button, COLORS.Purple, Color3.fromRGB(154, 103, 255))

    if callback then
        button.MouseButton1Click:Connect(callback)
    end

    return button
end

--============================================================
-- NAVIGATION
--============================================================

local Tabs = {}
local CurrentTab = "Aura"

local function CreateNavButton(id, icon, text, order)
    local button = Create("TextButton", {
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundColor3 = COLORS.Surface2,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = order,
        Parent = Navigation
    })
    Corner(button, 10)
    Stroke(button, COLORS.Border, 0.78, 1)

    local activeFill = Create("Frame", {
        Name = "ActiveFill",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = COLORS.Surface3,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = button
    })
    Corner(activeFill, 10)

    local activeGradient = Instance.new("UIGradient")
    activeGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(115, 72, 235)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(149, 87, 255)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(99, 132, 255))
    })
    activeGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.00, 0.84),
        NumberSequenceKeypoint.new(1.00, 0.88)
    })
    activeGradient.Parent = activeFill

    local indicator = Create("Frame", {
        Size = UDim2.fromOffset(3, 24),
        Position = UDim2.fromOffset(4, 10),
        BackgroundColor3 = COLORS.PurpleLight,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = button
    })
    Corner(indicator, 999)

    local iconBack = Create("Frame", {
        Size = UDim2.fromOffset(28, 28),
        Position = UDim2.fromOffset(14, 8),
        BackgroundColor3 = COLORS.Surface3,
        BorderSizePixel = 0,
        Parent = button,
        Name = "IconBack"
    })
    Corner(iconBack, 8)

    Create("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = icon,
        TextColor3 = COLORS.Muted,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        Parent = iconBack,
        Name = "Icon"
    })

    Create("TextLabel", {
        Size = UDim2.new(1, -64, 1, 0),
        Position = UDim2.fromOffset(54, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COLORS.Muted,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = button,
        Name = "Label"
    })

    button.MouseEnter:Connect(function()
        if CurrentTab ~= id then
            Tween(button, {BackgroundColor3 = Color3.fromRGB(26, 22, 37)}, 0.12)
        end
    end)

    button.MouseLeave:Connect(function()
        if CurrentTab ~= id then
            Tween(button, {BackgroundColor3 = COLORS.Surface2}, 0.12)
        end
    end)

    Tabs[id] = {
        Button = button,
        Indicator = indicator,
        ActiveFill = activeFill,
        IconBack = iconBack
    }

    return button
end

local AuraTab = CreateNavButton("Aura", "蚩", "Aura Roll", 1)
local PowerTab = CreateNavButton("Power", "尤", "Power", 2)
local HatchTab = CreateNavButton("Hatch", "星", "Auto Hatch", 3)
local TeleportTab = CreateNavButton("Teleport", "気", "Auto-Win", 4)

local function SetTab(id)
    CurrentTab = id

    AuraPage.Visible = id == "Aura"
    PowerPage.Visible = id == "Power"
    HatchPage.Visible = id == "Hatch"
    TeleportPage.Visible = id == "Teleport"

    if id == "Aura" then
        PageTitle.Text = "Aura Roll"
        PageSubtitle.Text = "Configure automatic aura rolling"
    elseif id == "Power" then
        PageTitle.Text = "Power Control"
        PageSubtitle.Text = "Set mining power and visual preferences"
    elseif id == "Hatch" then
        PageTitle.Text = "Auto Hatch"
        PageSubtitle.Text = "Automatically open Frost Egg"
    else
        PageTitle.Text = "Teleport Loop"
        PageSubtitle.Text = "Cycle between saved positions"
    end

    for tabId, tab in pairs(Tabs) do
        local selected = tabId == id
        local label = tab.Button:FindFirstChild("Label")
        local icon = tab.Button:FindFirstChild("Icon")

        Tween(tab.Button, {
            BackgroundColor3 = selected and Color3.fromRGB(31, 25, 43) or COLORS.Surface2
        })

        Tween(tab.Indicator, {
            BackgroundTransparency = selected and 0 or 1
        })

        if tab.ActiveFill then
            Tween(tab.ActiveFill, {
                BackgroundTransparency = selected and 0 or 1
            })
        end

        if tab.IconBack then
            Tween(tab.IconBack, {
                BackgroundColor3 = selected and Color3.fromRGB(41, 31, 59) or COLORS.Surface3
            })
        end

        if label then
            Tween(label, {
                TextColor3 = selected and COLORS.Text or COLORS.Muted
            })
        end

        if icon then
            Tween(icon, {
                TextColor3 = selected and COLORS.PurpleLight or COLORS.Muted
            })
        end
    end
end

AuraTab.MouseButton1Click:Connect(function()
    SetTab("Aura")
end)

PowerTab.MouseButton1Click:Connect(function()
    SetTab("Power")
end)

HatchTab.MouseButton1Click:Connect(function()
    SetTab("Hatch")
end)

TeleportTab.MouseButton1Click:Connect(function()
    SetTab("Teleport")
end)

--============================================================
-- AURA PAGE
--============================================================

local StopCard = CreateCard(AuraPage, 253, 1)
CreateSectionHeader(StopCard, "Stop Conditions", "Choose when automatic rolling should stop")

local LegendaryToggle = CreateSwitch(
    StopCard,
    "Legendary",
    "Solar or Celestial",
    53,
    true
)

local MythicToggle = CreateSwitch(
    StopCard,
    "Mythic",
    "Void, Ethereal or Astral",
    101,
    true
)

local SecretToggle = CreateSwitch(
    StopCard,
    "Secret",
    "Abyssal, Emberveil, Frostbloom, Moonmist or Prism",
    149,
    true
)

local SpecificToggle = CreateSwitch(
    StopCard,
    "Specific Aura",
    "Stop when the selected aura appears",
    197,
    false
)

local SelectorCard = CreateCard(AuraPage, 108, 2)
CreateSectionHeader(SelectorCard, "Target Aura", "Used by the Specific Aura condition")

local PreviousAura = Create("TextButton", {
    Size = UDim2.fromOffset(36, 36),
    Position = UDim2.fromOffset(12, 59),
    BackgroundColor3 = COLORS.Surface3,
    BorderSizePixel = 0,
    Text = "‹",
    TextColor3 = COLORS.Text,
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = SelectorCard
})
Corner(PreviousAura, 8)
AddHover(PreviousAura, COLORS.Surface3, Color3.fromRGB(48, 38, 66))

local SelectedAura = Create("TextLabel", {
    Size = UDim2.new(1, -112, 0, 36),
    Position = UDim2.fromOffset(56, 59),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Text = Auras[selectedAuraIndex],
    TextColor3 = COLORS.PurpleLight,
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    Parent = SelectorCard
})
Corner(SelectedAura, 8)
Stroke(SelectedAura, COLORS.Border, 0.45, 1)

local NextAura = Create("TextButton", {
    Size = UDim2.fromOffset(36, 36),
    Position = UDim2.new(1, -48, 0, 59),
    BackgroundColor3 = COLORS.Surface3,
    BorderSizePixel = 0,
    Text = "›",
    TextColor3 = COLORS.Text,
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = SelectorCard
})
Corner(NextAura, 8)
AddHover(NextAura, COLORS.Surface3, Color3.fromRGB(48, 38, 66))

PreviousAura.MouseButton1Click:Connect(function()
    if AutoRolling then
        return
    end

    selectedAuraIndex -= 1
    if selectedAuraIndex < 1 then
        selectedAuraIndex = #Auras
    end

    SelectedAura.Text = Auras[selectedAuraIndex]
end)

NextAura.MouseButton1Click:Connect(function()
    if AutoRolling then
        return
    end

    selectedAuraIndex += 1
    if selectedAuraIndex > #Auras then
        selectedAuraIndex = 1
    end

    SelectedAura.Text = Auras[selectedAuraIndex]
end)

local AuraStatusCard = CreateCard(AuraPage, 92, 3)
CreateSectionHeader(AuraStatusCard, "Status", nil)

local AuraStatus = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 48),
    Position = UDim2.fromOffset(12, 34),
    BackgroundTransparency = 1,
    Text = "READY\nLast Aura  —     Rolls  0",
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    Parent = AuraStatusCard
})

local HistoryCard = CreateCard(AuraPage, 75, 4)
CreateSectionHeader(HistoryCard, "History", nil)

local HistoryLabel = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 30),
    Position = UDim2.fromOffset(12, 35),
    BackgroundTransparency = 1,
    Text = "—",
    TextColor3 = COLORS.Muted,
    TextSize = 9,
    Font = Enum.Font.Code,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = HistoryCard
})

local AuraButtonCard = CreateCard(AuraPage, 62, 5)

local AuraButton = Create("TextButton", {
    Size = UDim2.new(1, -24, 0, 38),
    Position = UDim2.fromOffset(12, 12),
    BackgroundColor3 = COLORS.Purple,
    BorderSizePixel = 0,
    Text = "START AUTO ROLL",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = AuraButtonCard
})
Corner(AuraButton, 8)

local AuraButtonGradient = Instance.new("UIGradient")
AuraButtonGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, COLORS.Purple),
    ColorSequenceKeypoint.new(0.5, COLORS.Pink),
    ColorSequenceKeypoint.new(1, COLORS.Blue)
})
AuraButtonGradient.Parent = AuraButton

local function AddAuraHistory(name)
    table.insert(AuraHistory, 1, name)

    while #AuraHistory > MaxHistory do
        table.remove(AuraHistory)
    end

    HistoryLabel.Text = table.concat(AuraHistory, "  •  ")
end

local function RollAura()
    local success, result = pcall(function()
        return SpinAura:InvokeServer(false)
    end)

    if not success then
        return nil, tostring(result)
    end

    if type(result) ~= "table" then
        return nil, "Invalid response"
    end

    if result.success ~= true and tostring(result.success) ~= "true" then
        return nil, "Roll rejected"
    end

    if type(result.aura) ~= "table" or not result.aura.Name then
        return nil, "No aura returned"
    end

    local aura = result.aura

    pcall(function()
        PreviewAura:FireServer(aura.Name)
    end)

    pcall(function()
        OpenFrame:Fire("AurasChoice")
    end)

    task.wait()

    local confirmed, confirmError = pcall(function()
        ConfirmAura:FireServer(true)
    end)

    if not confirmed then
        return nil, "Confirm failed: " .. tostring(confirmError)
    end

    return aura
end

local function ShouldStop(aura)
    local name = tostring(aura.Name)

    if SpecificToggle.Get() and name == Auras[selectedAuraIndex] then
        return true, "TARGET"
    end

    if LegendaryToggle.Get() and LegendaryAuras[name] then
        return true, "LEGENDARY"
    end

    if MythicToggle.Get() and MythicAuras[name] then
        return true, "MYTHIC"
    end

    if SecretToggle.Get() and SecretAuras[name] then
        return true, "SECRET"
    end

    return false
end

local function ResetAuraButton()
    AuraButton.Text = "START AUTO ROLL"
    AuraButtonGradient.Enabled = true
    AuraButton.BackgroundColor3 = COLORS.Purple
end

local function StartAutoRoll()
    if AutoRolling then
        return
    end

    if not LegendaryToggle.Get() and not MythicToggle.Get() and not SecretToggle.Get() and not SpecificToggle.Get() then
        AuraStatus.Text = "NO STOP CONDITION\nEnable at least one option."
        return
    end

    AutoRolling = true
    RollCount = 0
    AuraHistory = {}
    HistoryLabel.Text = "—"
    AuraButton.Text = "STOP AUTO ROLL"

    task.spawn(function()
        while AutoRolling do
            local spins = Player:GetAttribute("Spins")

            if spins ~= nil and spins <= 0 then
                AutoRolling = false
                AuraStatus.Text = "NO SPINS\nRolls  " .. RollCount
                break
            end

            local aura, err = RollAura()

            if not aura then
                AuraStatus.Text = "ERROR\n" .. tostring(err) .. "     Rolls  " .. RollCount
                task.wait(0.8)
                continue
            end

            RollCount += 1
            AddAuraHistory(tostring(aura.Name))

            AuraStatus.Text =
                "ROLLING\nLast  " .. tostring(aura.Name) ..
                "     Tier  " .. tostring(aura.Tier) ..
                "     Rolls  " .. RollCount

            local stop, reason = ShouldStop(aura)

            if stop then
                AutoRolling = false
                AuraStatus.Text =
                    "FOUND  " .. tostring(reason) ..
                    "\nAura  " .. tostring(aura.Name) ..
                    "     Tier  " .. tostring(aura.Tier) ..
                    "     Rolls  " .. RollCount

                AuraButtonGradient.Enabled = false
                AuraButton.BackgroundColor3 = COLORS.Green
                AuraButton.Text = "FOUND  •  " .. tostring(aura.Name)
                break
            end

            if RollDelay > 0 then
                task.wait(RollDelay)
            end
        end

        if not AutoRolling and not string.find(AuraButton.Text, "FOUND") then
            ResetAuraButton()
        end
    end)
end

AuraButton.MouseButton1Click:Connect(function()
    if AutoRolling then
        AutoRolling = false
        ResetAuraButton()
        AuraStatus.Text = "STOPPED\nRolls  " .. RollCount
    else
        StartAutoRoll()
    end
end)

--============================================================
-- POWER PAGE
--============================================================

local PowerCard = CreateCard(PowerPage, 185, 1)
CreateSectionHeader(PowerCard, "Mining Power", "Change the local Power attribute precisely")

local CurrentPowerLabel = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 18),
    Position = UDim2.fromOffset(12, 54),
    BackgroundTransparency = 1,
    Text = "Current  " .. FormatNumber(Player:GetAttribute("Power") or 0),
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = PowerCard
})

local PowerInput = Create("TextBox", {
    Size = UDim2.new(1, -138, 0, 38),
    Position = UDim2.fromOffset(12, 80),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Text = tostring(math.floor(DesiredPower)),
    PlaceholderText = "Power value",
    PlaceholderColor3 = COLORS.Dim,
    TextColor3 = COLORS.Text,
    TextSize = 12,
    Font = Enum.Font.Code,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = PowerCard
})
Corner(PowerInput, 8)
Stroke(PowerInput, COLORS.Border, 0.4, 1)
Padding(PowerInput, 11, 11, 0, 0)

local ApplyPowerButton = Create("TextButton", {
    Size = UDim2.fromOffset(102, 38),
    Position = UDim2.new(1, -114, 0, 80),
    BackgroundColor3 = COLORS.Purple,
    BorderSizePixel = 0,
    Text = "APPLY",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 10,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = PowerCard
})
Corner(ApplyPowerButton, 8)
AddHover(ApplyPowerButton, COLORS.Purple, Color3.fromRGB(154, 103, 255))

local PowerStatus = Create("TextLabel", {
    Size = UDim2.new(1, -146, 0, 34),
    Position = UDim2.fromOffset(12, 132),
    BackgroundTransparency = 1,
    Text = "Ready",
    TextColor3 = COLORS.Muted,
    TextSize = 9,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = PowerCard
})

local ResetPowerButton = Create("TextButton", {
    Size = UDim2.fromOffset(102, 32),
    Position = UDim2.new(1, -114, 0, 130),
    BackgroundColor3 = COLORS.Surface3,
    BorderSizePixel = 0,
    Text = "RESET",
    TextColor3 = COLORS.Muted,
    TextSize = 9,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = PowerCard
})
Corner(ResetPowerButton, 8)
AddHover(ResetPowerButton, COLORS.Surface3, Color3.fromRGB(48, 38, 66))

local function ApplyPower(value)
    value = tonumber(value)

    if not value then
        PowerStatus.Text = "Invalid number"
        PowerStatus.TextColor3 = COLORS.Red
        return false
    end

    value = math.floor(value)

    if value < 0 then
        PowerStatus.Text = "Power must be 0 or higher"
        PowerStatus.TextColor3 = COLORS.Red
        return false
    end

    DesiredPower = value
    Player:SetAttribute("Power", value)

    PowerInput.Text = tostring(value)
    PowerStatus.Text = "Applied  " .. FormatNumber(value)
    PowerStatus.TextColor3 = COLORS.Green

    return true
end

ApplyPowerButton.MouseButton1Click:Connect(function()
    ApplyPower(PowerInput.Text)
end)

PowerInput.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        ApplyPower(PowerInput.Text)
    end
end)

ResetPowerButton.MouseButton1Click:Connect(function()
    Player:SetAttribute("Power", OriginalPower)
    DesiredPower = OriginalPower
    PowerInput.Text = tostring(math.floor(OriginalPower))
    PowerStatus.Text = "Restored original  " .. FormatNumber(OriginalPower)
    PowerStatus.TextColor3 = COLORS.Muted
end)

Player:GetAttributeChangedSignal("Power"):Connect(function()
    CurrentPowerLabel.Text = "Current  " .. FormatNumber(Player:GetAttribute("Power") or 0)
end)

local QuickPowerCard = CreateCard(PowerPage, 112, 2)
CreateSectionHeader(QuickPowerCard, "Quick Values", "Fast presets for testing")

local QuickValues = {
    { "100K", 100000 },
    { "500K", 500000 },
    { "1.3M", 1302000 },
    { "5M", 5000000 }
}

for index, info in ipairs(QuickValues) do
    local button = Create("TextButton", {
        Size = UDim2.new(0.25, -9, 0, 36),
        Position = UDim2.new((index - 1) * 0.25, 12 - ((index - 1) * 3), 0, 61),
        BackgroundColor3 = COLORS.Surface3,
        BorderSizePixel = 0,
        Text = info[1],
        TextColor3 = COLORS.Text,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
        Parent = QuickPowerCard
    })

    Corner(button, 8)
    AddHover(button, COLORS.Surface3, Color3.fromRGB(48, 38, 66))

    button.MouseButton1Click:Connect(function()
        PowerInput.Text = tostring(info[2])
        ApplyPower(info[2])
    end)
end

local VisualCard = CreateCard(PowerPage, 118, 3)
CreateSectionHeader(VisualCard, "Visual Cleanup", "Hide the repeated mining cash/damage popups")

local function IsInsideCashPopup(object)
    local current = object

    while current and current ~= PlayerGui do
        if current.Name == "CashPopup" then
            return true
        end

        current = current.Parent
    end

    return false
end

local function HideExistingPopups()
    local gameGui = PlayerGui:FindFirstChild("Game")
    local cashPopup = gameGui and gameGui:FindFirstChild("CashPopup")

    if not cashPopup then
        return
    end

    for _, object in ipairs(cashPopup:GetChildren()) do
        if object.Name == "Template" and object:IsA("GuiObject") then
            object.Visible = false
        end
    end
end

local PopupToggle = CreateSwitch(
    VisualCard,
    "Hide Mining Popups",
    "Hides CashPopup templates as soon as they appear",
    57,
    false,
    function(state)
        HideDamagePopups = state

        if state then
            HideExistingPopups()
        end
    end
)

PlayerGui.DescendantAdded:Connect(function(object)
    if not HideDamagePopups then
        return
    end

    if object.Name == "Template" and object:IsA("GuiObject") and IsInsideCashPopup(object) then
        object.Visible = false
    end
end)

--============================================================
-- AUTO HATCH PAGE
--============================================================

local HatchInfoCard = CreateCard(HatchPage, 162, 1)
CreateSectionHeader(HatchInfoCard, "Frost Egg", "Automatic egg opening using the Hatch remote")

local EggNameLabel = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 38),
    Position = UDim2.fromOffset(12, 57),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Text = "EGG\n" .. HATCH_EGG,
    TextColor3 = COLORS.Text,
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = HatchInfoCard
})
Corner(EggNameLabel, 8)
Stroke(EggNameLabel, COLORS.Border, 0.45, 1)
Padding(EggNameLabel, 10, 10, 0, 0)

local HatchModeLabel = Create("TextLabel", {
    Size = UDim2.new(0.5, -18, 0, 38),
    Position = UDim2.fromOffset(12, 108),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Text = "AMOUNT  " .. HatchMode,
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = HatchInfoCard
})
Corner(HatchModeLabel, 8)
Stroke(HatchModeLabel, COLORS.Border, 0.45, 1)
Padding(HatchModeLabel, 10, 10, 0, 0)

local HatchModeButton = Create("TextButton", {
    Size = UDim2.new(0.5, -18, 0, 38),
    Position = UDim2.new(0.5, 6, 0, 108),
    BackgroundColor3 = COLORS.Surface3,
    BorderSizePixel = 0,
    Text = "SWITCH  ONE / THREE",
    TextColor3 = COLORS.Text,
    TextSize = 9,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = HatchInfoCard
})
Corner(HatchModeButton, 8)
AddHover(HatchModeButton, COLORS.Surface3, Color3.fromRGB(48, 38, 66))

HatchModeButton.MouseButton1Click:Connect(function()
    if AutoHatching then
        return
    end

    HatchMode = HatchMode == "Three" and "One" or "Three"
    HatchModeLabel.Text = "AMOUNT  " .. HatchMode
end)

local HatchSpeedCard = CreateCard(HatchPage, 115, 2)
CreateSectionHeader(HatchSpeedCard, "Hatch Speed", "Small delay keeps the loop responsive")

local HatchDelayInput = Create("TextBox", {
    Size = UDim2.new(1, -138, 0, 36),
    Position = UDim2.fromOffset(12, 59),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Text = tostring(HatchDelay),
    PlaceholderText = "Delay in seconds",
    PlaceholderColor3 = COLORS.Dim,
    TextColor3 = COLORS.Text,
    TextSize = 11,
    Font = Enum.Font.Code,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = HatchSpeedCard
})
Corner(HatchDelayInput, 8)
Stroke(HatchDelayInput, COLORS.Border, 0.45, 1)
Padding(HatchDelayInput, 10, 10, 0, 0)

local HatchDelayButton = Create("TextButton", {
    Size = UDim2.fromOffset(102, 36),
    Position = UDim2.new(1, -114, 0, 59),
    BackgroundColor3 = COLORS.Surface3,
    BorderSizePixel = 0,
    Text = "APPLY",
    TextColor3 = COLORS.Text,
    TextSize = 9,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = HatchSpeedCard
})
Corner(HatchDelayButton, 8)
AddHover(HatchDelayButton, COLORS.Surface3, Color3.fromRGB(48, 38, 66))

local function ApplyHatchDelay()
    local value = tonumber(HatchDelayInput.Text)

    if not value then
        HatchDelayInput.Text = tostring(HatchDelay)
        return
    end

    HatchDelay = math.clamp(value, 0, 5)
    HatchDelayInput.Text = tostring(HatchDelay)
end

HatchDelayButton.MouseButton1Click:Connect(ApplyHatchDelay)
HatchDelayInput.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        ApplyHatchDelay()
    end
end)

local HatchStatusCard = CreateCard(HatchPage, 96, 3)
CreateSectionHeader(HatchStatusCard, "Status", nil)

local HatchStatus = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 47),
    Position = UDim2.fromOffset(12, 36),
    BackgroundTransparency = 1,
    Text = "READY\nEgg  " .. HATCH_EGG .. "     Amount  " .. HatchMode,
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    Parent = HatchStatusCard
})

local HatchButtonCard = CreateCard(HatchPage, 62, 4)

local HatchButton = Create("TextButton", {
    Size = UDim2.new(1, -24, 0, 38),
    Position = UDim2.fromOffset(12, 12),
    BackgroundColor3 = COLORS.Purple,
    BorderSizePixel = 0,
    Text = "START AUTO HATCH",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = HatchButtonCard
})
Corner(HatchButton, 8)

local HatchGradient = Instance.new("UIGradient")
HatchGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, COLORS.Purple),
    ColorSequenceKeypoint.new(0.5, COLORS.Pink),
    ColorSequenceKeypoint.new(1, COLORS.Blue)
})
HatchGradient.Parent = HatchButton

local function StartAutoHatch()
    if AutoHatching then
        return
    end

    AutoHatching = true
    HatchCount = 0
    HatchButton.Text = "STOP AUTO HATCH"

    task.spawn(function()
        while AutoHatching and ScreenGui.Parent do
            local success, result = pcall(function()
                return Hatch:InvokeServer(HATCH_EGG, HatchMode)
            end)

            if not AutoHatching then
                break
            end

            if success then
                HatchCount += 1
                HatchStatus.Text =
                    "RUNNING\nEgg  " .. HATCH_EGG ..
                    "     Amount  " .. HatchMode ..
                    "     Opens  " .. HatchCount
                HatchStatus.TextColor3 = COLORS.Muted
            else
                HatchStatus.Text = "ERROR\n" .. tostring(result)
                HatchStatus.TextColor3 = COLORS.Red
                task.wait(0.5)
            end

            if HatchDelay > 0 then
                task.wait(HatchDelay)
            else
                task.wait()
            end
        end

        if ScreenGui.Parent then
            HatchButton.Text = "START AUTO HATCH"

            if HatchStatus.TextColor3 ~= COLORS.Red then
                HatchStatus.Text =
                    "STOPPED\nEgg  " .. HATCH_EGG ..
                    "     Opens  " .. HatchCount
            end
        end
    end)
end

HatchButton.MouseButton1Click:Connect(function()
    if AutoHatching then
        AutoHatching = false
        HatchButton.Text = "START AUTO HATCH"
    else
        StartAutoHatch()
    end
end)

--============================================================
-- TELEPORT PAGE
--============================================================

local TeleportInfoCard = CreateCard(TeleportPage, 172, 1)
CreateSectionHeader(TeleportInfoCard, "Teleport Sequence", "Alternates between two saved world positions")

local PositionOneLabel = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 42),
    Position = UDim2.fromOffset(12, 58),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Text = "POINT A\n2076.000  /  5.000  /  7571.000",
    TextColor3 = COLORS.Muted,
    TextSize = 9,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = TeleportInfoCard
})
Corner(PositionOneLabel, 7)
Padding(PositionOneLabel, 10, 10, 0, 0)

local PositionTwoLabel = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 42),
    Position = UDim2.fromOffset(12, 112),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    Text = "POINT B\n2076.000  /  6.000  /  7561.000",
    TextColor3 = COLORS.Muted,
    TextSize = 9,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    Parent = TeleportInfoCard
})
Corner(PositionTwoLabel, 7)
Padding(PositionTwoLabel, 10, 10, 0, 0)

local TeleportStatusCard = CreateCard(TeleportPage, 96, 2)
CreateSectionHeader(TeleportStatusCard, "Status", nil)

local TeleportStatus = Create("TextLabel", {
    Size = UDim2.new(1, -24, 0, 47),
    Position = UDim2.fromOffset(12, 36),
    BackgroundTransparency = 1,
    Text = "READY\nCurrent Point  —     Interval  1.0s",
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    Font = Enum.Font.Code,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    Parent = TeleportStatusCard
})

local TeleportButtonCard = CreateCard(TeleportPage, 62, 3)

local TeleportButton = Create("TextButton", {
    Size = UDim2.new(1, -24, 0, 38),
    Position = UDim2.fromOffset(12, 12),
    BackgroundColor3 = COLORS.Purple,
    BorderSizePixel = 0,
    Text = "START TELEPORT LOOP",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Parent = TeleportButtonCard
})
Corner(TeleportButton, 8)

local TeleportGradient = Instance.new("UIGradient")
TeleportGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, COLORS.Purple),
    ColorSequenceKeypoint.new(0.5, COLORS.Pink),
    ColorSequenceKeypoint.new(1, COLORS.Blue)
})
TeleportGradient.Parent = TeleportButton

local function StartTeleportLoop()
    if TeleportRunning then
        return
    end

    TeleportRunning = true
    TeleportButton.Text = "STOP TELEPORT LOOP"

    task.spawn(function()
        while TeleportRunning do
            local root = GetRoot()

            TeleportStatus.Text =
                "RUNNING\nCurrent Point  A     Interval  " .. TeleportDelay .. "s"

            root.CFrame = CFrame.new(POSITION_1)
            task.wait(TeleportDelay)

            if not TeleportRunning then
                break
            end

            root = GetRoot()

            TeleportStatus.Text =
                "RUNNING\nCurrent Point  B     Interval  " .. TeleportDelay .. "s"

            root.CFrame = CFrame.new(POSITION_2)
            task.wait(TeleportDelay)
        end

        TeleportStatus.Text =
            "STOPPED\nCurrent Point  —     Interval  " .. TeleportDelay .. "s"

        TeleportButton.Text = "START TELEPORT LOOP"
    end)
end

TeleportButton.MouseButton1Click:Connect(function()
    if TeleportRunning then
        TeleportRunning = false
    else
        StartTeleportLoop()
    end
end)

--============================================================
-- DRAGGING
--============================================================

local dragging = false
local dragStart = nil
local dragStartPosition = nil

Header.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
        return
    end

    local mousePosition = UserInputService:GetMouseLocation()
    local minX = MinimizeButton.AbsolutePosition.X - 4

    if mousePosition.X >= minX then
        return
    end

    dragging = true
    dragStart = input.Position
    dragStartPosition = Main.Position

    input.Changed:Connect(function()
        if input.UserInputState == Enum.UserInputState.End then
            dragging = false
        end
    end)
end)

UserInputService.InputChanged:Connect(function(input)
    if not dragging or input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end

    local delta = input.Position - dragStart

    Main.Position = UDim2.new(
        dragStartPosition.X.Scale,
        dragStartPosition.X.Offset + delta.X,
        dragStartPosition.Y.Scale,
        dragStartPosition.Y.Offset + delta.Y
    )
end)

--============================================================
-- RESIZING - ALL EDGES + CORNERS
--============================================================

local ResizeHandles = {}
local resizing = false
local resizeDirection = nil
local resizeStartMouse = nil
local resizeStartSize = nil
local resizeStartPosition = nil
local minimized = false
local RestoreSize = Main.Size

local function Clamp(value, minValue, maxValue)
    return math.max(minValue, math.min(maxValue, value))
end

local function BeginResize(direction, input)
    if minimized then
        return
    end

    resizing = true
    resizeDirection = direction
    resizeStartMouse = input.Position
    resizeStartSize = Main.AbsoluteSize
    resizeStartPosition = Main.AbsolutePosition

    input.Changed:Connect(function()
        if input.UserInputState == Enum.UserInputState.End then
            resizing = false
            resizeDirection = nil
            RestoreSize = Main.Size
        end
    end)
end

local function CreateResizeHandle(name, direction, size, position)
    local handle = Create("Frame", {
        Name = name,
        Size = size,
        Position = position,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = true,
        ZIndex = 100,
        Parent = Main
    })

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            BeginResize(direction, input)
        end
    end)

    ResizeHandles[#ResizeHandles + 1] = handle
    return handle
end

-- edges
CreateResizeHandle("ResizeLeft", "L", UDim2.new(0, 7, 1, -20), UDim2.fromOffset(0, 10))
CreateResizeHandle("ResizeRight", "R", UDim2.new(0, 7, 1, -20), UDim2.new(1, -7, 0, 10))
CreateResizeHandle("ResizeTop", "T", UDim2.new(1, -20, 0, 7), UDim2.fromOffset(10, 0))
CreateResizeHandle("ResizeBottom", "B", UDim2.new(1, -20, 0, 7), UDim2.new(0, 10, 1, -7))

-- corners
CreateResizeHandle("ResizeTL", "TL", UDim2.fromOffset(12, 12), UDim2.fromOffset(0, 0))
CreateResizeHandle("ResizeTR", "TR", UDim2.fromOffset(12, 12), UDim2.new(1, -12, 0, 0))
CreateResizeHandle("ResizeBL", "BL", UDim2.fromOffset(12, 12), UDim2.new(0, 0, 1, -12))
CreateResizeHandle("ResizeBR", "BR", UDim2.fromOffset(12, 12), UDim2.new(1, -12, 1, -12))

local ResizeGrip = Create("Frame", {
    Size = UDim2.fromOffset(14, 14),
    Position = UDim2.new(1, -18, 1, -18),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 90,
    Parent = Main
})

for i = 0, 2 do
    Create("Frame", {
        Size = UDim2.fromOffset(2, 2),
        Position = UDim2.fromOffset(5 + (i * 3), 9 - (i * 3)),
        BackgroundColor3 = COLORS.Dim,
        BorderSizePixel = 0,
        ZIndex = 91,
        Parent = ResizeGrip
    })
end

UserInputService.InputChanged:Connect(function(input)
    if not resizing or input.UserInputType ~= Enum.UserInputType.MouseMovement then
        return
    end

    local delta = input.Position - resizeStartMouse

    local startWidth = resizeStartSize.X
    local startHeight = resizeStartSize.Y
    local startX = resizeStartPosition.X
    local startY = resizeStartPosition.Y

    local newWidth = startWidth
    local newHeight = startHeight
    local newX = startX
    local newY = startY

    local direction = resizeDirection or ""

    if string.find(direction, "R", 1, true) then
        newWidth = Clamp(startWidth + delta.X, MIN_SIZE.X, MAX_SIZE.X)
    end

    if string.find(direction, "B", 1, true) then
        newHeight = Clamp(startHeight + delta.Y, MIN_SIZE.Y, MAX_SIZE.Y)
    end

    if string.find(direction, "L", 1, true) then
        newWidth = Clamp(startWidth - delta.X, MIN_SIZE.X, MAX_SIZE.X)
        newX = startX + (startWidth - newWidth)
    end

    if string.find(direction, "T", 1, true) then
        newHeight = Clamp(startHeight - delta.Y, MIN_SIZE.Y, MAX_SIZE.Y)
        newY = startY + (startHeight - newHeight)
    end

    Main.Position = UDim2.fromOffset(newX, newY)
    Main.Size = UDim2.fromOffset(newWidth, newHeight)
end)

--============================================================
-- MINIMIZE / CLOSE / HIDE
--============================================================

MinimizeButton.MouseButton1Click:Connect(function()
    minimized = not minimized

    if minimized then
        RestoreSize = Main.Size
        SizeConstraint.MinSize = Vector2.new(MIN_SIZE.X, 66)
        Pages.Visible = false
        PageSubtitle.Visible = false
        Footer.Visible = false
        Navigation.Visible = false
        ResizeGrip.Visible = false

        for _, handle in ipairs(ResizeHandles) do
            handle.Active = false
        end

        Tween(Main, {
            Size = UDim2.fromOffset(math.max(Main.AbsoluteSize.X, MIN_SIZE.X), 66)
        }, 0.24)
    else
        Tween(Main, {
            Size = RestoreSize
        }, 0.24)

        task.delay(0.14, function()
            if not minimized and ScreenGui.Parent then
                Pages.Visible = true
                PageSubtitle.Visible = true
                Footer.Visible = true
                Navigation.Visible = true
                ResizeGrip.Visible = true

                for _, handle in ipairs(ResizeHandles) do
                    handle.Active = true
                end

                SizeConstraint.MinSize = MIN_SIZE
            end
        end)
    end
end)

CloseButton.MouseButton1Click:Connect(function()
    AutoRolling = false
    AutoHatching = false
    TeleportRunning = false

    Tween(Main, {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(math.max(560, Main.AbsoluteSize.X - 30), math.max(350, Main.AbsoluteSize.Y - 30))
    }, 0.16)

    task.wait(0.16)

    if ScreenGui.Parent then
        ScreenGui:Destroy()
    end
end)

local hidden = false

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end

    if input.KeyCode == Enum.KeyCode.RightShift then
        hidden = not hidden
        Main.Visible = not hidden
    end
end)

--============================================================
-- CHARACTER RESPAWN
--============================================================

Player.CharacterAdded:Connect(function()
    task.wait(1)

    if TeleportRunning then
        TeleportStatus.Text = "RUNNING\nCharacter respawned     Loop continuing..."
    end
end)

--============================================================
-- INTRO / PRISMATIC ANIMATION
--============================================================

local FinalSize = Main.Size
Main.Size = UDim2.fromOffset(DEFAULT_SIZE.X - 25, DEFAULT_SIZE.Y - 20)
Main.BackgroundTransparency = 0.18

Tween(Main, {
    Size = FinalSize,
    BackgroundTransparency = 0
}, 0.30)

task.spawn(function()
    local direction = 1
    local offset = 0

    while ScreenGui.Parent do
        MainGradient.Rotation = (MainGradient.Rotation + 0.22) % 360

        offset += 0.0025 * direction

        if offset >= 0.22 then
            direction = -1
        elseif offset <= -0.22 then
            direction = 1
        end

        AuraButtonGradient.Offset = Vector2.new(offset, 0)
        HatchGradient.Offset = Vector2.new(-offset, 0)
        TeleportGradient.Offset = Vector2.new(offset, 0)

        task.wait(0.025)
    end
end)

SetTab("Aura")
