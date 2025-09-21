-- ubi Developer exe - Follow v6 (Natural & Sticky follow, anti-stuck, respawn-safe)
-- by ChatGPT for Ubi
-- Paste ke executor (Delta/Synapse). Gunakan di private server untuk reliabilitas terbaik.

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")

-- safety remove old gui
if game:GetService("CoreGui"):FindFirstChild("ubi_Developer_exe") then
    game:GetService("CoreGui").ubi_Developer_exe:Destroy()
end

-- Basic UI (compact)
local screenGui = Instance.new("ScreenGui", game:GetService("CoreGui"))
screenGui.Name = "ubi_Developer_exe"

local main = Instance.new("Frame", screenGui)
main.Size = UDim2.new(0, 340, 0, 420)
main.Position = UDim2.new(0.5, -170, 0.5, -210)
main.BackgroundColor3 = Color3.fromRGB(30,30,30)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true

local header = Instance.new("Frame", main)
header.Size = UDim2.new(1,0,0,36)
header.BackgroundColor3 = Color3.fromHSV(0.55,0.9,0.9)
header.BorderSizePixel = 0

local title = Instance.new("TextLabel", header)
title.Size = UDim2.new(1, -40, 1, 0)
title.Position = UDim2.new(0,8,0,0)
title.BackgroundTransparency = 1
title.Text = "ubi Developer exe - Follow v6"
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.TextColor3 = Color3.fromRGB(255,255,255)
title.TextXAlignment = Enum.TextXAlignment.Left

local minBtn = Instance.new("TextButton", header)
minBtn.Size = UDim2.new(0,30,0,28)
minBtn.Position = UDim2.new(1, -36, 0.5, -14)
minBtn.Text = "-"
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 18
minBtn.BackgroundColor3 = Color3.fromRGB(200,50,50)
minBtn.TextColor3 = Color3.fromRGB(255,255,255)

-- rainbow header loop (subtle)
task.spawn(function()
    local h = 0
    while header.Parent do
        header.BackgroundColor3 = Color3.fromHSV((h%360)/360, 0.8, 0.95)
        h = h + 1
        task.wait(0.04)
    end
end)

local scroll = Instance.new("ScrollingFrame", main)
scroll.Size = UDim2.new(1, -12, 1, -96)
scroll.Position = UDim2.new(0,6,0,44)
scroll.CanvasSize = UDim2.new(0,0,0,0)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness = 6

local uiList = Instance.new("UIListLayout", scroll)
uiList.SortOrder = Enum.SortOrder.LayoutOrder
uiList.Padding = UDim.new(0,6)

-- footer controls
local modeBtn = Instance.new("TextButton", main)
modeBtn.Size = UDim2.new(0,140,0,30)
modeBtn.Position = UDim2.new(0.5, -70, 1, -40)
modeBtn.Text = "Mode: Natural"
modeBtn.Font = Enum.Font.GothamBold
modeBtn.TextSize = 14
modeBtn.BackgroundColor3 = Color3.fromRGB(90,150,255)
modeBtn.TextColor3 = Color3.fromRGB(255,255,255)

local notify = Instance.new("TextLabel", main)
notify.Size = UDim2.new(1, -12, 0, 24)
notify.Position = UDim2.new(0,6,1,-68)
notify.BackgroundTransparency = 1
notify.Text = ""
notify.TextColor3 = Color3.fromRGB(200,255,200)
notify.Font = Enum.Font.Gotham
notify.TextSize = 13

-- minimize logic
local minimized = false
minBtn.MouseButton1Click:Connect(function()
    minimized = not minimized
    if minimized then
        scroll.Visible = false
        main.Size = UDim2.new(0,340,0,36)
        minBtn.Text = "+"
    else
        scroll.Visible = true
        main.Size = UDim2.new(0,340,0,420)
        minBtn.Text = "-"
    end
end)

