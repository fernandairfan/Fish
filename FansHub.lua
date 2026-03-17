--!strict
--[[
    FansHub - Clean Roblox/Luau GUI Library
    Original template inspired by the UI structure exposed in 06mrx/fishit,
    but rewritten from scratch for personal use.

    Features:
    - Window + tabs + sections
    - Button, toggle, slider, dropdown, textbox, paragraph
    - Toast notifications
    - Simple modal dialog
    - Minimize to floating button
    - Mobile-friendly sizing

    Basic usage is available at the bottom of this file.
--]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local FansHub = {}
FansHub.__index = FansHub

local DefaultTheme = {
    Background = Color3.fromRGB(12, 14, 24),
    Surface = Color3.fromRGB(18, 22, 34),
    SurfaceAlt = Color3.fromRGB(24, 28, 44),
    Sidebar = Color3.fromRGB(16, 18, 30),
    Border = Color3.fromRGB(48, 58, 94),
    Accent = Color3.fromRGB(122, 92, 255),
    AccentDark = Color3.fromRGB(84, 56, 208),
    Text = Color3.fromRGB(236, 240, 255),
    TextDim = Color3.fromRGB(164, 176, 210),
    Success = Color3.fromRGB(68, 201, 119),
    Warning = Color3.fromRGB(245, 181, 54),
    Danger = Color3.fromRGB(233, 86, 104),
    Overlay = Color3.fromRGB(4, 6, 12),
}

local function tween(object: Instance, properties: {[string]: any}, duration: number?)
    local info = TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
    TweenService:Create(object, info, properties):Play()
end

local function create(className: string, props: {[string]: any})
    local object = Instance.new(className)
    for key, value in pairs(props) do
        if key ~= "Parent" then
            (object :: any)[key] = value
        end
    end
    if props.Parent then
        object.Parent = props.Parent
    end
    return object
end

local function corner(parent: Instance, radius: number?)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
        Parent = parent,
    })
end

local function stroke(parent: Instance, color: Color3, thickness: number?)
    return create("UIStroke", {
        Color = color,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent,
    })
end

local function padding(parent: Instance, x: number, y: number)
    return create("UIPadding", {
        PaddingLeft = UDim.new(0, x),
        PaddingRight = UDim.new(0, x),
        PaddingTop = UDim.new(0, y),
        PaddingBottom = UDim.new(0, y),
        Parent = parent,
    })
end

local function listLayout(parent: Instance, gap: number?)
    return create("UIListLayout", {
        Padding = UDim.new(0, gap or 6),
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = parent,
    })
end

local function clamp(n: number, min: number, max: number): number
    if n < min then
        return min
    end
    if n > max then
        return max
    end
    return n
end

local function mergeTheme(inputTheme: {[string]: Color3}?)
    local theme = {}
    for key, value in pairs(DefaultTheme) do
        (theme :: any)[key] = value
    end
    if inputTheme then
        for key, value in pairs(inputTheme) do
            (theme :: any)[key] = value
        end
    end
    return theme
end

local function resolveParent(customParent: Instance?): Instance
    return customParent or PlayerGui
end

local function makeDraggable(dragHandle: GuiObject, target: GuiObject)
    local dragging = false
    local dragInput: InputObject? = nil
    local startPos: UDim2 = target.Position
    local startInputPos: Vector3 = Vector3.zero

    local function update(input: InputObject)
        local delta = input.Position - startInputPos
        target.Position = UDim2.new(
            startPos.X.Scale,
            startPos.X.Offset + delta.X,
            startPos.Y.Scale,
            startPos.Y.Offset + delta.Y
        )
    end

    dragHandle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startInputPos = input.Position
            startPos = target.Position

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
        if dragging and dragInput and input == dragInput then
            update(input)
        end
    end)
end

