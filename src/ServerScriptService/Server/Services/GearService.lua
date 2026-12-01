local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local PlayerDataService = require(ServerScriptService.Server.Services.PlayerDataService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)
local GearCatalog = require(ReplicatedStorage.Shared.Config.GearCatalog)

local GearService = {}
GearService._lastRequest = {}
local REQUEST_COOLDOWN = 0.2
local MAX_GEAR_ITEMS = 32
local MAX_GEAR_LEVEL = 5
local GEAR_UPGRADE_RATE = 0.12
local UPGRADE_MATERIAL_BY_SLOT = {
    Weapon = "CrystalShard", Armor = "AshCrystal", Helmet = "Moonpetal", Accessory = "Elderwood",
}
local SLOT_ORDER = { "Weapon", "Armor", "Helmet", "Accessory" }

local SLOT_NAMES = {
    Weapon = "Оружие", Armor = "Броня", Helmet = "Шлем", Accessory = "Аксессуар",
}
local MATERIAL_NAMES = {
    Starshard = "звёздных осколков", CrystalShard = "кристальных осколков",
    AshCrystal = "пепельных кристаллов", Moonpetal = "лунных лепестков",
    Elderwood = "древесной эссенции",
}
local ATTRIBUTE_NAMES = {
    Starshard = "Starshard", CrystalShard = "CrystalShards",
    AshCrystal = "AshCrystals", Moonpetal = "Moonpetal", Elderwood = "Elderwood",
}

local function normalize(profile)
    profile.GearInventory = type(profile.GearInventory) == "table" and profile.GearInventory or {}
    profile.EquippedGear = type(profile.EquippedGear) == "table" and profile.EquippedGear or {}
    local clean, owned, seen = {}, {}, {}
    for _, item in ipairs(profile.GearInventory) do
        if type(item) == "table" and type(item.InstanceId) == "string"
            and #item.InstanceId <= 80 and GearCatalog[item.Id]
            and not seen[item.InstanceId] then
            local definition = GearCatalog[item.Id]
            if item.Slot == nil or item.Slot == definition.Slot then
                item.Slot = definition.Slot
                item.Level = math.clamp(math.floor(tonumber(item.Level) or 1), 1, MAX_GEAR_LEVEL)
                seen[item.InstanceId] = true
                owned[item.InstanceId] = item
                table.insert(clean, item)
            end
        end
    end
    profile.GearInventory = clean
    local equipped = {}
    for _, slot in ipairs(SLOT_ORDER) do
        local instanceId = profile.EquippedGear[slot]
        local item = type(instanceId) == "string" and owned[instanceId] or nil
        if item and item.Slot == slot then equipped[slot] = instanceId end
    end
    profile.EquippedGear = equipped
end

local function getGearMultiplier(item)
    local level = math.clamp(math.floor(tonumber(item.Level) or 1), 1, MAX_GEAR_LEVEL)
    return 1 + (level - 1) * GEAR_UPGRADE_RATE
end

local function getUpgradeCost(item)
    local level = math.clamp(math.floor(tonumber(item.Level) or 1), 1, MAX_GEAR_LEVEL)
    if level >= MAX_GEAR_LEVEL then return nil end
    local materialId = UPGRADE_MATERIAL_BY_SLOT[item.Slot]
    return {
        Coins = 650 * level,
        Starshard = 8 * level,
        MaterialId = materialId,
        MaterialAmount = 3 * level,
        MaterialName = MATERIAL_NAMES[materialId] or materialId,
        NextLevel = level + 1,
    }
end

