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

local MIN_SIZE = Vector2.new(720, 460)
local MAX_SIZE = Vector2.new(1180, 820)
local DEFAULT_SIZE = Vector2.new(840, 540)

--============================================================
-- THEME
--============================================================

local COLORS = {
    Background = Color3.fromRGB(8, 9, 13),
    Surface = Color3.fromRGB(12, 13, 19),
    Surface2 = Color3.fromRGB(17, 18, 26),
    Surface3 = Color3.fromRGB(23, 24, 34),
    SurfaceHover = Color3.fromRGB(29, 30, 42),
    Border = Color3.fromRGB(46, 48, 65),
    BorderSoft = Color3.fromRGB(34, 36, 49),

    Purple = Color3.fromRGB(124, 92, 255),
    PurpleLight = Color3.fromRGB(174, 151, 255),
    Pink = Color3.fromRGB(203, 113, 255),
    Blue = Color3.fromRGB(92, 145, 255),
    Cyan = Color3.fromRGB(104, 211, 255),

    Text = Color3.fromRGB(246, 247, 251),
    Muted = Color3.fromRGB(157, 160, 178),
    Dim = Color3.fromRGB(93, 96, 115),

    Green = Color3.fromRGB(102, 229, 161),
    Red = Color3.fromRGB(255, 104, 128),
    Yellow = Color3.fromRGB(247, 201, 98)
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
    DisplayOrder = 999,
    Parent = PlayerGui
})

local Shadow = Create("Frame", {
    Name = "Shadow",
    Size = UDim2.fromOffset(DEFAULT_SIZE.X + 18, DEFAULT_SIZE.Y + 18),
    Position = UDim2.new(0.5, -(DEFAULT_SIZE.X + 18) / 2, 0.5, -(DEFAULT_SIZE.Y + 18) / 2 + 7),
    BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    BackgroundTransparency = 0.48,
    BorderSizePixel = 0,
    ZIndex = 0,
    Parent = ScreenGui
})
Corner(Shadow, 22)

local Main = Create("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(DEFAULT_SIZE.X, DEFAULT_SIZE.Y),
    Position = UDim2.new(0.5, -DEFAULT_SIZE.X / 2, 0.5, -DEFAULT_SIZE.Y / 2),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    ZIndex = 1,
    Parent = ScreenGui
})

Corner(Main, 18)

local SizeConstraint = Instance.new("UISizeConstraint")
SizeConstraint.MinSize = MIN_SIZE
SizeConstraint.MaxSize = MAX_SIZE
SizeConstraint.Parent = Main

local MainStroke = Stroke(Main, COLORS.Border, 0.12, 1)
local MainGradient = Instance.new("UIGradient")
MainGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.00, COLORS.Purple),
    ColorSequenceKeypoint.new(0.36, COLORS.Pink),
    ColorSequenceKeypoint.new(0.68, COLORS.Blue),
    ColorSequenceKeypoint.new(1.00, COLORS.Purple)
})
MainGradient.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0.00, 0.18),
    NumberSequenceKeypoint.new(0.50, 0.58),
    NumberSequenceKeypoint.new(1.00, 0.18)
})
MainGradient.Parent = MainStroke

local BackgroundGradient = Instance.new("UIGradient")
BackgroundGradient.Rotation = 110
BackgroundGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0.00, Color3.fromRGB(13, 14, 21)),
    ColorSequenceKeypoint.new(0.48, Color3.fromRGB(8, 9, 13)),
    ColorSequenceKeypoint.new(1.00, Color3.fromRGB(12, 10, 18))
})
BackgroundGradient.Parent = Main

local Body = Create("Frame", {
    Name = "Body",
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 2,
    Parent = Main
})

local function SyncShadow()
    if not Shadow or not Main then
        return
    end

    Shadow.Position = UDim2.new(
        Main.Position.X.Scale,
        Main.Position.X.Offset - 9,
        Main.Position.Y.Scale,
        Main.Position.Y.Offset - 2
    )
    Shadow.Size = UDim2.new(
        Main.Size.X.Scale,
        Main.Size.X.Offset + 18,
        Main.Size.Y.Scale,
        Main.Size.Y.Offset + 18
    )
end

Main:GetPropertyChangedSignal("Position"):Connect(SyncShadow)
Main:GetPropertyChangedSignal("Size"):Connect(SyncShadow)
SyncShadow()

--============================================================
-- SIDEBAR
--============================================================

local SIDEBAR_WIDTH = 208