function FansHub.new(config: {[string]: any}?)
    local self = setmetatable({}, FansHub)
    self.Config = config or {}
    self.Theme = mergeTheme(self.Config.Theme)
    self.GuiName = self.Config.GuiName or "FansHubUI"
    self.NotificationContainer = nil
    return self
end

function FansHub:_getNotificationContainer(screenGui: ScreenGui): Frame
    if self.NotificationContainer and self.NotificationContainer.Parent == screenGui then
        return self.NotificationContainer
    end

    local holder = create("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -16, 0, 16),
        Size = UDim2.new(0, 320, 1, -32),
        BackgroundTransparency = 1,
        Parent = screenGui,
    })

    listLayout(holder, 8).HorizontalAlignment = Enum.HorizontalAlignment.Right
    self.NotificationContainer = holder
    return holder
end

function FansHub:Notify(screenGui: ScreenGui, title: string, message: string, duration: number?, kind: string?)
    local theme = self.Theme
    local container = self:_getNotificationContainer(screenGui)
    local accentMap = {
        info = theme.Accent,
        success = theme.Success,
        warning = theme.Warning,
        error = theme.Danger,
    }

    local color = accentMap[kind or "info"] or theme.Accent
    local card = create("Frame", {
        Size = UDim2.fromOffset(280, 68),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        BackgroundTransparency = 0.02,
        Parent = container,
    })
    corner(card, 10)
    stroke(card, color, 1.4)

    create("Frame", {
        Size = UDim2.new(0, 4, 1, 0),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Parent = card,
    })

    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 10),
        Size = UDim2.new(1, -28, 0, 18),
        Text = title,
        TextColor3 = theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        Parent = card,
    })

    create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(14, 30),
        Size = UDim2.new(1, -28, 0, 28),
        Text = message,
        TextWrapped = true,
        TextColor3 = theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        Font = Enum.Font.Gotham,
        TextSize = 12,
        Parent = card,
    })

    card.AnchorPoint = Vector2.new(1, 0)
    card.Position = UDim2.new(1, 18, 0, 0)
    tween(card, {Position = UDim2.new(1, 0, 0, 0)}, 0.24)

    task.delay(duration or 3.5, function()
        if card.Parent then
            tween(card, {Position = UDim2.new(1, 18, 0, 0), BackgroundTransparency = 1}, 0.22)
            task.delay(0.24, function()
                if card.Parent then
                    card:Destroy()
                end
            end)
        end
    end)

    return card
end

