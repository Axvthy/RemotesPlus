-- Remotes+ bootstrap
-- Place as a Script in ServerScriptService.

local ServerScriptService = game:GetService("ServerScriptService")
local Spy = require(ServerScriptService:WaitForChild("RemoteSpyServer"))

Spy.Start()

print("[Remotes+] Ready. Configure AUTHORIZED_USER_IDS in RemoteSpyServer.")