local function getStats(profile)
    local stats = { DamageBonus = 0, DefenseBonus = 0, MaxHealthBonus = 0, WalkSpeedBonus = 0, SetPieces = 0, SetBonus = false }
    local setIds = {}
    for _, slot in ipairs(SLOT_ORDER) do
        local instanceId = profile.EquippedGear[slot]
        if instanceId then
            for _, item in ipairs(profile.GearInventory) do
                if item.InstanceId == instanceId then
                    local definition = GearCatalog[item.Id]
                    if definition then
                        local multiplier = getGearMultiplier(item)
                        stats.DamageBonus += (definition.DamageBonus or 0) * multiplier
                        stats.DefenseBonus += (definition.DefenseBonus or 0) * multiplier
                        stats.MaxHealthBonus += math.floor((definition.MaxHealthBonus or 0) * multiplier + 0.5)
                        stats.WalkSpeedBonus += (definition.WalkSpeedBonus or 0) * multiplier
                        setIds[definition.SetId] = (setIds[definition.SetId] or 0) + 1
                        stats.SetPieces += 1
                    end
                    break
                end
            end
        end
    end
    if setIds.Voidwalker == 4 then
        stats.SetBonus = true
        stats.DamageBonus += 0.10
        stats.DefenseBonus += 0.10
        stats.MaxHealthBonus += 20
    end
    stats.DamageBonus = math.clamp(stats.DamageBonus, 0, 0.6)
    stats.DefenseBonus = math.clamp(stats.DefenseBonus, 0, 0.5)
    stats.MaxHealthBonus = math.clamp(stats.MaxHealthBonus, 0, 100)
    stats.WalkSpeedBonus = math.clamp(stats.WalkSpeedBonus, 0, 4)
    return stats
end

local function makeSnapshot(profile)
    local equippedItems = {}
    for _, slot in ipairs(SLOT_ORDER) do
        local instanceId = profile.EquippedGear[slot]
        local found
        for _, item in ipairs(profile.GearInventory) do
            if item.InstanceId == instanceId then found = item break end
        end
        local definition = found and GearCatalog[found.Id]
        equippedItems[slot] = definition and {
            InstanceId = found.InstanceId, Id = definition.Id, Name = definition.Name,
            Rarity = definition.Rarity, Slot = slot,
        } or nil
    end
    local items = {}
    for _, item in ipairs(profile.GearInventory) do
        local definition = GearCatalog[item.Id]
        if definition then
            local multiplier = getGearMultiplier(item)
            table.insert(items, {
                InstanceId = item.InstanceId, Id = definition.Id, Name = definition.Name,
                Slot = definition.Slot, SlotName = SLOT_NAMES[definition.Slot],
                Rarity = definition.Rarity, Description = definition.Description,
                DamageBonus = (definition.DamageBonus or 0) * multiplier,
                DefenseBonus = (definition.DefenseBonus or 0) * multiplier,
                MaxHealthBonus = math.floor((definition.MaxHealthBonus or 0) * multiplier + 0.5),
                WalkSpeedBonus = (definition.WalkSpeedBonus or 0) * multiplier,
                Equipped = profile.EquippedGear[definition.Slot] == item.InstanceId,
                Level = item.Level or 1, MaxLevel = MAX_GEAR_LEVEL,
                UpgradeCost = getUpgradeCost(item),
                CraftedAt = item.CraftedAt,
            })
        end
    end
    table.sort(items, function(a, b)
        local order = { Weapon = 1, Armor = 2, Helmet = 3, Accessory = 4 }
        if order[a.Slot] ~= order[b.Slot] then return order[a.Slot] < order[b.Slot] end
        return a.Name < b.Name
    end)
    return { Items = items, Equipped = equippedItems, Stats = getStats(profile),
        SlotOrder = SLOT_ORDER, MaxItems = MAX_GEAR_ITEMS }
end

local function makeVisualPart(parent, name, size, color, material, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = material or Enum.Material.Metal
    if shape then part.Shape = shape end
    part.Anchored = false
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Massless = true
    part.CastShadow = false
    part.Parent = parent
    return part
end

local function weldTo(part, bodyPart, offset)
    part.CFrame = bodyPart.CFrame * offset
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = bodyPart
    weld.Part1 = part
    weld.Parent = part
end

local function addGearParticles(parent, name, color, rate, lifetime)
    local attachment = Instance.new("Attachment")
    attachment.Name = name .. "Attachment"
    attachment.Parent = parent
    local emitter = Instance.new("ParticleEmitter")
    emitter.Name = name
    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    emitter.Color = ColorSequence.new(color, Color3.fromRGB(238, 224, 255))
    emitter.LightEmission = 0.8
    emitter.Rate = rate
    emitter.Lifetime = NumberRange.new(lifetime * 0.65, lifetime)
    emitter.Speed = NumberRange.new(0.15, 0.65)
    emitter.SpreadAngle = Vector2.new(180, 180)
    emitter.Rotation = NumberRange.new(0, 360)
    emitter.RotSpeed = NumberRange.new(-70, 70)
    emitter.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.12),
        NumberSequenceKeypoint.new(0.55, 0.2),
        NumberSequenceKeypoint.new(1, 0),
    })
    emitter.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.12),
        NumberSequenceKeypoint.new(1, 1),
    })
    emitter.Parent = attachment
    return emitter