local Sidebar = Create("Frame", {
    Name = "Sidebar",
    Size = UDim2.new(0, SIDEBAR_WIDTH, 1, 0),
    BackgroundColor3 = COLORS.Surface,
    BorderSizePixel = 0,
    ZIndex = 2,
    Parent = Body
})

local SidebarGradient = Instance.new("UIGradient")
SidebarGradient.Rotation = 90
SidebarGradient.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 16, 24)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(11, 12, 18))
})
SidebarGradient.Parent = Sidebar

local SidebarDivider = Create("Frame", {
    Size = UDim2.new(0, 1, 1, -28),
    Position = UDim2.new(1, -1, 0, 14),
    BackgroundColor3 = COLORS.BorderSoft,
    BackgroundTransparency = 0.18,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = Sidebar
})

local BrandMark = Create("Frame", {
    Size = UDim2.fromOffset(38, 38),
    Position = UDim2.fromOffset(16, 16),
    BackgroundColor3 = COLORS.Surface3,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = Sidebar
})
Corner(BrandMark, 11)
local BrandStroke = Stroke(BrandMark, COLORS.Purple, 0.32, 1)

local BrandGlow = Instance.new("UIGradient")
BrandGlow.Rotation = 45
BrandGlow.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, COLORS.Purple),
    ColorSequenceKeypoint.new(1, COLORS.Blue)
})
BrandGlow.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0.28),
    NumberSequenceKeypoint.new(1, 0.72)
})
BrandGlow.Parent = BrandMark

Create("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "P",
    TextColor3 = COLORS.Text,
    TextSize = 17,
    Font = Enum.Font.GothamBold,
    ZIndex = 4,
    Parent = BrandMark
})

local Logo = Create("TextLabel", {
    Size = UDim2.new(1, -74, 0, 22),
    Position = UDim2.fromOffset(64, 16),
    BackgroundTransparency = 1,
    Text = "PRISMATIC",
    TextColor3 = COLORS.Text,
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
    Parent = Sidebar
})

local Version = Create("TextLabel", {
    Size = UDim2.new(1, -74, 0, 16),
    Position = UDim2.fromOffset(64, 38),
    BackgroundTransparency = 1,
    Text = "utility suite  •  v3.4",
    TextColor3 = COLORS.Dim,
    TextSize = 9,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
    Parent = Sidebar
})

local NavCaption = Create("TextLabel", {
    Size = UDim2.new(1, -32, 0, 16),
    Position = UDim2.fromOffset(16, 82),
    BackgroundTransparency = 1,
    Text = "WORKSPACE",
    TextColor3 = COLORS.Dim,
    TextSize = 9,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 3,
    Parent = Sidebar
})

local NavigationShell = Create("Frame", {
    Size = UDim2.new(1, -24, 0, 214),
    Position = UDim2.fromOffset(12, 103),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = Sidebar
})

local Navigation = Create("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    ZIndex = 3,
    Parent = NavigationShell
})

local NavLayout = Instance.new("UIListLayout")
NavLayout.FillDirection = Enum.FillDirection.Vertical
NavLayout.Padding = UDim.new(0, 7)
NavLayout.SortOrder = Enum.SortOrder.LayoutOrder
NavLayout.Parent = Navigation

local FooterCard = Create("Frame", {
    Size = UDim2.new(1, -24, 0, 54),
    Position = UDim2.new(0, 12, 1, -66),
    BackgroundColor3 = COLORS.Surface2,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = Sidebar
})
Corner(FooterCard, 12)
Stroke(FooterCard, COLORS.BorderSoft, 0.28, 1)

local FooterDot = Create("Frame", {
    Size = UDim2.fromOffset(7, 7),
    Position = UDim2.fromOffset(13, 14),
    BackgroundColor3 = COLORS.Green,
    BorderSizePixel = 0,
    ZIndex = 4,
    Parent = FooterCard
})
Corner(FooterDot, 999)

local Footer = Create("TextLabel", {
    Size = UDim2.new(1, -34, 1, -12),
    Position = UDim2.fromOffset(28, 6),
    BackgroundTransparency = 1,
    Text = "Ready\nRight Shift  •  hide / show",
    TextColor3 = COLORS.Muted,
    TextSize = 9,
    Font = Enum.Font.GothamMedium,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Center,
    ZIndex = 4,
    Parent = FooterCard
})

--============================================================
-- CONTENT
--============================================================

local Content = Create("Frame", {
    Name = "Content",
    Size = UDim2.new(1, -SIDEBAR_WIDTH, 1, 0),
    Position = UDim2.fromOffset(SIDEBAR_WIDTH, 0),
    BackgroundTransparency = 1,
    ZIndex = 2,
    Parent = Body
})