-- follow system state
local followState = {
    target = nil,        -- Player object
    enabled = false,     -- currently following?
    mode = "Natural",    -- "Natural" or "Sticky"
    followDistance = 2,  -- desired offset from target
    updateRate = 0.12,   -- main loop tick (seconds)
    lastMoveTick = 0,
    stuckCounter = 0
}

-- utilities
local function setNotify(txt, color)
    if notify then
        notify.Text = tostring(txt or "")
        if color then notify.TextColor3 = color end
        task.delay(3, function()
            if notify then notify.Text = "" end
        end)
    end
end

local function getHRP(character)
    if not character then return nil end
    return character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
end

local function isAlive(character)
    if not character then return false end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health > 0 then return true end
    return false
end

-- Pathfinding follow (Natural)
local function followNaturalLoop(myChar, targetChar)
    local humanoid = myChar:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end
    local startHRP = getHRP(myChar)
    if not startHRP then return end

    -- Create path each time target moves significantly, or when path ended
    local currentPath = nil
    local nextWaypointIndex = 1
    local lastTargetPos = nil
    local pathBuildCooldown = 0.5

    while followState.enabled and followState.target == targetChar.Parent do
        if not isAlive(myChar) then
            setNotify("Kamu mati — follow dihentikan", Color3.fromRGB(255,150,150))
            followState.enabled = false
            break
        end
        if not targetChar or not targetChar.Parent then
            -- wait for respawn
            task.wait(0.2)
            followState.stuckCounter = 0
            currentPath = nil
            lastTargetPos = nil
            task.wait(0.3)
        else
            local targetHRP = getHRP(targetChar)
            if not targetHRP then
                task.wait(0.2)
            else
                local targetPos = targetHRP.Position
                local myPos = startHRP.Position
                -- rebuild path if target moved far or no currentPath
                if not currentPath or (lastTargetPos and (lastTargetPos - targetPos).Magnitude > 6) or (not lastTargetPos) then
                    -- request path
                    local success, path = pcall(function()
                        local p = PathfindingService:CreatePath({
                            AgentRadius = 2,
                            AgentHeight = 5,
                            AgentCanJump = true,
                            AgentCanClimb = false,
                        })
                        p:ComputeAsync(myPos, targetPos)
                        return p
                    end)
                    if success and path and path.Status == Enum.PathStatus.Success then
                        currentPath = path
                        nextWaypointIndex = 1
                    else
                        -- failed path: clear and fallback
                        currentPath = nil
                    end
                    lastTargetPos = targetPos
                end

                -- if path valid, follow waypoints
                if currentPath and currentPath.Status == Enum.PathStatus.Success then
                    local waypoints = currentPath:GetWaypoints()
                    if nextWaypointIndex <= #waypoints then
                        local wp = waypoints[nextWaypointIndex]
                        -- if waypoint requires jump, set humanoid.Jump = true ONCE
                        if wp.Action == Enum.PathWaypointAction.Jump then
                            humanoid.Jump = true
                        end
                        -- MoveTo waypoint position offset to keep distance
                        local desired = wp.Position - (targetHRP.CFrame.LookVector * followState.followDistance)
                        local ok, err = pcall(function()
                            humanoid:MoveTo(desired)
                        end)
                        -- wait until reached or timeout
                        local start = tick()
                        while tick() - start < 2 and (startHRP.Position - wp.Position).Magnitude > 4 do
                            if not followState.enabled or followState.target ~= targetChar.Parent then break end
                            task.wait(0.12)
                        end
                        nextWaypointIndex = nextWaypointIndex + 1
                    else
                        -- path finished, small sleep then rebuild
                        task.wait(0.12)
                        currentPath = nil
                    end
                else
                    -- path not available: try MoveTo directly toward target (short), else Sticky fallback
                    local desired = targetHRP.Position - (targetHRP.CFrame.LookVector * followState.followDistance)
                    local ok, err = pcall(function() humanoid:MoveTo(desired) end)
                    local start = tick()
                    while tick() - start < 1.5 and (startHRP.Position - desired).Magnitude > 4 do
                        if not followState.enabled or followState.target ~= targetChar.Parent then break end
                        task.wait(0.12)
                    end
                    -- if still far and repeated failures, fallback to sticky
                    if (startHRP.Position - desired).Magnitude > 6 then
                        followState.stuckCounter = followState.stuckCounter + 1
                        if followState.stuckCounter >= 4 then
                            -- force sticky teleport near target once to escape stuck
                            local safePos = targetHRP.Position + Vector3.new(0, 3, 0)
                            pcall(function() startHRP.CFrame = CFrame.new(safePos) end)
                            followState.stuckCounter = 0
                        end
                    else
                        followState.stuckCounter = 0
                    end
                end
            end
        end
        task.wait(followState.updateRate)
    end
