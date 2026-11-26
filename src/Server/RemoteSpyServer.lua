-- Remotes+ server logger
-- Place as a ModuleScript in ServerScriptService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Spy = {}

-- Replace with your own Roblox UserId(s).
local AUTHORIZED_USER_IDS = {
    [123456789] = true,
}

local MAX_STRING_LENGTH = 300
local MAX_TABLE_ENTRIES = 20
local MAX_DEPTH = 3

local folder = ReplicatedStorage:FindFirstChild("RemoteSpy")
if not folder then
    folder = Instance.new("Folder")
    folder.Name = "RemoteSpy"
    folder.Parent = ReplicatedStorage
end

local logRemote = folder:FindFirstChild("LogUpdate")
if not logRemote then
    logRemote = Instance.new("RemoteEvent")
    logRemote.Name = "LogUpdate"
    logRemote.Parent = folder
end

local started = false
local monitoredEvents = setmetatable({}, { __mode = "k" })
local wrappedFunctions = setmetatable({}, { __mode = "k" })

local function isAuthorized(player)
    return player ~= nil and AUTHORIZED_USER_IDS[player.UserId] == true
end

local function truncate(value)
    value = tostring(value)
    if #value > MAX_STRING_LENGTH then
        return string.sub(value, 1, MAX_STRING_LENGTH) .. "..."
    end
    return value
end

local function describe(value, depth, seen)
    depth = depth or 0
    seen = seen or {}

    local valueType = typeof(value)
    local result = {
        Type = valueType,
        Value = truncate(value),
        Code = nil,
    }

    if value == nil then
        result.Value = "nil"
        result.Code = "nil"
    elseif valueType == "string" then
        result.Value = truncate(value)
        result.Code = string.format("%q", value)
    elseif valueType == "number" or valueType == "boolean" then
        result.Code = tostring(value)
    elseif valueType == "Instance" then
        result.Value = value:GetFullName()
        result.Code = nil
    elseif valueType == "Vector3" then
        result.Code = string.format(
            "Vector3.new(%s, %s, %s)", value.X, value.Y, value.Z
        )
    elseif valueType == "Vector2" then
        result.Code = string.format(
            "Vector2.new(%s, %s)", value.X, value.Y
        )
    elseif valueType == "Color3" then
        result.Code = string.format(
            "Color3.fromRGB(%d, %d, %d)",
            math.floor(value.R * 255 + 0.5),
            math.floor(value.G * 255 + 0.5),
            math.floor(value.B * 255 + 0.5)
        )
    elseif valueType == "CFrame" then
        local components = { value:GetComponents() }
        local formatted = {}
        for index, component in ipairs(components) do
            formatted[index] = tostring(component)
        end
        result.Code = "CFrame.new(" .. table.concat(formatted, ", ") .. ")"
    elseif valueType == "table" then
        result.Value = "{ table }"
        if depth >= MAX_DEPTH then
            result.Value = "{ table (depth limit) }"
            return result
        end
        if seen[value] then
            result.Value = "{ table (cycle) }"
            return result
        end

        seen[value] = true
        result.Children = {}
        local count = 0

        for key, item in pairs(value) do
            count += 1
            if count > MAX_TABLE_ENTRIES then
                table.insert(result.Children, {
                    Key = "...",
                    Data = { Type = "string", Value = "More entries omitted" },
                })
                break
            end

            table.insert(result.Children, {
                Key = truncate(key),
                Data = describe(item, depth + 1, seen),
            })
        end

        seen[value] = nil
    else
        result.Code = nil
    end

    return result
end

local function packArguments(...)
    local packed = table.pack(...)
    local arguments = {}

    for index = 1, packed.n do
        arguments[index] = describe(packed[index])
    end

    return arguments
end

local function publish(remote, method, player, ...)
    if not remote or not remote.Parent then
        return
    end

    local record = {
        Name = remote.Name,
        Path = remote:GetFullName(),
        Class = remote.ClassName,
        Method = method,
        Player = player and player.Name or "Unknown",
        UserId = player and player.UserId or 0,
        Arguments = packArguments(...),
        Time = os.date("!%H:%M:%S") .. " UTC",
        Timestamp = os.time(),
    }

    for _, viewer in ipairs(Players:GetPlayers()) do
        if isAuthorized(viewer) then
            logRemote:FireClient(viewer, record)
        end
    end
end

local function isInternalRemote(remote)
    return remote:IsDescendantOf(folder)
end

local function monitorEvent(remote)
    if not remote:IsA("RemoteEvent") then
        return
    end
    if isInternalRemote(remote) or monitoredEvents[remote] then
        return
    end

    monitoredEvents[remote] = true

    remote.OnServerEvent:Connect(function(player, ...)
        publish(remote, "FireServer", player, ...)
    end)
end

function Spy.WrapFunction(remote)
    assert(typeof(remote) == "Instance", "WrapFunction expects an Instance")
    assert(remote:IsA("RemoteFunction"), "WrapFunction expects a RemoteFunction")

    if wrappedFunctions[remote] then
        return false, "Already wrapped"
    end

    local original = remote.OnServerInvoke
    if type(original) ~= "function" then
        return false, "Assign OnServerInvoke before calling WrapFunction"
    end

    wrappedFunctions[remote] = original

    remote.OnServerInvoke = function(player, ...)
        publish(remote, "InvokeServer", player, ...)

        -- Preserve multiple return values and propagate handler errors.
        return original(player, ...)
    end

    return true
end

function Spy.Start()
    if started then
        return
    end
    started = true

    for _, object in ipairs(game:GetDescendants()) do
        monitorEvent(object)
    end

    game.DescendantAdded:Connect(monitorEvent)

    print("[Remotes+] Server monitoring started")
end

function Spy.IsAuthorized(player)
    return isAuthorized(player)
end

return Spy