function FansHub:CreateWindow(config: {[string]: any}?)
    config = config or {}
    local theme = self.Theme

    local guiParent = resolveParent(config.Parent)
    local existing = guiParent:FindFirstChild(self.GuiName)
    if existing then
        existing:Destroy()
    end

    local screenGui = create("ScreenGui", {
        Name = self.GuiName,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = guiParent,
    })

    local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
    local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    local width = math.min(config.Width or (mobile and 460 or 700), viewport.X - 24)
    local height = math.min(config.Height or (mobile and 480 or 440), viewport.Y - 24)
    local sidebarWidth = mobile and 128 or 160

    local overlay = create("Frame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = theme.Overlay,
        BackgroundTransparency = 0.28,
        BorderSizePixel = 0,
        Parent = screenGui,
    })

    local main = create("Frame", {
        Name = "Main",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = theme.Background,
        BorderSizePixel = 0,
        Parent = screenGui,
    })
    corner(main, 14)
    stroke(main, theme.Border, 1.5)

    local header = create("Frame", {
        Size = UDim2.new(1, 0, 0, 54),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        Parent = main,
    })
    corner(header, 14)

    create("Frame", {
        Size = UDim2.new(1, 0, 0, 14),
        Position = UDim2.new(0, 0, 1, -14),
        BackgroundColor3 = theme.Surface,
        BorderSizePixel = 0,
        Parent = header,
    })

    local accentDot = create("Frame", {
        Size = UDim2.fromOffset(9, 9),
        Position = UDim2.new(0, 16, 0.5, -4),
        BackgroundColor3 = config.AccentColor or theme.Accent,
        BorderSizePixel = 0,
        Parent = header,
    })
    corner(accentDot, 99)

    local titleLabel = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(34, 8),
        Size = UDim2.new(1, -130, 0, 18),
        Text = config.Title or "FansHub",
        TextColor3 = theme.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        Parent = header,
    })

    local subtitleLabel = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(34, 27),
        Size = UDim2.new(1, -130, 0, 15),
        Text = config.Subtitle or "Personal Roblox GUI",
        TextColor3 = theme.TextDim,
        TextXAlignment = Enum.TextXAlignment.Left,
        Font = Enum.Font.Gotham,
        TextSize = 11,
        Parent = header,
    })

    local minimizeButton = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -74, 0.5, 0),
        Size = UDim2.fromOffset(26, 26),
        BackgroundColor3 = theme.SurfaceAlt,
        BorderSizePixel = 0,
        Text = "_",
        TextColor3 = theme.TextDim,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        Parent = header,
    })
    corner(minimizeButton, 7)

    local closeButton = create("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -40, 0.5, 0),
        Size = UDim2.fromOffset(26, 26),
        BackgroundColor3 = theme.SurfaceAlt,
        BorderSizePixel = 0,
        Text = "X",
        TextColor3 = theme.TextDim,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        Parent = header,
    })
    corner(closeButton, 7)

    local sidebar = create("ScrollingFrame", {
        Size = UDim2.new(0, sidebarWidth, 1, -64),
        Position = UDim2.new(0, 10, 0, 60),
        BackgroundColor3 = theme.Sidebar,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = theme.Accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        Parent = main,
    })
    corner(sidebar, 12)
    padding(sidebar, 8, 8)
    local sidebarList = listLayout(sidebar, 6)
    sidebarList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        sidebar.CanvasSize = UDim2.new(0, 0, 0, sidebarList.AbsoluteContentSize.Y + 20)
    end)

    local content = create("Frame", {
        Size = UDim2.new(1, -(sidebarWidth + 30), 1, -64),
        Position = UDim2.new(0, sidebarWidth + 20, 0, 60),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = main,
    })

    local floating = create("TextButton", {
        Visible = false,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -18, 0, 18),
        Size = UDim2.fromOffset(54, 54),
        BackgroundColor3 = config.AccentColor or theme.Accent,
        BorderSizePixel = 0,
        Text = config.FloatText or "FH",
        TextColor3 = theme.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 16,
        Parent = screenGui,
    })
    corner(floating, 27)
    stroke(floating, theme.Border, 1.6)

    makeDraggable(header, main)
    makeDraggable(floating, floating)

    local floatingDragStart = Vector3.zero
    local floatingMoved = false

    floating.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            floatingDragStart = input.Position
            floatingMoved = false
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - floatingDragStart
            if delta.Magnitude > 6 then
                floatingMoved = true
            end
        end
    end)

    local window = {
        Hub = self,
        ScreenGui = screenGui,
        Main = main,
        Sidebar = sidebar,
        Content = content,
        Tabs = {},
        CurrentTab = nil,
        Theme = theme,
    }

    function window:Notify(title: string, message: string, duration: number?, kind: string?)
        return self.Hub:Notify(self.ScreenGui, title, message, duration, kind)
    end

    function window:ShowModal(title: string, message: string, buttons: {{Text: string, Color: Color3?, Callback: (() -> ())?}}?)
        local overlayModal = create("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundColor3 = theme.Overlay,
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
            Parent = self.ScreenGui,
        })

        local box = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(320, 170),
            BackgroundColor3 = theme.Surface,
            BorderSizePixel = 0,
            Parent = overlayModal,
        })
        corner(box, 12)
        stroke(box, theme.Border, 1.4)

        create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(16, 14),
            Size = UDim2.new(1, -32, 0, 22),
            Text = title,
            TextColor3 = theme.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.GothamBold,
            TextSize = 15,
            Parent = box,
        })

        create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(16, 46),
            Size = UDim2.new(1, -32, 0, 56),
            Text = message,
            TextWrapped = true,
            TextColor3 = theme.TextDim,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            Font = Enum.Font.Gotham,
            TextSize = 12,
            Parent = box,
        })

        local row = create("Frame", {
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, -16),
            Size = UDim2.new(1, -32, 0, 34),
            Parent = box,
        })
        local rowLayout = create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Padding = UDim.new(0, 8),
            Parent = row,
        })
        rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center

        local function closeModal()
            overlayModal:Destroy()
        end

        for _, buttonData in ipairs(buttons or {{Text = "OK", Color = theme.Accent}}) do
            local btn = create("TextButton", {
                Size = UDim2.fromOffset(92, 34),
                BackgroundColor3 = buttonData.Color or theme.Accent,
                BorderSizePixel = 0,
                Text = buttonData.Text,
                TextColor3 = theme.Text,
                Font = Enum.Font.GothamBold,
                TextSize = 12,
                Parent = row,
            })
            corner(btn, 8)
            btn.MouseButton1Click:Connect(function()
                closeModal()
                if buttonData.Callback then
                    task.spawn(buttonData.Callback)
                end
            end)
        end

        return {
            Close = closeModal,
        }
    end

    function window:SetTitle(text: string)
        titleLabel.Text = text
    end

    function window:SetSubtitle(text: string)
        subtitleLabel.Text = text
    end

    function window:Destroy()
        self.ScreenGui:Destroy()
    end

    function window:SelectTab(tab)
        if self.CurrentTab == tab then
            return
        end

        for _, otherTab in ipairs(self.Tabs) do
            otherTab.Button.BackgroundColor3 = theme.SurfaceAlt
            otherTab.Button.BackgroundTransparency = 0.45
            otherTab.Label.TextColor3 = theme.TextDim
            otherTab.Content.Visible = false
        end

        self.CurrentTab = tab
        tab.Button.BackgroundColor3 = config.AccentColor or theme.Accent
        tab.Button.BackgroundTransparency = 0.1
        tab.Label.TextColor3 = theme.Text
        tab.Content.Visible = true
    end

    function window:AddTab(name: string)
        local tabButton = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 36),
            BackgroundColor3 = theme.SurfaceAlt,
            BackgroundTransparency = 0.45,
            BorderSizePixel = 0,
            Text = "",
            Parent = sidebar,
        })
        corner(tabButton, 9)

        local tabLabel = create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(12, 0),
            Size = UDim2.new(1, -24, 1, 0),
            Text = name,
            TextColor3 = theme.TextDim,
            TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.GothamMedium,
            TextSize = 12,
            Parent = tabButton,
        })

        local tabContent = create("ScrollingFrame", {
            Name = name .. "Content",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = config.AccentColor or theme.Accent,
            Visible = false,
            Parent = content,
        })
        padding(tabContent, 2, 2)
        local tabContentList = listLayout(tabContent, 8)
        tabContentList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            tabContent.CanvasSize = UDim2.new(0, 0, 0, tabContentList.AbsoluteContentSize.Y + 10)
        end)

        local tab = {
            Name = name,
            Button = tabButton,
            Label = tabLabel,
            Content = tabContent,
            Window = window,
        }

        function tab:AddSection(title: string)
            local card = create("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = theme.Surface,
                BorderSizePixel = 0,
                Parent = tabContent,
            })
            corner(card, 12)
            stroke(card, theme.Border, 1)
            padding(card, 12, 12)
            local contentList = listLayout(card, 8)

            if title and title ~= "" then
                create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 16),
                    Text = string.upper(title),
                    TextColor3 = config.AccentColor or theme.Accent,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.GothamBold,
                    TextSize = 11,
                    Parent = card,
                })

                create("Frame", {
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = theme.Border,
                    BorderSizePixel = 0,
                    Parent = card,
                })
            end

            local section = {
                Card = card,
                Window = window,
            }

            function section:AddParagraph(headerText: string, bodyText: string)
                local wrap = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = theme.SurfaceAlt,
                    BorderSizePixel = 0,
                    Parent = card,
                })
                corner(wrap, 10)
                padding(wrap, 10, 10)
                listLayout(wrap, 4)

                create("TextLabel", {
                    BackgroundTransparency = 1,
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Size = UDim2.new(1, 0, 0, 0),
                    Text = headerText,
                    TextWrapped = true,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.GothamBold,
                    TextSize = 13,
                    Parent = wrap,
                })

                create("TextLabel", {
                    BackgroundTransparency = 1,
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Size = UDim2.new(1, 0, 0, 0),
                    Text = bodyText,
                    TextWrapped = true,
                    TextColor3 = theme.TextDim,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    Parent = wrap,
                })

                return wrap
            end

            function section:AddButton(labelText: string, callback: (() -> ())?)
                local button = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, 38),
                    BackgroundColor3 = config.AccentColor or theme.Accent,
                    BorderSizePixel = 0,
                    Text = labelText,
                    TextColor3 = theme.Text,
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    Parent = card,
                })
                corner(button, 10)

                button.MouseEnter:Connect(function()
                    tween(button, {BackgroundColor3 = theme.AccentDark}, 0.15)
                end)
                button.MouseLeave:Connect(function()
                    tween(button, {BackgroundColor3 = config.AccentColor or theme.Accent}, 0.15)
                end)
                button.MouseButton1Click:Connect(function()
                    if callback then
                        task.spawn(callback)
                    end
                end)

                return button
            end

            function section:AddTextBox(labelText: string, placeholder: string?, callback: ((string, boolean) -> ())?)
                local wrap = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Parent = card,
                })
                listLayout(wrap, 4)

                create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 14),
                    Text = labelText,
                    TextColor3 = theme.TextDim,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    Parent = wrap,
                })

                local boxHolder = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 36),
                    BackgroundColor3 = theme.SurfaceAlt,
                    BorderSizePixel = 0,
                    Parent = wrap,
                })
                corner(boxHolder, 10)
                local boxStroke = stroke(boxHolder, theme.Border, 1)

                local box = create("TextBox", {
                    Size = UDim2.new(1, -20, 1, 0),
                    Position = UDim2.fromOffset(10, 0),
                    BackgroundTransparency = 1,
                    Text = "",
                    PlaceholderText = placeholder or "Type here...",
                    PlaceholderColor3 = theme.TextDim,
                    TextColor3 = theme.Text,
                    ClearTextOnFocus = false,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    Parent = boxHolder,
                })

                box.Focused:Connect(function()
                    tween(boxStroke, {Color = config.AccentColor or theme.Accent}, 0.15)
                end)
                box.FocusLost:Connect(function(enterPressed)
                    tween(boxStroke, {Color = theme.Border}, 0.15)
                    if callback then
                        task.spawn(callback, box.Text, enterPressed)
                    end
                end)

                return {
                    Box = box,
                    Get = function()
                        return box.Text
                    end,
                    Set = function(value: string)
                        box.Text = value
                    end,
                }
            end

            function section:AddToggle(labelText: string, defaultValue: boolean?, callback: ((boolean) -> ())?)
                local state = defaultValue == true
                local row = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, 40),
                    BackgroundColor3 = theme.SurfaceAlt,
                    BorderSizePixel = 0,
                    Text = "",
                    Parent = card,
                })
                corner(row, 10)

                create("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(12, 0),
                    Size = UDim2.new(1, -80, 1, 0),
                    Text = labelText,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    Parent = row,
                })

                local switch = create("Frame", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -12, 0.5, 0),
                    Size = UDim2.fromOffset(42, 22),
                    BackgroundColor3 = state and (config.AccentColor or theme.Accent) or theme.Background,
                    BorderSizePixel = 0,
                    Parent = row,
                })
                corner(switch, 99)

                local knob = create("Frame", {
                    Position = UDim2.fromOffset(state and 22 or 2, 2),
                    Size = UDim2.fromOffset(18, 18),
                    BackgroundColor3 = theme.Text,
                    BorderSizePixel = 0,
                    Parent = switch,
                })
                corner(knob, 99)

                local api = {}

                local function setState(nextState: boolean, silent: boolean?)
                    state = nextState
                    tween(switch, {BackgroundColor3 = state and (config.AccentColor or theme.Accent) or theme.Background}, 0.15)
                    tween(knob, {Position = UDim2.fromOffset(state and 22 or 2, 2)}, 0.15)
                    if not silent and callback then
                        task.spawn(callback, state)
                    end
                end

                row.MouseButton1Click:Connect(function()
                    setState(not state)
                end)

                api.Get = function()
                    return state
                end
                api.Set = function(value: boolean)
                    setState(value)
                end

                return api
            end

            function section:AddSlider(labelText: string, minValue: number, maxValue: number, defaultValue: number, callback: ((number) -> ())?, options: {[string]: any}?)
                local step = if options and options.Step then options.Step else 1
                local currentValue = clamp(defaultValue or minValue, minValue, maxValue)
                local dragging = false

                local wrap = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 62),
                    BackgroundColor3 = theme.SurfaceAlt,
                    BorderSizePixel = 0,
                    Parent = card,
                })
                corner(wrap, 10)

                create("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(12, 8),
                    Size = UDim2.new(1, -80, 0, 16),
                    Text = labelText,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    Parent = wrap,
                })

                local valueLabel = create("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.new(1, -70, 0, 8),
                    Size = UDim2.fromOffset(58, 16),
                    Text = tostring(currentValue),
                    TextColor3 = theme.TextDim,
                    TextXAlignment = Enum.TextXAlignment.Right,
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    Parent = wrap,
                })

                local track = create("Frame", {
                    Position = UDim2.new(0, 12, 0, 38),
                    Size = UDim2.new(1, -24, 0, 8),
                    BackgroundColor3 = theme.Background,
                    BorderSizePixel = 0,
                    Parent = wrap,
                })
                corner(track, 99)

                local fill = create("Frame", {
                    Size = UDim2.new(0, 0, 1, 0),
                    BackgroundColor3 = config.AccentColor or theme.Accent,
                    BorderSizePixel = 0,
                    Parent = track,
                })
                corner(fill, 99)

                local knob = create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.fromOffset(16, 16),
                    BackgroundColor3 = theme.Text,
                    BorderSizePixel = 0,
                    Parent = track,
                })
                corner(knob, 99)

                local api = {}

                local function refreshVisual()
                    local alpha = (currentValue - minValue) / (maxValue - minValue)
                    fill.Size = UDim2.new(alpha, 0, 1, 0)
                    knob.Position = UDim2.new(alpha, 0, 0.5, 0)
                    valueLabel.Text = tostring(currentValue)
                end

                local function setValue(nextValue: number, silent: boolean?)
                    local snapped = math.floor((clamp(nextValue, minValue, maxValue) - minValue) / step + 0.5) * step + minValue
                    currentValue = clamp(snapped, minValue, maxValue)
                    refreshVisual()
                    if not silent and callback then
                        task.spawn(callback, currentValue)
                    end
                end

                local function valueFromInput(input: InputObject)
                    local px = clamp(input.Position.X - track.AbsolutePosition.X, 0, track.AbsoluteSize.X)
                    local alpha = if track.AbsoluteSize.X <= 0 then 0 else px / track.AbsoluteSize.X
                    local value = minValue + ((maxValue - minValue) * alpha)
                    setValue(value)
                end

                track.InputBegan:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        valueFromInput(input)
                    end
                end)

                track.InputEnded:Connect(function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end)

                UserInputService.InputChanged:Connect(function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                        valueFromInput(input)
                    end
                end)

                refreshVisual()

                api.Get = function()
                    return currentValue
                end
                api.Set = function(value: number)
                    setValue(value)
                end

                return api
            end

            function section:AddDropdown(labelText: string, items: {string}, defaultValue: string?, callback: ((string) -> ())?)
                local selected = defaultValue or items[1] or "-"
                local expanded = false

                local wrap = create("Frame", {
                    Size = UDim2.new(1, 0, 0, 40),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Parent = card,
                })
                listLayout(wrap, 4)

                create("TextLabel", {
                    BackgroundTransparency = 1,
                    Size = UDim2.new(1, 0, 0, 14),
                    Text = labelText,
                    TextColor3 = theme.TextDim,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.GothamMedium,
                    TextSize = 12,
                    Parent = wrap,
                })

                local button = create("TextButton", {
                    Size = UDim2.new(1, 0, 0, 36),
                    BackgroundColor3 = theme.SurfaceAlt,
                    BorderSizePixel = 0,
                    Text = "",
                    Parent = wrap,
                })
                corner(button, 10)
                local buttonStroke = stroke(button, theme.Border, 1)

                local valueText = create("TextLabel", {
                    BackgroundTransparency = 1,
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -36, 1, 0),
                    Text = selected,
                    TextColor3 = theme.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Font = Enum.Font.Gotham,
                    TextSize = 12,
                    Parent = button,
                })

                local arrow = create("TextLabel", {
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -10, 0.5, 0),
                    Size = UDim2.fromOffset(20, 20),
                    Text = "v",
                    TextColor3 = theme.TextDim,
                    Font = Enum.Font.GothamBold,
                    TextSize = 12,
                    Parent = button,
                })

                local listFrame = create("ScrollingFrame", {
                    Visible = false,
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                    BackgroundColor3 = theme.SurfaceAlt,
                    BorderSizePixel = 0,
                    ScrollBarThickness = 2,
                    ScrollBarImageColor3 = config.AccentColor or theme.Accent,
                    Parent = wrap,
                })
                corner(listFrame, 10)
                padding(listFrame, 6, 6)
                local listItems = listLayout(listFrame, 4)
                listItems:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                    local desiredHeight = math.min(listItems.AbsoluteContentSize.Y + 12, 150)
                    listFrame.Size = UDim2.new(1, 0, 0, expanded and desiredHeight or 0)
                end)

                local api = {}

                local function setExpanded(state: boolean)
                    expanded = state
                    listFrame.Visible = expanded
                    arrow.Text = expanded and "^" or "v"
                    tween(buttonStroke, {Color = expanded and (config.AccentColor or theme.Accent) or theme.Border}, 0.15)
                    local desiredHeight = math.min(listItems.AbsoluteContentSize.Y + 12, 150)
                    tween(listFrame, {Size = UDim2.new(1, 0, 0, expanded and desiredHeight or 0)}, 0.18)
                    if not expanded then
                        task.delay(0.18, function()
                            if not expanded and listFrame.Parent then
                                listFrame.Visible = false
                            end
                        end)
                    end
                end

                local function selectItem(value: string, silent: boolean?)
                    selected = value
                    valueText.Text = value
                    setExpanded(false)
                    if not silent and callback then
                        task.spawn(callback, value)
                    end
                end

                local function rebuild(newItems: {string})
                    for _, child in ipairs(listFrame:GetChildren()) do
                        if child:IsA("TextButton") then
                            child:Destroy()
                        end
                    end
                    for _, item in ipairs(newItems) do
                        local option = create("TextButton", {
                            Size = UDim2.new(1, 0, 0, 30),
                            BackgroundColor3 = theme.Background,
                            BorderSizePixel = 0,
                            Text = item,
                            TextColor3 = theme.Text,
                            Font = Enum.Font.Gotham,
                            TextSize = 12,
                            Parent = listFrame,
                        })
                        corner(option, 8)
                        option.MouseButton1Click:Connect(function()
                            selectItem(item)
                        end)
                    end
                end

                rebuild(items)
                button.MouseButton1Click:Connect(function()
                    setExpanded(not expanded)
                end)

                api.Get = function()
                    return selected
                end
                api.Set = function(value: string)
                    selectItem(value)
                end
                api.Refresh = function(newItems: {string})
                    items = newItems
                    rebuild(newItems)
                    if #newItems > 0 and table.find(newItems, selected) == nil then
                        selected = newItems[1]
                        valueText.Text = selected
                    end
                end

                return api
            end

            return section
        end

        tabButton.MouseButton1Click:Connect(function()
            window:SelectTab(tab)
        end)

        table.insert(window.Tabs, tab)
        if not window.CurrentTab then
            window:SelectTab(tab)
        end

        return tab
    end

    local minimized = false

    local function minimize()
        minimized = true
        main.Visible = false
        overlay.Visible = false
        floating.Visible = true
    end

    local function restore()
        minimized = false
        floating.Visible = false
        overlay.Visible = true
        main.Visible = true
    end

    minimizeButton.MouseButton1Click:Connect(minimize)
    floating.MouseButton1Click:Connect(function()
        if minimized and not floatingMoved then
            restore()
        end
        task.delay(0.05, function()
            floatingMoved = false
        end)
    end)
    closeButton.MouseButton1Click:Connect(function()
        window:ShowModal("Close FansHub", "Yakin ingin menutup window ini?", {
            {
                Text = "Batal",
                Color = theme.SurfaceAlt,
            },
            {
                Text = "Tutup",
                Color = theme.Danger,
                Callback = function()
                    window:Destroy()
                end,
            },
        })
    end)

    self:Notify(screenGui, config.Title or "FansHub", "GUI berhasil dimuat.", 2.5, "success")

    return window