end

-- Sticky follow: smooth lerp CFrame close to target (keeps natural by lerping)
local function followStickyLoop(myChar, targetChar)
    local hrp = getHRP(myChar)
    if not hrp then return end
    while followState.enabled and followState.target == targetChar.Parent do
        if not isAlive(myChar) then
            setNotify("Kamu mati — follow dihentikan", Color3.fromRGB(255,150,150))
            followState.enabled = false
            break
        end
        if not targetChar or not targetChar.Parent then
            task.wait(0.2)
        else
            local targetHRP = getHRP(targetChar)
            if targetHRP then
                -- desired CFrame slightly behind target to avoid overlap
                local desiredCFrame = targetHRP.CFrame * CFrame.new(-followState.followDistance - 0.5, 0, 0)
                -- lerp factor controls smoothness (0..1), lower = smoother but more lag
                local lerpFactor = 0.35
                -- compute new CFrame by linear interpolation of positions, keep orientation of target
                local newPos = hrp.CFrame.Position:Lerp(desiredCFrame.Position, lerpFactor)
                local newCFrame = CFrame.new(newPos, desiredCFrame.Position + targetHRP.CFrame.LookVector)
                -- set CFrame directly but smoothly (small steps)
                pcall(function() hrp.CFrame = newCFrame end)
            end
        end
        task.wait(followState.updateRate)
    end
end

-- high level starter for following a player
local function startFollowing(player)
    if followState.enabled and followState.target == player then
        setNotify("Sudah mengikuti "..player.Name)
        return
    end
    followState.target = player
    followState.enabled = true
    followState.stuckCounter = 0
    setNotify("Mulai follow "..player.DisplayName.." (@"..player.Name..")", Color3.fromRGB(150,255,150))

    -- wait for characters present
    local myChar = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
    local targetChar = player.Character or player.CharacterAdded:Wait()

    -- spawn proper loop based on mode
    if followState.mode == "Natural" then
        task.spawn(function() followNaturalLoop(myChar, targetChar) end)
    else
        task.spawn(function() followStickyLoop(myChar, targetChar) end)
    end
end

local function stopFollowing()
    if followState.enabled then
        followState.enabled = false
        followState.target = nil
        followState.stuckCounter = 0
        setNotify("Follow dihentikan", Color3.fromRGB(255,200,100))
    end
end