end

local function applyVisuals(player, profile)
    local character = player.Character
    if not character then return end
    local old = character:FindFirstChild("VoidGearVisuals")
    if old then old:Destroy() end
    local folder = Instance.new("Folder")
    folder.Name = "VoidGearVisuals"
    folder.Parent = character
    local equipped = {}
    for _, item in ipairs(profile.GearInventory) do
        for _, slot in ipairs(SLOT_ORDER) do
            if profile.EquippedGear[slot] == item.InstanceId then equipped[slot] = item end
        end
    end
    local weapon = equipped.Weapon and GearCatalog[equipped.Weapon.Id]
    local armor = equipped.Armor and GearCatalog[equipped.Armor.Id]
    local helmet = equipped.Helmet and GearCatalog[equipped.Helmet.Id]
    local accessory = equipped.Accessory and GearCatalog[equipped.Accessory.Id]
    -- R15 uses RightHand/UpperTorso; R6 uses Right Arm/Torso.
    local rightHand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
    local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
    local head = character:FindFirstChild("Head")
    local torsoWidth = torso and torso.Size.X or 2
    local torsoHeight = torso and torso.Size.Y or 2
    local torsoDepth = torso and torso.Size.Z or 1

    if weapon and rightHand then
        local handScale = math.clamp(rightHand.Size.Y / 2, 0.65, 1.15)
        local swordPose = CFrame.new(0, -0.75 * handScale, -0.45 * handScale)
            * CFrame.Angles(math.rad(12), 0, math.rad(90))
        local blade = makeVisualPart(folder, "VoidRiftblade", Vector3.new(0.28, 3.4, 0.55) * handScale,
            weapon.Color, Enum.Material.Neon)
        weldTo(blade, rightHand, swordPose)
        local bladeCore = makeVisualPart(folder, "VoidRiftbladeCore",
            Vector3.new(0.11, 2.75, 0.24) * handScale,
            Color3.fromRGB(235, 218, 255), Enum.Material.Neon)
        weldTo(bladeCore, rightHand, swordPose * CFrame.new(0, 0.05, -0.29 * handScale))
        local grip = makeVisualPart(folder, "VoidRiftbladeGrip", Vector3.new(0.38, 0.9, 0.38) * handScale,
            Color3.fromRGB(47, 42, 68), Enum.Material.Metal)
        weldTo(grip, rightHand, CFrame.new(0, 0.9 * handScale, -0.45 * handScale)
            * CFrame.Angles(math.rad(12), 0, math.rad(90)))
        local guard = makeVisualPart(folder, "VoidRiftbladeGuard",
            Vector3.new(0.18, 1.05, 0.72) * handScale,
            Color3.fromRGB(70, 57, 112), Enum.Material.Metal)
        weldTo(guard, rightHand, swordPose * CFrame.new(0, -0.93 * handScale, 0))
        local pommel = makeVisualPart(folder, "VoidRiftbladePommel",
            Vector3.new(0.42, 0.42, 0.42) * handScale,
            Color3.fromRGB(205, 176, 255), Enum.Material.Neon, Enum.PartType.Ball)
        weldTo(pommel, rightHand, swordPose * CFrame.new(0, -1.32 * handScale, 0))
        local trailStart = Instance.new("Attachment")
        trailStart.Name = "RiftTrailStart"
        trailStart.Position = Vector3.new(0, -1.55 * handScale, 0)
        trailStart.Parent = blade
        local trailEnd = Instance.new("Attachment")
        trailEnd.Name = "RiftTrailEnd"
        trailEnd.Position = Vector3.new(0, 1.55 * handScale, 0)
        trailEnd.Parent = blade
        local trail = Instance.new("Trail")
        trail.Name = "RiftbladeEnergyTrail"
        trail.Attachment0 = trailStart
        trail.Attachment1 = trailEnd
        trail.Color = ColorSequence.new(weapon.Color, Color3.fromRGB(244, 228, 255))
        trail.LightEmission = 0.85
        trail.Lifetime = 0.16
        trail.MinLength = 0.08
        trail.Enabled = true
        trail.Parent = blade
    end

    if armor and torso then
        local width, height, depth = torso.Size.X, torso.Size.Y, torso.Size.Z
        local chestDepth = math.max(0.24, depth * 0.22)
        local chest = makeVisualPart(folder, "VoidChestplate",
            Vector3.new(width * 1.04, height * 0.88, chestDepth),
            armor.Color, Enum.Material.Metal)
        weldTo(chest, torso, CFrame.new(0, 0, -(depth * 0.5 + chestDepth * 0.42)))
        local inset = makeVisualPart(folder, "VoidChestCore",
            Vector3.new(width * 0.22, height * 0.34, 0.1),
            Color3.fromRGB(185, 143, 255), Enum.Material.Neon, Enum.PartType.Ball)
        weldTo(inset, torso, CFrame.new(0, height * 0.02, -(depth * 0.5 + chestDepth * 0.88)))
        for side = -1, 1, 2 do
            local shoulder = makeVisualPart(folder, "VoidShoulder_" .. side,
                Vector3.new(width * 0.48, height * 0.34, math.max(0.42, depth * 0.8)),
                Color3.fromRGB(126, 117, 178), Enum.Material.Metal)
            weldTo(shoulder, torso, CFrame.new(side * width * 0.53, height * 0.31, -depth * 0.22))
            local shoulderLight = makeVisualPart(folder, "VoidShoulderLight_" .. side,
                Vector3.new(0.12, height * 0.2, 0.12),
                Color3.fromRGB(209, 178, 255), Enum.Material.Neon)
            weldTo(shoulderLight, torso, CFrame.new(side * width * 0.68, height * 0.34, -depth * 0.64))
        end
    end

    if helmet and head then
        local headWidth, headHeight, headDepth = head.Size.X, head.Size.Y, head.Size.Z
        local crown = makeVisualPart(folder, "StarwatchCrown",
            Vector3.new(headWidth * 1.08, math.max(0.18, headHeight * 0.2), headDepth * 1.08),
            helmet.Color, Enum.Material.Metal, Enum.PartType.Cylinder)
        weldTo(crown, head, CFrame.new(0, headHeight * 0.42, 0) * CFrame.Angles(0, 0, math.rad(90)))
        for side = -1, 1, 2 do
            local guard = makeVisualPart(folder, "StarwatchSideGuard_" .. side,
                Vector3.new(0.16, headHeight * 0.58, headDepth * 0.28),
                Color3.fromRGB(113, 101, 160), Enum.Material.Metal)
            weldTo(guard, head, CFrame.new(side * headWidth * 0.48, -headHeight * 0.05, 0))
        end
        local crest = makeVisualPart(folder, "StarwatchCrest",
            Vector3.new(headWidth * 0.2, headHeight * 0.48, headDepth * 0.2),
            Color3.fromRGB(255, 235, 174), Enum.Material.Neon, Enum.PartType.Ball)
        weldTo(crest, head, CFrame.new(0, headHeight * 0.66, 0))
        addGearParticles(crest, "StarhelmSpark", helmet.Color, 2, 0.75)
    end

    if accessory and torso then
        local width, height, depth = torso.Size.X, torso.Size.Y, torso.Size.Z
        local cloak = makeVisualPart(folder, "NebulaCloak",
            Vector3.new(width * 1.08, height * 1.28, math.max(0.12, depth * 0.14)),
            accessory.Color, Enum.Material.Fabric)
        weldTo(cloak, torso, CFrame.new(0, -height * 0.54, depth * 0.5 + 0.12))
        for side = -1, 1, 2 do
            local fold = makeVisualPart(folder, "NebulaCloakFold_" .. side,
                Vector3.new(width * 0.28, height * 1.05, math.max(0.1, depth * 0.12)),
                Color3.fromRGB(120, 76, 171), Enum.Material.Fabric)
            weldTo(fold, torso, CFrame.new(side * width * 0.36, -height * 0.5, depth * 0.58 + 0.13))
        end
        local cloakGlow = makeVisualPart(folder, "NebulaCloakSigil",
            Vector3.new(width * 0.18, height * 0.28, 0.08),
            Color3.fromRGB(221, 177, 255), Enum.Material.Neon, Enum.PartType.Ball)
        weldTo(cloakGlow, torso, CFrame.new(0, -height * 0.35, depth * 0.5 + 0.24))
        addGearParticles(cloakGlow, "NebulaDust", accessory.Color, 3, 0.9)
    end

    local stats = getStats(profile)
    character:SetAttribute("VoidwalkerSetActive", stats.SetBonus == true)
    if stats.SetBonus and torso then
        local aura = Instance.new("Highlight")
        aura.Name = "VoidwalkerSetAura"
        aura.Adornee = character
        aura.FillColor = Color3.fromRGB(133, 91, 214)
        aura.OutlineColor = Color3.fromRGB(224, 190, 255)
        aura.FillTransparency = 0.94
        aura.OutlineTransparency = 0.12
        aura.DepthMode = Enum.HighlightDepthMode.Occluded
        aura.Parent = folder
        local setCore = makeVisualPart(folder, "VoidwalkerSetCore",
            Vector3.new(0.3, 0.3, 0.3),
            Color3.fromRGB(214, 174, 255), Enum.Material.Neon, Enum.PartType.Ball)
        weldTo(setCore, torso, CFrame.new(0, torsoHeight * 0.15, -torsoDepth * 0.62))
        addGearParticles(setCore, "VoidwalkerSetParticles", Color3.fromRGB(190, 145, 255), 7, 1.1)
    end
