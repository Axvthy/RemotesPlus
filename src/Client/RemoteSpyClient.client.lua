-- Remotes+ client interface
-- Place as a LocalScript in StarterPlayerScripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remoteFolder = ReplicatedStorage:WaitForChild("RemoteSpy")
local logRemote = remoteFolder:WaitForChild("LogUpdate")

local MAX_HISTORY = 500
local history = {}
local blacklist = {}
local selectedRecord = nil
local currentTab = "CALLS"
local searchQuery = ""

local COLORS = {
    Background = Color3.fromRGB(22, 24, 32),
    Panel = Color3.fromRGB(17, 19, 26),
    Row = Color3.fromRGB(35, 39, 51),
    RowHover = Color3.fromRGB(48, 54, 69),
    Text = Color3.fromRGB(235, 238, 245),
    Muted = Color3.fromRGB(145, 153, 170),
    Blue = Color3.fromRGB(65, 135, 210),
    Green = Color3.fromRGB(85, 190, 130),
    Red = Color3.fromRGB(160, 70, 75),
}

local gui = Instance.new("ScreenGui")
gui.Name = "RemotesPlus"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className, parent, properties)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function addCorner(object, radius)
    make("UICorner", object, {
        CornerRadius = UDim.new(0, radius or 6),
    })
end

local main = make("Frame", gui, {
    Name = "Main",
    Size = UDim2.fromOffset(780, 490),
    Position = UDim2.new(0.5, -390, 0.5, -245),
    BackgroundColor3 = COLORS.Background,
    BorderSizePixel = 0,
})
addCorner(main, 10)

local topBar = make("Frame", main, {
    Size = UDim2.new(1, 0, 0, 42),
    BackgroundColor3 = Color3.fromRGB(28, 31, 41),
    BorderSizePixel = 0,
})
addCorner(topBar, 10)

local title = make("TextLabel", topBar, {
    Position = UDim2.fromOffset(15, 0),
    Size = UDim2.new(1, -150, 1, 0),
    BackgroundTransparency = 1,
    Text = "REMOTES+",
    TextColor3 = COLORS.Text,
    Font = Enum.Font.GothamBold,
    TextSize = 16,
    TextXAlignment = Enum.TextXAlignment.Left,
})

local status = make("TextLabel", topBar, {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -15, 0.5, 0),
    Size = UDim2.fromOffset(115, 22),
    BackgroundTransparency = 1,
    Text = "● CONNECTED",
    TextColor3 = COLORS.Green,
    Font = Enum.Font.GothamBold,
    TextSize = 10,
})

-- Simple drag handling without deprecated Frame.Draggable.
local dragging = false
local dragStart
local startPosition

topBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch
    ) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

local function button(parent, text, size, position, color)
    local object = make("TextButton", parent, {
        Size = size,
        Position = position,
        BackgroundColor3 = color or COLORS.Row,
        BorderSizePixel = 0,
        Text = text,
        TextColor3 = COLORS.Text,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        AutoButtonColor = true,
    })
    addCorner(object, 5)
    return object
end

local callsTab = button(main, "CALL HISTORY", UDim2.fromOffset(125, 30),
    UDim2.fromOffset(14, 52), COLORS.Blue)
local explorerTab = button(main, "REMOTE EXPLORER", UDim2.fromOffset(145, 30),
    UDim2.fromOffset(147, 52))
local clearButton = button(main, "CLEAR HISTORY", UDim2.fromOffset(115, 30),
    UDim2.new(1, -129, 0, 52), COLORS.Red)

local search = make("TextBox", main, {
    Position = UDim2.fromOffset(14, 92),
    Size = UDim2.fromOffset(330, 30),
    BackgroundColor3 = COLORS.Row,
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "Search by remote name or path...",
    PlaceholderColor3 = COLORS.Muted,
    TextColor3 = COLORS.Text,
    Font = Enum.Font.Gotham,
    TextSize = 11,
    ClearTextOnFocus = false,
})
addCorner(search, 5)

local leftPanel = make("ScrollingFrame", main, {
    Position = UDim2.fromOffset(14, 132),
    Size = UDim2.new(0, 330, 1, -146),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 5,
    CanvasSize = UDim2.new(),
})
addCorner(leftPanel, 7)

