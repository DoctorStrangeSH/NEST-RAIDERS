local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerDataService = require(ServerScriptService.Server.Services.PlayerDataService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)
local EconomyService = require(ServerScriptService.Server.Services.EconomyService)
local CompanionService = require(ServerScriptService.Server.Services.CompanionService)
local CompanionCatalog = require(ReplicatedStorage.Shared.Config.CompanionCatalog)

local MeteorfallService = {}
local WARNING_SECONDS = 20
local IMPACT_INTERVAL = 1.8
local SCAVENGE_SECONDS = 120
local EVENT_INTERVAL = 300
local FIRST_EVENT_DELAY = 60
local METEOR_COUNT = 5
local METEOR_REWARD = 1
local FOX_REWARD_ID = "MeteorFox"
local CLAIM_LOCKS = {}

local METEOR_POSITIONS = {
    Vector3.new(-27, 21, 2578),
    Vector3.new(27, 21, 2578),
    Vector3.new(-29, 21, 2600),
    Vector3.new(29, 21, 2600),
    Vector3.new(0, 21, 2628),
}

local function getAncientHeights()
    local world = Workspace:FindFirstChild("NestRaidersWorld")
    return world and world:FindFirstChild("AncientHeights")
end

local function setState(phase, seconds, eventId)
    for _, player in ipairs(Players:GetPlayers()) do
        if player:GetAttribute("CurrentBiome") == "AncientHeights" then
            player:SetAttribute("MeteorfallPhase", phase)
            player:SetAttribute("MeteorfallSeconds", math.max(0, math.ceil(seconds)))
            player:SetAttribute("MeteorfallEventId", eventId or "")
        else
            player:SetAttribute("MeteorfallPhase", "IDLE")
            player:SetAttribute("MeteorfallSeconds", 0)
            player:SetAttribute("MeteorfallEventId", "")
        end
    end
end

local function anyPlayerInAncientHeights()
    for _, player in ipairs(Players:GetPlayers()) do
        if player:GetAttribute("CurrentBiome") == "AncientHeights" then return true end
    end
    return false
end