local Header = Create("Frame", {
    Name = "Header",
    Size = UDim2.new(1, 0, 0, 78),
    BackgroundTransparency = 1,
    ZIndex = 3,
    Parent = Content
})

local PageTitle = Create("TextLabel", {
    Size = UDim2.new(1, -210, 0, 26),
    Position = UDim2.fromOffset(22, 15),
    BackgroundTransparency = 1,
    Text = "Aura Roll",
    TextColor3 = COLORS.Text,
    TextSize = 18,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
    Parent = Header
})

local PageSubtitle = Create("TextLabel", {
    Size = UDim2.new(1, -210, 0, 18),
    Position = UDim2.fromOffset(22, 42),
    BackgroundTransparency = 1,
    Text = "Configure automatic aura rolling",
    TextColor3 = COLORS.Muted,
    TextSize = 10,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 4,
    Parent = Header
})

local StatusPill = Create("Frame", {
    Size = UDim2.fromOffset(74, 26),
    Position = UDim2.new(1, -150, 0, 18),
    BackgroundColor3 = COLORS.Surface2,
    BorderSizePixel = 0,
    ZIndex = 4,
    Parent = Header
})
Corner(StatusPill, 999)
Stroke(StatusPill, COLORS.BorderSoft, 0.20, 1)

local StatusDot = Create("Frame", {
    Size = UDim2.fromOffset(6, 6),
    Position = UDim2.fromOffset(10, 10),
    BackgroundColor3 = COLORS.Green,
    BorderSizePixel = 0,
    ZIndex = 5,
    Parent = StatusPill
})
Corner(StatusDot, 999)

Create("TextLabel", {
    Size = UDim2.new(1, -23, 1, 0),
    Position = UDim2.fromOffset(22, 0),
    BackgroundTransparency = 1,
    Text = "ONLINE",
    TextColor3 = COLORS.Muted,
    TextSize = 8,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
    ZIndex = 5,
    Parent = StatusPill
})

local MinimizeButton = Create("TextButton", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.new(1, -70, 0, 16),
    BackgroundColor3 = COLORS.Surface2,
    BorderSizePixel = 0,
    Text = "−",
    TextColor3 = COLORS.Muted,
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    ZIndex = 4,
    Parent = Header
})
Corner(MinimizeButton, 9)
Stroke(MinimizeButton, COLORS.BorderSoft, 0.25, 1)
AddHover(MinimizeButton, COLORS.Surface2, COLORS.SurfaceHover)

local CloseButton = Create("TextButton", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.new(1, -34, 0, 16),
    BackgroundColor3 = COLORS.Surface2,
    BorderSizePixel = 0,
    Text = "×",
    TextColor3 = COLORS.Muted,
    TextSize = 16,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    ZIndex = 4,
    Parent = Header
})
Corner(CloseButton, 9)
Stroke(CloseButton, COLORS.BorderSoft, 0.25, 1)
AddHover(CloseButton, COLORS.Surface2, Color3.fromRGB(54, 28, 37))

local HeaderDivider = Create("Frame", {
    Size = UDim2.new(1, -38, 0, 1),
    Position = UDim2.fromOffset(19, 72),
    BackgroundColor3 = COLORS.BorderSoft,
    BackgroundTransparency = 0.30,
    BorderSizePixel = 0,
    ZIndex = 3,
    Parent = Header
})

local Pages = Create("Frame", {
    Name = "Pages",
    Size = UDim2.new(1, -32, 1, -94),
    Position = UDim2.fromOffset(16, 82),
    BackgroundTransparency = 1,
    ZIndex = 2,
    Parent = Content
})

local function CreatePage(name)
    local page = Create("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = COLORS.PurpleLight,
        ScrollBarImageTransparency = 0.28,
        CanvasSize = UDim2.fromOffset(0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
        ZIndex = 2,
        Parent = Pages
    })

    Padding(page, 2, 8, 2, 12)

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
        ZIndex = 2,
        Parent = parent
    })

    Corner(card, 14)
    Stroke(card, COLORS.BorderSoft, 0.18, 1)

    local gradient = Instance.new("UIGradient")
    gradient.Rotation = 90
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 21, 30)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 17, 24))
    })
    gradient.Parent = card

    return card
end

