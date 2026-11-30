local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ServerScriptService = game:GetService("ServerScriptService")

local PlayerDataService = require(ServerScriptService.Server.Services.PlayerDataService)
local ProgressionService = require(ServerScriptService.Server.Services.ProgressionService)
local EconomyService = require(ServerScriptService.Server.Services.EconomyService)

local AncientSkyrootService = {}
local INTERACTION_LOCKS = {}
local FRAGMENT_IDS = { "Dawn", "Gale", "Crown", "Horizon" }
local REWARD_MOONPETALS = 8
local REWARD_STARSHARDS = 5
local REWARD_COINS = 600
local REWARD_XP = 350

local function getProgress(profile)
    profile.QuestProgress = type(profile.QuestProgress) == "table" and profile.QuestProgress or {}
    profile.QuestProgress.SkyrootFragments = type(profile.QuestProgress.SkyrootFragments) == "table"
        and profile.QuestProgress.SkyrootFragments or {}
    return profile.QuestProgress.SkyrootFragments
end

local function syncPlayer(player, profile)
    local progress = profile and getProgress(profile) or {}
    local completed = profile and profile.CompletedQuests
        and profile.CompletedQuests.ancient_skyroot_observatory == true or false
    player:SetAttribute("SkyrootFragmentCount", math.clamp(#progress, 0, #FRAGMENT_IDS))
    player:SetAttribute("SkyrootObservatoryCompleted", completed)
    local materials = profile and profile.Materials or {}
    player:SetAttribute("Moonpetal", math.max(0, math.floor(tonumber(materials.Moonpetal) or 0)))
    player:SetAttribute("Starshard", math.max(0, math.floor(tonumber(materials.Starshard) or 0)))
end

local function validatePlayer(player, target, prompt)
    if not player.Parent or player:GetAttribute("CurrentBiome") ~= "AncientHeights" then
        if player.Parent then
            player:SetAttribute("LastNotice", "Осколки небесного корня можно собирать только в Древних высотах.")
        end
        return false
    end
    if not ProgressionService:CanEnterZone(player, "AncientHeights") then
        player:SetAttribute("LastNotice", "Сначала открой Древние высоты.")
        return false
    end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0
        or (root.Position - target.Position).Magnitude > prompt.MaxActivationDistance + 2 then
        return false
    end
    return true
end

function AncientSkyrootService:Init()
    local world = Workspace:WaitForChild("NestRaidersWorld", 30)
    local ancient = world and world:FindFirstChild("AncientHeights")
    local observatory = ancient and ancient:FindFirstChild("SkyrootObservatory")
    local fragments = observatory and observatory:FindFirstChild("SkyrootFragments")
    if not fragments then
        warn("[NEST RAIDERS] Skyroot Observatory fragments are missing; collectible prompts were not connected.")
        return
    end

    local connected = 0
    for _, crystal in ipairs(fragments:GetChildren()) do
        local fragmentId = crystal:GetAttribute("SkyrootFragmentId")
        local prompt = crystal:FindFirstChild("CollectSkyrootFragmentPrompt")
        if crystal:IsA("BasePart") and type(fragmentId) == "string"
            and table.find(FRAGMENT_IDS, fragmentId) and prompt and prompt:IsA("ProximityPrompt") then
            connected += 1
            prompt.Triggered:Connect(function(player)
                if INTERACTION_LOCKS[player] then return end
                INTERACTION_LOCKS[player] = true
                local ok, err = pcall(function()
                    if not validatePlayer(player, crystal, prompt) then return end
                    local profile = PlayerDataService:GetProfile(player)
                    if not profile then
                        player:SetAttribute("LastNotice", "Сохранение ещё загружается. Попробуй позже.")
                        return
                    end
                    profile.CompletedQuests = type(profile.CompletedQuests) == "table"
                        and profile.CompletedQuests or {}
                    local sequence = getProgress(profile)
                    if profile.CompletedQuests.ancient_skyroot_observatory == true then
                        syncPlayer(player, profile)
                        player:SetAttribute("LastNotice", "Небесная обсерватория уже восстановлена. Её свет принадлежит тебе.")
                        return
                    end

                    for _, collectedId in ipairs(sequence) do
                        if collectedId == fragmentId then
                            player:SetAttribute("LastNotice", "Этот осколок уже находится в твоей коллекции.")
                            syncPlayer(player, profile)
                            return
                        end
                    end

                    table.insert(sequence, fragmentId)
                    syncPlayer(player, profile)
                    if #sequence < #FRAGMENT_IDS then
                        player:SetAttribute("LastNotice", string.format(
                            "%s собран. Осколки небесного корня: %d / %d.",
                            prompt.ObjectText, #sequence, #FRAGMENT_IDS))
                        return
                    end

                    profile.Materials = type(profile.Materials) == "table" and profile.Materials or {}
                    profile.CompletedQuests.ancient_skyroot_observatory = true
                    profile.Materials.Moonpetal = math.max(0, math.floor(tonumber(profile.Materials.Moonpetal) or 0))
                        + REWARD_MOONPETALS
                    profile.Materials.Starshard = math.max(0, math.floor(tonumber(profile.Materials.Starshard) or 0))
                        + REWARD_STARSHARDS
                    syncPlayer(player, profile)
                    EconomyService:GrantCoins(player, REWARD_COINS, "Небесная обсерватория")
                    local _, awardedXP, researchBonus, extraXP = ProgressionService:AddXP(player, REWARD_XP)
                    player:SetAttribute("LastNotice", "Небесная обсерватория восстановлена! +8 лунных лепестков · "
                        .. "+5 звёздных осколков · +600 монет · "
                        .. ProgressionService:FormatXPReward(awardedXP, researchBonus, extraXP) .. ".")
                end)
                INTERACTION_LOCKS[player] = nil
                if not ok then
                    warn("[NEST RAIDERS] Skyroot fragment interaction failed: " .. tostring(err))
                    if player.Parent then
                        player:SetAttribute("LastNotice", "Осколок не откликнулся. Попробуй ещё раз.")
                    end
                end
            end)
        end
    end
    if connected < #FRAGMENT_IDS then
        warn(string.format("[NEST RAIDERS] Skyroot fragment prompts connected: %d / %d.", connected, #FRAGMENT_IDS))
    end

    local boundPlayers = {}
    local function bindPlayer(player)
        if boundPlayers[player] then return end
        boundPlayers[player] = true
        local function sync()
            if not player.Parent or not player:GetAttribute("ProfileLoaded") then return end
            syncPlayer(player, PlayerDataService:GetProfile(player))
        end
        player:GetAttributeChangedSignal("ProfileLoaded"):Connect(sync)
        sync()
    end
    Players.PlayerAdded:Connect(bindPlayer)
    Players.PlayerRemoving:Connect(function(player)
        INTERACTION_LOCKS[player] = nil
        boundPlayers[player] = nil
    end)
    for _, player in ipairs(Players:GetPlayers()) do bindPlayer(player) end
end

return AncientSkyrootService