local listLayout = make("UIListLayout", leftPanel, {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
})
make("UIPadding", leftPanel, {
    PaddingTop = UDim.new(0, 6),
    PaddingLeft = UDim.new(0, 5),
    PaddingRight = UDim.new(0, 5),
})

listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    leftPanel.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 12)
end)

local rightPanel = make("Frame", main, {
    Position = UDim2.fromOffset(356, 92),
    Size = UDim2.new(1, -370, 1, -106),
    BackgroundColor3 = COLORS.Panel,
    BorderSizePixel = 0,
})
addCorner(rightPanel, 7)

local detailHeading = make("TextLabel", rightPanel, {
    Position = UDim2.fromOffset(12, 8),
    Size = UDim2.new(1, -24, 0, 25),
    BackgroundTransparency = 1,
    Text = "SELECT A CALL",
    TextColor3 = COLORS.Blue,
    TextXAlignment = Enum.TextXAlignment.Left,
    Font = Enum.Font.GothamBold,
    TextSize = 13,
})

local detailText = make("TextLabel", rightPanel, {
    Position = UDim2.fromOffset(12, 39),
    Size = UDim2.new(1, -24, 0, 125),
    BackgroundColor3 = Color3.fromRGB(27, 30, 40),
    BorderSizePixel = 0,
    Text = "Choose an entry from the list to inspect it.",
    TextColor3 = COLORS.Text,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = true,
    Font = Enum.Font.Code,
    TextSize = 11,
})
addCorner(detailText, 5)

local codeBox = make("TextBox", rightPanel, {
    Position = UDim2.fromOffset(12, 174),
    Size = UDim2.new(1, -24, 1, -222),
    BackgroundColor3 = Color3.fromRGB(27, 30, 40),
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "Generated Luau appears here...",
    PlaceholderColor3 = COLORS.Muted,
    TextColor3 = Color3.fromRGB(160, 220, 170),
    TextXAlignment = Enum.TextXAlignment.Left,
    TextYAlignment = Enum.TextYAlignment.Top,
    TextWrapped = false,
    MultiLine = true,
    ClearTextOnFocus = false,
    Font = Enum.Font.Code,
    TextSize = 11,
})
addCorner(codeBox, 5)

local generateButton = button(rightPanel, "GENERATE CODE",
    UDim2.fromOffset(125, 28), UDim2.new(0, 12, 1, -39), COLORS.Blue)
local blacklistButton = button(rightPanel, "BLACKLIST REMOTE",
    UDim2.fromOffset(135, 28), UDim2.new(0, 145, 1, -39), COLORS.Red)