local function CreateSectionHeader(parent, title, description)
    Create("TextLabel", {
        Size = UDim2.new(1, -30, 0, 22),
        Position = UDim2.fromOffset(15, 12),
        BackgroundTransparency = 1,
        Text = title,
        TextColor3 = COLORS.Text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 3,
        Parent = parent
    })

    if description then
        Create("TextLabel", {
            Size = UDim2.new(1, -30, 0, 16),
            Position = UDim2.fromOffset(15, 33),
            BackgroundTransparency = 1,
            Text = description,
            TextColor3 = COLORS.Muted,
            TextSize = 9,
            Font = Enum.Font.Gotham,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 3,
            Parent = parent
        })
    end
end

local function CreateSwitch(parent, text, description, y, defaultValue, callback)
    local state = defaultValue == true

    local holder = Create("Frame", {
        Size = UDim2.new(1, -30, 0, 42),
        Position = UDim2.fromOffset(15, y),
        BackgroundColor3 = Color3.fromRGB(13, 14, 20),
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = parent
    })
    Corner(holder, 10)
    Stroke(holder, COLORS.BorderSoft, 0.44, 1)

    Create("TextLabel", {
        Size = UDim2.new(1, -78, 0, 18),
        Position = UDim2.fromOffset(11, 5),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COLORS.Text,
        TextSize = 10,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = holder
    })

    Create("TextLabel", {
        Size = UDim2.new(1, -78, 0, 14),
        Position = UDim2.fromOffset(11, 22),
        BackgroundTransparency = 1,
        Text = description or "",
        TextColor3 = COLORS.Dim,
        TextSize = 8,
        Font = Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 4,
        Parent = holder
    })

    local switch = Create("TextButton", {
        Size = UDim2.fromOffset(40, 22),
        Position = UDim2.new(1, -51, 0, 10),
        BackgroundColor3 = state and COLORS.Purple or Color3.fromRGB(38, 40, 51),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
        Parent = holder
    })
    Corner(switch, 999)

    local circle = Create("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.fromRGB(249, 249, 252),
        BorderSizePixel = 0,
        ZIndex = 5,
        Parent = switch
    })
    Corner(circle, 999)

    local function render()
        Tween(switch, {
            BackgroundColor3 = state and COLORS.Purple or Color3.fromRGB(38, 40, 51)
        }, 0.16)

        Tween(circle, {
            Position = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3)
        }, 0.16)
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
        Size = UDim2.new(widthScale or 1, widthScale == 1 and -30 or -8, 0, 40),
        Position = UDim2.fromOffset(15, y),
        BackgroundColor3 = COLORS.Purple,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
        ZIndex = 3,
        Parent = parent
    })

    Corner(button, 10)
    Stroke(button, COLORS.PurpleLight, 0.62, 1)
    AddHover(button, COLORS.Purple, Color3.fromRGB(140, 109, 255))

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
        Size = UDim2.new(1, 0, 0, 45),
        BackgroundColor3 = COLORS.Surface,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = false,
        LayoutOrder = order,
        ZIndex = 3,
        Parent = Navigation
    })
    Corner(button, 11)

    local activeFill = Create("Frame", {
        Name = "ActiveFill",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = COLORS.Surface3,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = button
    })
    Corner(activeFill, 11)
    Stroke(activeFill, COLORS.BorderSoft, 0.32, 1)

    local activeGradient = Instance.new("UIGradient")
    activeGradient.Rotation = 12
    activeGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0.00, Color3.fromRGB(79, 59, 144)),
        ColorSequenceKeypoint.new(0.50, Color3.fromRGB(48, 39, 78)),
        ColorSequenceKeypoint.new(1.00, Color3.fromRGB(31, 38, 67))
    })
    activeGradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0.00, 0.28),
        NumberSequenceKeypoint.new(1.00, 0.50)
    })
    activeGradient.Parent = activeFill

    local indicator = Create("Frame", {
        Size = UDim2.fromOffset(3, 21),
        Position = UDim2.fromOffset(1, 12),
        BackgroundColor3 = COLORS.PurpleLight,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 5,
        Parent = button
    })
    Corner(indicator, 999)

    local iconBack = Create("Frame", {
        Size = UDim2.fromOffset(29, 29),
        Position = UDim2.fromOffset(10, 8),
        BackgroundColor3 = COLORS.Surface3,
        BackgroundTransparency = 0.28,
        BorderSizePixel = 0,
        ZIndex = 4,
        Parent = button,
        Name = "IconBack"
    })
    Corner(iconBack, 9)

    Create("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = icon,
        TextColor3 = COLORS.Muted,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        ZIndex = 5,
        Parent = iconBack,
        Name = "Icon"
    })

    Create("TextLabel", {
        Size = UDim2.new(1, -58, 1, 0),
        Position = UDim2.fromOffset(49, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = COLORS.Muted,
        TextSize = 10,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 5,
        Parent = button,
        Name = "Label"
    })

    button.MouseEnter:Connect(function()
        if CurrentTab ~= id then
            Tween(button, {BackgroundTransparency = 0.36}, 0.12)
        end
    end)

    button.MouseLeave:Connect(function()
        if CurrentTab ~= id then
            Tween(button, {BackgroundTransparency = 1}, 0.12)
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

local AuraTab = CreateNavButton("Aura", "A", "Aura Roll", 1)
local PowerTab = CreateNavButton("Power", "P", "Power", 2)
local HatchTab = CreateNavButton("Hatch", "H", "Auto Hatch", 3)
local TeleportTab = CreateNavButton("Teleport", "W", "Auto-Win", 4)

local function SetTab(id)
    CurrentTab = id

    AuraPage.Visible = id == "Aura"
    PowerPage.Visible = id == "Power"
    HatchPage.Visible = id == "Hatch"
    TeleportPage.Visible = id == "Teleport"

    if id == "Aura" then
        PageTitle.Text = "Aura Roll"
        PageSubtitle.Text = "Automate rolls and stop on the rarity you want"
    elseif id == "Power" then
        PageTitle.Text = "Power Control"
        PageSubtitle.Text = "Fine-tune mining power and visual preferences"
    elseif id == "Hatch" then
        PageTitle.Text = "Auto Hatch"
        PageSubtitle.Text = "Open Frost Egg automatically with precise timing"
    else
        PageTitle.Text = "Auto-Win"
        PageSubtitle.Text = "Cycle between the configured finish positions"
    end

    for tabId, tab in pairs(Tabs) do
        local selected = tabId == id
        local label = tab.Button:FindFirstChild("Label")
        local icon = tab.IconBack and tab.IconBack:FindFirstChild("Icon")

        Tween(tab.Button, {
            BackgroundTransparency = selected and 1 or 1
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
                BackgroundColor3 = selected and Color3.fromRGB(48, 40, 72) or COLORS.Surface3,
                BackgroundTransparency = selected and 0 or 0.28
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
Corner(PreviousAura, 10)
AddHover(PreviousAura, COLORS.Surface3, COLORS.SurfaceHover)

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
Corner(SelectedAura, 10)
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
Corner(NextAura, 10)
AddHover(NextAura, COLORS.Surface3, COLORS.SurfaceHover)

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
Corner(AuraButton, 10)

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
Corner(PowerInput, 10)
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
Corner(ApplyPowerButton, 10)
AddHover(ApplyPowerButton, COLORS.Purple, Color3.fromRGB(140, 109, 255))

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
Corner(ResetPowerButton, 10)
AddHover(ResetPowerButton, COLORS.Surface3, COLORS.SurfaceHover)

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
    AddHover(button, COLORS.Surface3, COLORS.SurfaceHover)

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
Corner(EggNameLabel, 10)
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
Corner(HatchModeLabel, 10)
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
Corner(HatchModeButton, 10)
AddHover(HatchModeButton, COLORS.Surface3, COLORS.SurfaceHover)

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
Corner(HatchDelayInput, 10)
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
Corner(HatchDelayButton, 10)
AddHover(HatchDelayButton, COLORS.Surface3, COLORS.SurfaceHover)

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
Corner(HatchButton, 10)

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
Corner(TeleportButton, 10)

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
        SizeConstraint.MinSize = Vector2.new(MIN_SIZE.X, 72)
        Pages.Visible = false
        PageSubtitle.Visible = false
        Footer.Visible = false
        FooterCard.Visible = false
        Navigation.Visible = false
        ResizeGrip.Visible = false

        for _, handle in ipairs(ResizeHandles) do
            handle.Active = false
        end

        Tween(Main, {
            Size = UDim2.fromOffset(math.max(Main.AbsoluteSize.X, MIN_SIZE.X), 72)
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
                FooterCard.Visible = true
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

    Tween(Shadow, { BackgroundTransparency = 1 }, 0.16)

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
        Shadow.Visible = not hidden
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
Main.Size = UDim2.fromOffset(DEFAULT_SIZE.X - 22, DEFAULT_SIZE.Y - 18)
Main.BackgroundTransparency = 0.14
Shadow.BackgroundTransparency = 0.75

Tween(Main, {
    Size = FinalSize,
    BackgroundTransparency = 0
}, 0.30)
Tween(Shadow, {
    BackgroundTransparency = 0.48
}, 0.34)

task.spawn(function()
    local direction = 1
    local offset = 0

    while ScreenGui.Parent do
        MainGradient.Rotation = (MainGradient.Rotation + 0.10) % 360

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