end

local function applyPlayer(player, profile)
    local stats = getStats(profile)
    player:SetAttribute("GearDamageBonus", stats.DamageBonus)
    player:SetAttribute("GearDefenseBonus", stats.DefenseBonus)
    player:SetAttribute("GearMaxHealthBonus", stats.MaxHealthBonus)
    player:SetAttribute("GearWalkSpeedBonus", stats.WalkSpeedBonus)
    player:SetAttribute("GearSetBonus", stats.SetBonus)
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        local baseMax = tonumber(humanoid:GetAttribute("GearBaseMaxHealth")) or humanoid.MaxHealth
        local baseSpeed = tonumber(humanoid:GetAttribute("GearBaseWalkSpeed")) or humanoid.WalkSpeed
        humanoid:SetAttribute("GearBaseMaxHealth", baseMax)
        humanoid:SetAttribute("GearBaseWalkSpeed", baseSpeed)
        local healthRatio = humanoid.MaxHealth > 0 and humanoid.Health / humanoid.MaxHealth or 1
        humanoid.MaxHealth = baseMax + stats.MaxHealthBonus
        humanoid.Health = math.clamp(humanoid.MaxHealth * healthRatio, 0, humanoid.MaxHealth)
        humanoid.WalkSpeed = baseSpeed + stats.WalkSpeedBonus
    end
    applyVisuals(player, profile)