local function grantMeteorFox(player, profile, eventId)
    local definition = CompanionCatalog[FOX_REWARD_ID]
    if not definition then error("Missing MeteorFox companion definition") end
    profile.Companions = type(profile.Companions) == "table" and profile.Companions or {}
    profile.ActiveCompanions = type(profile.ActiveCompanions) == "table" and profile.ActiveCompanions or {}
    profile.DiscoveredSpecies = type(profile.DiscoveredSpecies) == "table" and profile.DiscoveredSpecies or {}
    profile.DiscoveredBiomes = type(profile.DiscoveredBiomes) == "table" and profile.DiscoveredBiomes or {}

    local owned
    for _, companion in ipairs(profile.Companions) do
        if companion.Id == FOX_REWARD_ID then
            owned = companion
            break
        end
    end
    if not owned then
        owned = {
            InstanceId = HttpService:GenerateGUID(false),
            Id = definition.Id,
            Name = definition.Name,
            Rarity = definition.Rarity,
            Income = definition.Income,
            Level = 1,
            GrowthXP = 0,
            Stars = 1,
            GeneticTrait = { Id = "Natural", Name = "Естественный", Rarity = "Обычный", IncomeBonus = 0 },
            HatchedAt = os.time(),
            Origin = "Meteorfall",
            OriginBiome = "AncientHeights",
        }
        table.insert(profile.Companions, owned)
    end
    profile.DiscoveredSpecies[FOX_REWARD_ID] = true
    profile.DiscoveredBiomes[FOX_REWARD_ID] = "Метеоритный дождь · Древние высоты"
    if not table.find(profile.ActiveCompanions, owned.InstanceId) and #profile.ActiveCompanions < 3 then
        table.insert(profile.ActiveCompanions, owned.InstanceId)
    end
    player:SetAttribute("CompanionCount", #profile.Companions)
    player:SetAttribute("ActiveCompanionCount", #profile.ActiveCompanions)
    local ok, err = pcall(function() CompanionService:RefreshPlayer(player) end)
    if not ok then
        warn("[NEST RAIDERS] Meteor Fox was saved but follower refresh failed: " .. tostring(err))
    end
end

local function makeMeteor(parent, index, eventId)
    local position = METEOR_POSITIONS[index]
    local marker = Instance.new("Part")
    marker.Name = "MeteorfallImpactMarker_" .. index
    marker.Shape = Enum.PartType.Cylinder
    marker.Size = Vector3.new(0.2, 12, 12)
    marker.CFrame = CFrame.new(position.X, 19.05, position.Z) * CFrame.Angles(0, 0, math.rad(90))
    marker.Anchored = true
    marker.CanCollide = false
    marker.CanTouch = false
    marker.CanQuery = false
    marker.Material = Enum.Material.Neon
    marker.Color = Color3.fromRGB(255, 173, 102)
    marker.Transparency = 0.35
    marker.Parent = parent

    local meteor = Instance.new("Part")
    meteor.Name = "MeteorfallRock_" .. index
    meteor.Shape = Enum.PartType.Ball
    meteor.Size = Vector3.new(5.2, 5.2, 5.2)
    meteor.Position = Vector3.new(position.X, 95, position.Z)
    meteor.Anchored = true
    meteor.CanCollide = false
    meteor.CanTouch = false
    meteor.CanQuery = false
    meteor.Material = Enum.Material.Neon
    meteor.Color = Color3.fromRGB(255, 153, 89)
    meteor:SetAttribute("MeteorfallEventId", eventId)
    meteor.Parent = parent
    local light = Instance.new("PointLight")
    light.Color = meteor.Color
    light.Range = 22
    light.Brightness = 2.4
    light.Parent = meteor
    local attachment = Instance.new("Attachment")
    attachment.Parent = meteor
    local trail = Instance.new("ParticleEmitter")
    trail.Name = "MeteorTrail"
    trail.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    trail.Rate = 34
    trail.Lifetime = NumberRange.new(0.2, 0.45)
    trail.Speed = NumberRange.new(1, 3)
    trail.SpreadAngle = Vector2.new(25, 25)
    trail.LightEmission = 1
    trail.Parent = attachment

    local start = os.clock()
    while os.clock() - start < 1.15 do
        local alpha = math.clamp((os.clock() - start) / 1.15, 0, 1)
        meteor.Position = Vector3.new(position.X, 95 + (position.Y - 95) * alpha, position.Z)
        task.wait(0.04)
    end
    meteor:Destroy()
    marker:Destroy()

    local impact = Instance.new("Part")
    impact.Name = "MeteorfallImpactFlash_" .. index
    impact.Shape = Enum.PartType.Ball
    impact.Size = Vector3.new(2, 2, 2)
    impact.Position = position
    impact.Anchored = true
    impact.CanCollide = false
    impact.CanTouch = false
    impact.CanQuery = false
    impact.Material = Enum.Material.Neon
    impact.Color = Color3.fromRGB(255, 205, 126)
    impact.Parent = parent
    local impactLight = Instance.new("PointLight")
    impactLight.Color = impact.Color
    impactLight.Range = 18
    impactLight.Brightness = 3
    impactLight.Parent = impact
    task.delay(0.7, function() if impact.Parent then impact:Destroy() end end)

    local shard = Instance.new("Part")
    shard.Name = "MeteorShard_" .. index
    shard.Shape = Enum.PartType.Ball
    shard.Size = Vector3.new(2.7, 3.1, 2.7)
    shard.Position = position + Vector3.new(0, 1.7, 0)
    shard.Anchored = true
    shard.CanCollide = false
    shard.CanTouch = false
    shard.CanQuery = false
    shard.Material = Enum.Material.Neon
    shard.Color = Color3.fromRGB(255, 196, 128)
    shard:SetAttribute("MeteorfallEventId", eventId)
    shard:SetAttribute("MeteorfallNodeIndex", index)
    shard.Parent = parent
    local shardLight = Instance.new("PointLight")
    shardLight.Color = shard.Color
    shardLight.Range = 13
    shardLight.Brightness = 1.5
    shardLight.Parent = shard
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "CollectMeteorShardPrompt"
    prompt.ActionText = "Собрать"
    prompt.ObjectText = "Осколок метеорита"
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0.45
    prompt.MaxActivationDistance = 10
    prompt.RequiresLineOfSight = false
    prompt.Parent = shard

    prompt.Triggered:Connect(function(player)
        if CLAIM_LOCKS[player] then return end
        CLAIM_LOCKS[player] = true
        local ok, err = pcall(function()
            if not player.Parent or player:GetAttribute("CurrentBiome") ~= "AncientHeights" then return end
            if player:GetAttribute("MeteorfallEventId") ~= eventId
                or player:GetAttribute("MeteorfallPhase") ~= "SCAVENGE" then return end
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            if not root or not humanoid or humanoid.Health <= 0
                or (root.Position - shard.Position).Magnitude > prompt.MaxActivationDistance + 2 then return end
            local canEnter = ProgressionService:CanEnterZone(player, "AncientHeights")
            if not canEnter then return end
            local profile = PlayerDataService:GetProfile(player)
            if not profile then
                player:SetAttribute("LastNotice", "Сохранение ещё загружается. Попробуй позже.")
                return
            end

            profile.Materials = type(profile.Materials) == "table" and profile.Materials or {}
            local materials = profile.Materials
            if materials.LastMeteorfallClaimEventId ~= eventId then
                materials.LastMeteorfallClaimEventId = eventId
                materials.MeteorfallClaimedNodes = {}
            end
            materials.MeteorfallClaimedNodes = type(materials.MeteorfallClaimedNodes) == "table"
                and materials.MeteorfallClaimedNodes or {}
            local nodeKey = tostring(index)
            if materials.MeteorfallClaimedNodes[nodeKey] == true then
                player:SetAttribute("LastNotice", "Этот метеоритный осколок уже собран тобой.")
                return
            end

            materials.MeteorfallClaimedNodes[nodeKey] = true
            materials.MeteorShard = math.max(0, math.floor(tonumber(materials.MeteorShard) or 0)) + METEOR_REWARD
            player:SetAttribute("MeteorShards", materials.MeteorShard)
            local collected = 0
            for _, claimed in pairs(materials.MeteorfallClaimedNodes) do
                if claimed == true then collected += 1 end
            end
            player:SetAttribute("MeteorfallCollected", math.clamp(collected, 0, METEOR_COUNT))
            if collected >= METEOR_COUNT and materials.MeteorfallCompletedEventId ~= eventId then
                materials.MeteorfallCompletedEventId = eventId
                grantMeteorFox(player, profile, eventId)
                EconomyService:GrantCoins(player, 900, "Метеоритный дождь")
                local _, awardedXP, researchBonus, extraXP = ProgressionService:AddXP(player, 450)
                player:SetAttribute("LastNotice", "Метеоритный дождь завершён! Получен легендарный Метеорный лис · +900 монет · "
                    .. ProgressionService:FormatXPReward(awardedXP, researchBonus, extraXP) .. ".")
            else
                player:SetAttribute("LastNotice", "Осколок метеорита собран! " .. collected .. " / " .. METEOR_COUNT)
            end
        end)
        CLAIM_LOCKS[player] = nil
        if not ok then
            warn("[NEST RAIDERS] Meteor shard collection failed: " .. tostring(err))
            if player.Parent then player:SetAttribute("LastNotice", "Осколок не откликнулся. Попробуй ещё раз.") end
        end
    end)
end

function MeteorfallService:Init()
    self._running = false
    self._eventCounter = 0
    self._lastEventAt = nil
    Players.PlayerAdded:Connect(function(player)
        player:SetAttribute("MeteorfallPhase", "IDLE")
        player:SetAttribute("MeteorfallSeconds", 0)
        player:SetAttribute("MeteorfallEventId", "")
        player:SetAttribute("MeteorfallCollected", 0)
    end)
    Players.PlayerRemoving:Connect(function(player)
        CLAIM_LOCKS[player] = nil
    end)
    for _, player in ipairs(Players:GetPlayers()) do
        player:SetAttribute("MeteorfallPhase", "IDLE")
        player:SetAttribute("MeteorfallSeconds", 0)
        player:SetAttribute("MeteorfallEventId", "")
        player:SetAttribute("MeteorfallCollected", 0)
    end
end

function MeteorfallService:_runEvent()
    local ancient = getAncientHeights()
    if not ancient then return end
    self._eventCounter += 1
    local eventId = game.JobId .. "_meteor_" .. tostring(os.time()) .. "_" .. tostring(self._eventCounter)
    local eventFolder = ancient:FindFirstChild("LiveMeteorfall")
    if not eventFolder then
        eventFolder = Instance.new("Folder")
        eventFolder.Name = "LiveMeteorfall"
        eventFolder.Parent = ancient
    end
    eventFolder:ClearAllChildren()

    for remaining = WARNING_SECONDS, 1, -1 do
        setState("WARNING", remaining, eventId)
        task.wait(1)
    end

    setState("IMPACT", METEOR_COUNT * IMPACT_INTERVAL, eventId)
    for index = 1, METEOR_COUNT do
        if not eventFolder.Parent then return end
        makeMeteor(eventFolder, index, eventId)
        task.wait(IMPACT_INTERVAL)
    end

    setState("SCAVENGE", SCAVENGE_SECONDS, eventId)
    for remaining = SCAVENGE_SECONDS, 1, -1 do
        setState("SCAVENGE", remaining, eventId)
        task.wait(1)
    end
    if eventFolder.Parent then eventFolder:Destroy() end
    setState("IDLE", 0, "")
end

function MeteorfallService:Start()
    if self._running then return end
    self._running = true
    task.spawn(function()
        while self._running do
            if anyPlayerInAncientHeights() then
                if not self._lastEventAt then
                    self._lastEventAt = os.clock() + FIRST_EVENT_DELAY - EVENT_INTERVAL
                end
                if os.clock() - self._lastEventAt >= EVENT_INTERVAL then
                    self._lastEventAt = os.clock()
                    local ok, err = pcall(function() self:_runEvent() end)
                    if not ok then
                        warn("[NEST RAIDERS] Meteorfall event failed: " .. tostring(err))
                        setState("IDLE", 0, "")
                    end
                else
                    local remaining = EVENT_INTERVAL - (os.clock() - self._lastEventAt)
                    setState("IDLE", remaining, "")
                    task.wait(1)
                end
            else
                self._lastEventAt = nil
                setState("IDLE", 0, "")
                task.wait(2)
            end
        end
    end)
end

return MeteorfallService