-- Build player cards with Follow button
local function makePlayerCard(p)
    local card = Instance.new("Frame", scroll)
    card.Size = UDim2.new(1, -12, 0, 64)
    card.BackgroundColor3 = Color3.fromRGB(40,40,40)
    card.BorderSizePixel = 0

    local avatar = Instance.new("ImageLabel", card)
    avatar.Size = UDim2.new(0,54,0,54)
    avatar.Position = UDim2.new(0,6,0.5,-27)
    avatar.BackgroundTransparency = 1
    avatar.Image = "rbxthumb://type=AvatarHeadShot&id="..p.UserId.."&w=150&h=150"

    local nameLabel = Instance.new("TextLabel", card)
    nameLabel.Size = UDim2.new(1, -140, 0, 28)
    nameLabel.Position = UDim2.new(0,70,0,6)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = p.DisplayName
    nameLabel.TextColor3 = Color3.fromRGB(240,240,240)
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 16
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left

    local userLabel = Instance.new("TextLabel", card)
    userLabel.Size = UDim2.new(1, -140, 0, 20)
    userLabel.Position = UDim2.new(0,70,0,32)
    userLabel.BackgroundTransparency = 1
    userLabel.Text = "@"..p.Name
    userLabel.TextColor3 = Color3.fromRGB(170,170,170)
    userLabel.Font = Enum.Font.Gotham
    userLabel.TextSize = 13
    userLabel.TextXAlignment = Enum.TextXAlignment.Left

    local tpBtn = Instance.new("TextButton", card)
    tpBtn.Size = UDim2.new(0,62,0,28)
    tpBtn.Position = UDim2.new(1,-72,0.5,-14)
    tpBtn.Text = "TP"
    tpBtn.Font = Enum.Font.GothamBold
    tpBtn.TextSize = 14
    tpBtn.BackgroundColor3 = Color3.fromRGB(70,140,255)
    tpBtn.TextColor3 = Color3.fromRGB(255,255,255)

    local followBtn = Instance.new("TextButton", card)
    followBtn.Size = UDim2.new(0,40,0,28)
    followBtn.Position = UDim2.new(1,-110,0.5,-14)
    followBtn.Text = "▶"
    followBtn.Font = Enum.Font.GothamBold
    followBtn.TextSize = 14
    followBtn.BackgroundColor3 = Color3.fromRGB(80,200,120)
    followBtn.TextColor3 = Color3.fromRGB(20,20,20)

    tpBtn.MouseButton1Click:Connect(function()
        -- simple instant teleport to target HRP (safe short offset)
        local myChar = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        local hrp = getHRP(myChar)
        local targetChar = p.Character or p.CharacterAdded:Wait()
        local thrp = getHRP(targetChar)
        if hrp and thrp then
            pcall(function() hrp.CFrame = thrp.CFrame * CFrame.new(-followState.followDistance, 0, 0) end)
            setNotify("Teleport ke "..p.DisplayName)
        else
            setNotify("Teleport gagal: HRP tidak ditemukan", Color3.fromRGB(255,150,150))
        end
    end)

    followBtn.MouseButton1Click:Connect(function()
        if followState.enabled and followState.target == p then
            stopFollowing()
            followBtn.Text = "▶"
            followBtn.BackgroundColor3 = Color3.fromRGB(80,200,120)
        else
            startFollowing(p)
            -- Update all follow buttons UI: naive approach — recreate list to refresh buttons text/colors
            rebuildList()
        end
    end)
end

-- rebuild list helper (also marks current following target)
function rebuildList(filter)
    for _,c in ipairs(scroll:GetChildren()) do
        if not c:IsA("UIListLayout") then pcall(function() c:Destroy() end) end
    end
    for _,p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            makePlayerCard(p)
        end
    end
    scroll.CanvasSize = UDim2.new(0,0,0, uiList.AbsoluteContentSize.Y + 12)
end

Players.PlayerAdded:Connect(function() rebuildList() end)
Players.PlayerRemoving:Connect(function() rebuildList() end)
uiList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    scroll.CanvasSize = UDim2.new(0,0,0, uiList.AbsoluteContentSize.Y + 12)
end)

-- mode toggle
modeBtn.MouseButton1Click:Connect(function()
    if followState.mode == "Natural" then
        followState.mode = "Sticky"
        modeBtn.Text = "Mode: Sticky"
    else
        followState.mode = "Natural"
        modeBtn.Text = "Mode: Natural"
    end
    setNotify("Mode diubah ke "..followState.mode)
end)

-- initial build
rebuildList()

-- hotkey: RightAlt to toggle UI
UserInputService.InputBegan:Connect(function(inp, gp)
    if gp then return end
    if inp.KeyCode == Enum.KeyCode.RightAlt then
        main.Visible = not main.Visible
    end
end)

setNotify("Follow system siap — gunakan di private server untuk hasil maksimal", Color3.fromRGB(200,255,200))
print("[ubi Developer exe] Follow v6 loaded")