end

--[[
    CONTOH PEMAKAIAN

    local FansHub = loadstring(readfile("FansHub.lua"))()
    -- atau jadikan ModuleScript lalu require(module)

    local hub = FansHub.new()
    local window = hub:CreateWindow({
        Title = "FansHub",
        Subtitle = "Private GUI Template",
        FloatText = "FH",
        AccentColor = Color3.fromRGB(126, 96, 255),
    })

    local mainTab = window:AddTab("Main")
    local settingsTab = window:AddTab("Settings")

    local mainSection = mainTab:AddSection("Automation")
    mainSection:AddParagraph("Info", "Ganti callback tombol/toggle di bawah dengan logic script Anda sendiri.")

    mainSection:AddButton("Run Action", function()
        window:Notify("FansHub", "Action dijalankan.", 3, "info")
    end)

    local autoToggle = mainSection:AddToggle("Auto Feature", false, function(state)
        print("Auto Feature:", state)
    end)

    local speedSlider = mainSection:AddSlider("Speed", 0, 100, 25, function(value)
        print("Speed:", value)
    end, {Step = 5})

    local modeDropdown = mainSection:AddDropdown("Mode", {"Safe", "Balanced", "Fast"}, "Safe", function(value)
        print("Mode:", value)
    end)

    mainSection:AddTextBox("Target Name", "Masukkan nama...", function(text)
        print("Target:", text)
    end)

    local settingsSection = settingsTab:AddSection("Window")
    settingsSection:AddButton("Show Modal", function()
        window:ShowModal("FansHub", "Ini contoh modal sederhana.", {
            {Text = "OK", Color = Color3.fromRGB(126, 96, 255)}
        })
    end)

    return {
        autoToggle = autoToggle,
        speedSlider = speedSlider,
        modeDropdown = modeDropdown,
    }
--]]

return FansHub