end

local function syncMaterials(player, profile)
    local materials = profile.Materials or {}
    player:SetAttribute("Coins", profile.Coins or 0)
    for id, attribute in pairs(ATTRIBUTE_NAMES) do
        player:SetAttribute(attribute, math.max(0, math.floor(tonumber(materials[id]) or 0)))
    end
end

function GearService:HandleRequest(player, payload)
    if type(payload) ~= "table" or type(payload.Action) ~= "string" then
        return { Ok = false, Message = "Некорректный запрос экипировки." }
    end
    if payload.Action ~= "Get" then
        local now = os.clock()
        if now - (self._lastRequest[player] or 0) < REQUEST_COOLDOWN then
            return { Ok = false, Message = "Подожди немного." }
        end
        self._lastRequest[player] = now
    end
    local profile = PlayerDataService:GetProfile(player)
    if not profile or not player:GetAttribute("ProfileLoaded") then
        return { Ok = false, Message = "Профиль ещё загружается." }
    end
    normalize(profile)
    if payload.Action == "Get" then return { Ok = true, Data = makeSnapshot(profile) } end

    if payload.Action == "Craft" then
        profile.Materials = type(profile.Materials) == "table" and profile.Materials or {}
        if player:GetAttribute("CurrentBiome") ~= "VoidFrontier"
            or not ProgressionService:CanEnterZone(player, "VoidFrontier") then
            return { Ok = false, Message = "Снаряжение создаётся только на открытой Границе пустоты." }
        end
        local itemId = payload.ItemId
        if type(itemId) ~= "string" or #itemId > 48 then
            return { Ok = false, Message = "Неизвестный предмет." }
        end
        local definition = GearCatalog[itemId]
        if not definition then return { Ok = false, Message = "Такого чертежа нет в кузнице." } end
        local world = Workspace:FindFirstChild("NestRaidersWorld")
        local void = world and world:FindFirstChild("VoidFrontier")
        local forge = void and void:FindFirstChild("VoidForge")
        local station = forge and forge:FindFirstChild("VoidForgeAnvil")
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not station or not root or (root.Position - station.Position).Magnitude > 18 then
            return { Ok = false, Message = "Подойди к наковальне Кузницы пустоты." }
        end
        if #profile.GearInventory >= MAX_GEAR_ITEMS then
            return { Ok = false, Message = "Сумка снаряжения заполнена. Освободи место." }
        end
        for _, item in ipairs(profile.GearInventory) do
            if item.Id == itemId then
                return { Ok = false, Message = "Этот предмет уже есть в коллекции. Повторный крафт не нужен." }
            end
        end
        local costs, balances = definition.Cost, {}
        for resource, cost in pairs(costs) do
            local balance = resource == "Coins"
                and math.max(0, math.floor(tonumber(profile.Coins) or 0))
                or math.max(0, math.floor(tonumber(profile.Materials and profile.Materials[resource]) or 0))
            balances[resource] = balance
            if balance < cost then
                local label = resource == "Coins" and "монет" or (MATERIAL_NAMES[resource] or resource)
                return { Ok = false, Message = string.format("Не хватает %s: нужно %d, у тебя %d.", label, cost, balance) }
            end
        end
        for resource, cost in pairs(costs) do
            if resource == "Coins" then profile.Coins = balances.Coins - cost
            else
                profile.Materials[resource] = balances[resource] - cost
            end
        end
        table.insert(profile.GearInventory, {
            Id = itemId, Slot = definition.Slot, InstanceId = HttpService:GenerateGUID(false),
            Level = 1, CraftedAt = os.time(), SetId = definition.SetId,
        })
        syncMaterials(player, profile)
        player:SetAttribute("LastNotice", "Создано снаряжение: " .. definition.Name .. "!")
        return { Ok = true, Data = makeSnapshot(profile), Message = "Создано: " .. definition.Name .. "!" }
    end

    if payload.Action == "Upgrade" then
        if player:GetAttribute("CurrentBiome") ~= "VoidFrontier"
            or not ProgressionService:CanEnterZone(player, "VoidFrontier") then
            return { Ok = false, Message = "Улучшать снаряжение можно только на открытой Границе пустоты." }
        end
        local world = Workspace:FindFirstChild("NestRaidersWorld")
        local void = world and world:FindFirstChild("VoidFrontier")
        local forge = void and void:FindFirstChild("VoidForge")
        local station = forge and forge:FindFirstChild("VoidForgeAnvil")
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not station or not root or (root.Position - station.Position).Magnitude > 18 then
            return { Ok = false, Message = "Подойди к наковальне Кузницы пустоты." }
        end
        local instanceId = payload.InstanceId
        if type(instanceId) ~= "string" or #instanceId > 80 then
            return { Ok = false, Message = "Предмет не найден в твоей коллекции." }
        end
        local selected
        for _, item in ipairs(profile.GearInventory) do
            if item.InstanceId == instanceId then selected = item break end
        end
        if not selected then
            return { Ok = false, Message = "Этот предмет не принадлежит тебе." }
        end
        local definition = GearCatalog[selected.Id]
        local cost = getUpgradeCost(selected)
        if not definition or not cost then
            return { Ok = false, Message = "Этот предмет уже достиг максимального уровня." }
        end
        profile.Materials = type(profile.Materials) == "table" and profile.Materials or {}
        local costs = {
            Coins = cost.Coins,
            Starshard = cost.Starshard,
            [cost.MaterialId] = cost.MaterialAmount,
        }
        local balances = {}
        for resource, amount in pairs(costs) do
            local balance = resource == "Coins"
                and math.max(0, math.floor(tonumber(profile.Coins) or 0))
                or math.max(0, math.floor(tonumber(profile.Materials[resource]) or 0))
            balances[resource] = balance
            if balance < amount then
                local label = resource == "Coins" and "монет" or (MATERIAL_NAMES[resource] or resource)
                return { Ok = false, Message = string.format("Не хватает %s: нужно %d, у тебя %d.", label, amount, balance) }
            end
        end
        for resource, amount in pairs(costs) do
            if resource == "Coins" then profile.Coins = balances.Coins - amount
            else profile.Materials[resource] = balances[resource] - amount end
        end
        selected.Level = cost.NextLevel
        applyPlayer(player, profile)
        syncMaterials(player, profile)
        local message = definition.Name .. " улучшен до уровня " .. tostring(selected.Level) .. "!"
        player:SetAttribute("LastNotice", message)
        return { Ok = true, Data = makeSnapshot(profile), Message = message }
    end

    if payload.Action == "Equip" or payload.Action == "Unequip" then
        local slot = payload.Slot
        if type(slot) ~= "string" or not ({ Weapon = true, Armor = true, Helmet = true, Accessory = true })[slot] then
            return { Ok = false, Message = "Неизвестный слот экипировки." }
        end
        if payload.Action == "Equip" then
            local instanceId = payload.InstanceId
            local selected
            if type(instanceId) == "string" and #instanceId <= 80 then
                for _, item in ipairs(profile.GearInventory) do
                    if item.InstanceId == instanceId then selected = item break end
                end
            end
            if not selected or selected.Slot ~= slot then
                return { Ok = false, Message = "Предмет не принадлежит тебе или не подходит этому слоту." }
            end
            profile.EquippedGear[slot] = selected.InstanceId
        else
            profile.EquippedGear[slot] = nil
        end
        applyPlayer(player, profile)
        local message = payload.Action == "Equip" and "Снаряжение надето." or "Предмет снят."
        player:SetAttribute("LastNotice", message)
        return { Ok = true, Data = makeSnapshot(profile), Message = message }
    end
    return { Ok = false, Message = "Неизвестное действие экипировки." }