local function clearRows()
    for _, child in ipairs(leftPanel:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
end

local function addRow(text, callback, rowColor)
    local row = button(leftPanel, text,
        UDim2.new(1, -4, 0, 39), UDim2.new(), rowColor or COLORS.Row)
    row.TextXAlignment = Enum.TextXAlignment.Left
    row.TextTruncate = Enum.TextTruncate.AtEnd
    row.MouseButton1Click:Connect(callback)
    return row
end

local function isBlacklisted(path)
    return blacklist[path] == true
end

local function matchesSearch(text)
    return searchQuery == ""
        or string.find(string.lower(text), string.lower(searchQuery), 1, true) ~= nil
end

local function safeCodeForArgument(argument)
    if argument.Code ~= nil then
        return argument.Code
    end
    if argument.Type == "Instance" then
        return "nil -- TODO: resolve Instance: " .. tostring(argument.Value)
    end
    return "nil -- TODO: unsupported type " .. tostring(argument.Type)
end

local function makeRemoteExpression(path)
    -- FullName is used as a readable hint; WaitForChild is generated per segment.
    local expression = "game"
    for segment in string.gmatch(path, "[^%.]+") do
        expression = expression .. ":WaitForChild(" .. string.format("%q", segment) .. ")"
    end
    return expression
end

local function generateSource(record)
    if not record then
        return ""
    end

    local argumentSource = {}
    for index, argument in ipairs(record.Arguments or {}) do
        argumentSource[index] = safeCodeForArgument(argument)
    end

    local method = record.Method == "InvokeServer" and "InvokeServer" or "FireServer"
    local expression = makeRemoteExpression(record.Path)

    return "-- Remotes+ generated example\n"
        .. "-- Review Instance placeholders and arguments before use.\n"
        .. "local remote = " .. expression .. "\n"
        .. "remote:" .. method .. "(" .. table.concat(argumentSource, ", ") .. ")"
end

local function showRecord(record)
    selectedRecord = record
    if not record then
        return
    end

    detailHeading.Text = record.Name or "UNKNOWN REMOTE"

    local lines = {
        "Method: " .. tostring(record.Method),
        "Class: " .. tostring(record.Class),
        "Player: " .. tostring(record.Player),
        "UserId: " .. tostring(record.UserId),
        "Path: " .. tostring(record.Path),
        "Time: " .. tostring(record.Time),
        "",
        "ARGUMENTS",
    }

    for index, argument in ipairs(record.Arguments or {}) do
        table.insert(lines, string.format(
            "[%d] %s = %s",
            index,
            tostring(argument.Type),
            tostring(argument.Value)
        ))

        for _, child in ipairs(argument.Children or {}) do
            table.insert(lines, "    " .. tostring(child.Key)
                .. " : " .. tostring(child.Data.Type)
                .. " = " .. tostring(child.Data.Value))
        end
    end

    detailText.Text = table.concat(lines, "\n")
    codeBox.Text = ""
end

local function renderCalls()
    clearRows()

    for _, record in ipairs(history) do
        local path = record.Path or record.Name or ""
        if not isBlacklisted(path) and matchesSearch(path) then
            local label = string.format(
                "%s  |  %s  |  %s",
                tostring(record.Time),
                tostring(record.Method),
                tostring(record.Name)
            )
            addRow(label, function()
                showRecord(record)
            end)
        end
    end
end

local function renderExplorer()
    clearRows()

    local found = {}
    for _, instance in ipairs(game:GetDescendants()) do
        if instance:IsA("RemoteEvent") or instance:IsA("RemoteFunction") then
            table.insert(found, instance)
        end
    end

    table.sort(found, function(a, b)
        return a:GetFullName() < b:GetFullName()
    end)

    for _, remote in ipairs(found) do
        local path = remote:GetFullName()
        if matchesSearch(path) then
            local blocked = isBlacklisted(path)
            local prefix = blocked and "[HIDDEN] " or ""
            local label = prefix .. remote.ClassName .. " | " .. remote.Name

            addRow(label, function()
                blacklist[path] = not blacklist[path]
                renderExplorer()
            end, blocked and Color3.fromRGB(75, 38, 42) or COLORS.Row)
        end
    end
end

local function render()
    if currentTab == "CALLS" then
        renderCalls()
    else
        renderExplorer()
    end
end

callsTab.MouseButton1Click:Connect(function()
    currentTab = "CALLS"
    callsTab.BackgroundColor3 = COLORS.Blue
    explorerTab.BackgroundColor3 = COLORS.Row
    render()
end)

explorerTab.MouseButton1Click:Connect(function()
    currentTab = "EXPLORER"
    explorerTab.BackgroundColor3 = COLORS.Blue
    callsTab.BackgroundColor3 = COLORS.Row
    render()
end)

search:GetPropertyChangedSignal("Text"):Connect(function()
    searchQuery = search.Text
    render()
end)

clearButton.MouseButton1Click:Connect(function()
    table.clear(history)
    selectedRecord = nil
    detailHeading.Text = "SELECT A CALL"
    detailText.Text = "History cleared."
    codeBox.Text = ""
    render()
end)

generateButton.MouseButton1Click:Connect(function()
    codeBox.Text = generateSource(selectedRecord)
end)

blacklistButton.MouseButton1Click:Connect(function()
    if not selectedRecord then
        return
    end

    local path = selectedRecord.Path
    blacklist[path] = not blacklist[path]
    render()
end)

logRemote.OnClientEvent:Connect(function(record)
    if type(record) ~= "table" then
        return
    end

    table.insert(history, 1, record)
    if #history > MAX_HISTORY then
        table.remove(history)
    end

    if currentTab == "CALLS" then
        render()
    end
end)

game.DescendantAdded:Connect(function(instance)
    if currentTab == "EXPLORER"
        and (instance:IsA("RemoteEvent") or instance:IsA("RemoteFunction")) then
        render()
    end
end)

render()
print("[Remotes+] Client interface loaded")