end

function GearService:RefreshPlayer(player)
    local profile = PlayerDataService:GetProfile(player)
    if not profile then return end
    normalize(profile)
    applyPlayer(player, profile)
end

function GearService:Init()
    local remotes = ReplicatedStorage:FindFirstChild("NestRaidersRemotes")
    if not remotes then
        remotes = Instance.new("Folder")
        remotes.Name = "NestRaidersRemotes"
        remotes.Parent = ReplicatedStorage
    end
    local remote = remotes:FindFirstChild("GearInventory")
    if not remote then
        remote = Instance.new("RemoteFunction")
        remote.Name = "GearInventory"
        remote.Parent = remotes
    end
    remote.OnServerInvoke = function(player, payload) return self:HandleRequest(player, payload) end

    local function bindPlayer(player)
        player:GetAttributeChangedSignal("ProfileLoaded"):Connect(function()
            if player:GetAttribute("ProfileLoaded") then self:RefreshPlayer(player) end
        end)
        player.CharacterAdded:Connect(function()
            task.delay(0.35, function()
                if player.Parent then self:RefreshPlayer(player) end
            end)
        end)
        if player:GetAttribute("ProfileLoaded") then self:RefreshPlayer(player) end
    end
    Players.PlayerAdded:Connect(bindPlayer)
    Players.PlayerRemoving:Connect(function(player) self._lastRequest[player] = nil end)
    for _, player in ipairs(Players:GetPlayers()) do bindPlayer(player) end
end

return GearService
