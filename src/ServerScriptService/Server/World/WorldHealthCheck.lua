-- Read-only structural diagnostics of the first playable loop.
-- No game rewards, spawning or DataStore writes: a failing check cannot corrupt gameplay.
local Workspace = game:GetService("Workspace")

local WorldHealthCheck = {}

function WorldHealthCheck:Check()
    local issues = {}
    local function fail(message)
        table.insert(issues, message)
    end
    local world = Workspace:FindFirstChild("NestRaidersWorld")
    local island = world and world:FindFirstChild("StarterIsland")
    if not island then
        fail("Стартовый остров отсутствует")
        return false, issues
    end

    local spawn = island:FindFirstChild("StarterSpawn")
    if not spawn or not spawn:IsA("SpawnLocation") then
        fail("Нет стартовой точки появления")
    end

    local eggs = island:FindFirstChild("EggSpawnPoints")
    if not eggs then
        fail("Нет папки точек сбора яиц")
    else
        local count = 0
        for _, egg in ipairs(eggs:GetChildren()) do
            if egg:IsA("BasePart") and egg:GetAttribute("WorldEgg") then
                count += 1
                local prompt = egg:FindFirstChild("CollectEggPrompt")
                if not prompt or not prompt:IsA("ProximityPrompt") then
                    fail("Нет взаимодействия со сбором: " .. egg.Name)
                end
            end
        end
        if count < 3 then
            fail("Доступно точек яиц: " .. count .. " из 3")
        end
    end

    local plots = island:FindFirstChild("PlayerPlots")
    if not plots then
        fail("Папка PlayerPlots не создана службой PlotService")
    else
        local count = 0
        for _, plot in ipairs(plots:GetChildren()) do
            if plot:IsA("Model") then
                count += 1
                local station = plot:FindFirstChild("HatchStation")
                local prompt = station and station:FindFirstChild("HatchPrompt")
                if not station or not station:IsA("BasePart")
                    or not prompt or not prompt:IsA("ProximityPrompt") then
                    fail("Нет вылупления на участке: " .. plot.Name)
                end
                if not plot:FindFirstChild("PlotGrass") then
                    fail("Нет поверхности строительства: " .. plot.Name)
                end
            end
        end
        if count < 6 then
            fail(string.format("Создано участков: %d из 6 (PlotService: %s)", count, tostring(plots:GetAttribute("CreatedCount") or "нет отчёта")))
        end
    end

    local causeway = world and world:FindFirstChild("GlacierCauseway")
    local causewayCount = 0
    for _, segment in ipairs(causeway and causeway:GetChildren() or {}) do
        if segment:IsA("BasePart") and segment.Name:match("^IceBridgeSegment_") then
            causewayCount += 1
        end
    end
    if causewayCount < 9 then
        fail(string.format("Ледяной мост: %d из 9 секций", causewayCount))
    end

    local frost = world and world:FindFirstChild("FrostHighlands")
    if not frost then
        fail("Ледяные нагорья не созданы")
    else
        local frostEggs = frost:FindFirstChild("EggSpawnPoints")
        local frostEggCount = 0
        for _, egg in ipairs(frostEggs and frostEggs:GetChildren() or {}) do
            if egg:IsA("BasePart") and egg:GetAttribute("WorldEgg")
                and egg:GetAttribute("BiomeId") == "FrostHighlands"
                and egg:FindFirstChild("CollectEggPrompt") then
                frostEggCount += 1
            end
        end
        if frostEggCount < 3 then
            fail(string.format("Яйца Ледяных нагорий: %d из 3", frostEggCount))
        end
        local frostRunes = frost:FindFirstChild("FrostTrialRunes")
        local runeCount = 0
        for _, descendant in ipairs(frostRunes and frostRunes:GetDescendants() or {}) do
            if descendant:IsA("ProximityPrompt") and descendant.Name == "FrostRunePrompt" then
                runeCount += 1
            end
        end
        if runeCount < 3 then
            fail(string.format("Руны Ледяных нагорий: %d из 3", runeCount))
        end
        if not frost:FindFirstChild("FrostReturnPortal") then
            fail("Нет обратного портала из Ледяных нагорий")
        end
        if not frost:FindFirstChild("FrostEggOddsSign") then
            fail("Нет таблички с вероятностями яйца вечной зимы")
        end
        local emerald = world:FindFirstChild("EmeraldWilds")
        if not emerald or not emerald:FindFirstChild("FrostPortal") then
            fail("Нет входного портала в Ледяные нагорья из Изумрудного леса")
        end
    end


    local ember = world and world:FindFirstChild("Emberlands")
    if not ember then
        fail("Пепельные земли не созданы")
    else
        local heatZones = ember:FindFirstChild("HeatZones")
        local heatCount = 0
        for _, zone in ipairs(heatZones and heatZones:GetChildren() or {}) do
            if zone:IsA("BasePart") and (tonumber(zone:GetAttribute("HeatPerSecond")) or 0) > 0 then
                heatCount += 1
            end
        end
        if heatCount < 3 then fail("В Пепельных землях должно быть не менее трёх зон жара") end
        local sanctuary = ember:FindFirstChild("CoolingSanctuary")
        local cooling = sanctuary and sanctuary:FindFirstChild("CoolingZone")
        if not cooling or (tonumber(cooling:GetAttribute("CoolingPerSecond")) or 0) <= 0 then
            fail("Не создана рабочая зона охлаждения")
        end
        local emberCauseway = world:FindFirstChild("EmberCauseway")
        local bridgeCount = 0
        for _, segment in ipairs(emberCauseway and emberCauseway:GetChildren() or {}) do
            if segment:IsA("BasePart") and segment.Name:match("^EmberBridgeSegment_") then bridgeCount += 1 end
        end
        if bridgeCount < 9 then fail(string.format("Базальтовый мост: %d из 9 секций", bridgeCount)) end
        if not ember:FindFirstChild("EmberEggOddsSign") then fail("Нет таблички с вероятностями Яйца пепельного пламени") end
        local emberEggs = ember:FindFirstChild("EggSpawnPoints")
        local eggCount = 0
        for _, egg in ipairs(emberEggs and emberEggs:GetChildren() or {}) do
            if egg:IsA("BasePart") and egg:GetAttribute("WorldEgg")
                and egg:GetAttribute("BiomeId") == "Emberlands"
                and egg:FindFirstChild("CollectEggPrompt") then eggCount += 1 end
        end
        if eggCount < 3 then fail("Яйца Пепельных земель: " .. eggCount .. " из 3") end
        if not ember:FindFirstChild("EmberReturnPortal") then fail("Нет обратного портала из Пепельных земель") end
        local frost = world:FindFirstChild("FrostHighlands")
        if not frost or not frost:FindFirstChild("EmberPortal") then fail("Нет портала из Ледяных нагорий в Пепельные земли") end
        local trial = ember:FindFirstChild("HeartOfFireTrial")
        if not trial then
            fail("Не создана арена Испытания Огненного сердца")
        else
            local arena = trial:FindFirstChild("HeartOfFireArena")
            if not arena or not arena:IsA("BasePart") then
                fail("Нет платформы арены Огненного сердца")
            end
            local runes = trial:FindFirstChild("TrialRunes")
            local runeCount = 0
            for _, descendant in ipairs(runes and runes:GetDescendants() or {}) do
                if descendant:IsA("ProximityPrompt") and descendant.Name == "EmberTrialRunePrompt" then
                    runeCount += 1
                end
            end
            if runeCount < 3 then fail(string.format("Руны Огненного сердца: %d из 3", runeCount)) end
            local guardian = trial:FindFirstChild("HeartOfFireGuardian")
            local core = guardian and guardian:FindFirstChild("GuardianFlameCore")
            local bossPrompt = core and core:FindFirstChild("EmberTrialBossPrompt")
            if not bossPrompt or not bossPrompt:IsA("ProximityPrompt") then
                fail("Нет взаимодействия с Огненным стражем")
            end
            local approach = trial:FindFirstChild("TrialApproach")
            local stepCount = 0
            for _, step in ipairs(approach and approach:GetChildren() or {}) do
                if step:IsA("BasePart") and step.Name:match("^BasaltTrialStep_") then stepCount += 1 end
            end
            if stepCount < 12 then fail(string.format("Подъём к алтарю: %d из 12 ступеней", stepCount)) end
        end
    end


    local crystal = world and world:FindFirstChild("CrystalRealm")
    if not crystal then
        fail("Хрустальное королевство не создано")
    else
        if not crystal:FindFirstChild("PrismaticPlateau") then fail("Нет плато Хрустального королевства") end
        if not crystal:FindFirstChild("CrystalReturnPortal") then fail("Нет обратного портала из Хрустального королевства") end
        local crystalVeins = crystal:FindFirstChild("CrystalVeins")
        local veinCount = 0
        for _, node in ipairs(crystalVeins and crystalVeins:GetChildren() or {}) do
            if node:IsA("BasePart") and type(node:GetAttribute("CrystalNodeId")) == "string"
                and node:FindFirstChild("MineCrystalPrompt") then veinCount += 1 end
        end
        if veinCount < 6 then fail(string.format("Кристальные жилы: %d из 6", veinCount)) end
        local crystalEggs = crystal:FindFirstChild("EggSpawnPoints")
        local crystalEggCount = 0
        for _, egg in ipairs(crystalEggs and crystalEggs:GetChildren() or {}) do
            if egg:IsA("BasePart") and egg:GetAttribute("WorldEgg")
                and egg:GetAttribute("BiomeId") == "CrystalRealm"
                and egg:FindFirstChild("CollectEggPrompt") then crystalEggCount += 1 end
        end
        if crystalEggCount < 3 then fail("Яйца Хрустального королевства: " .. crystalEggCount .. " из 3") end
        if not crystal:FindFirstChild("CrystalEggOddsSign") then fail("Нет таблицы вероятностей кристального яйца") end
        if not world:FindFirstChild("CrystalSkyway") then fail("Нет небесного моста к Хрустальному королевству") end
        if not ember or not ember:FindFirstChild("CrystalPortal") then fail("Нет входного портала из Пепельных земель в Хрустальное королевство") end
    end


    local prismTrial = crystal and crystal:FindFirstChild("PrismTrial")
    if not prismTrial then
        fail("Нет арены Испытания призмы")
    else
        if not prismTrial:FindFirstChild("PrismTrialPlatform") then fail("Нет платформы Испытания призмы") end
        local prismCount = 0
        for _, descendant in ipairs(prismTrial:GetDescendants()) do
            if descendant:IsA("ProximityPrompt") and descendant.Name == "CrystalPrismPrompt" then
                prismCount += 1
            end
        end
        if prismCount < 3 then fail(string.format("Призмы испытания: %d из 3", prismCount)) end
        if not prismTrial:FindFirstChild("PrismLightBeam_1") or not prismTrial:FindFirstChild("PrismLightBeam_2") then
            fail("Нет световых лучей призматического механизма")
        end
        local guardian = prismTrial:FindFirstChild("PrismGuardian")
        local core = guardian and guardian:FindFirstChild("GuardianPrismCore")
        local bossPrompt = core and core:FindFirstChild("CrystalTrialBossPrompt")
        if not bossPrompt or not bossPrompt:IsA("ProximityPrompt") then fail("Нет взаимодействия с Хранителем призмы") end
        if not prismTrial:FindFirstChild("CrystalTrialSign") then fail("Нет подсказки к последовательности призм") end
    end
    local ancient = world and world:FindFirstChild("AncientHeights")
    if not ancient or not ancient:FindFirstChild("AncientLanding") then fail("Нет стартовой площадки Древних высот") end
    if not ancient or not ancient:FindFirstChild("AncientReturnPortal") then fail("Нет обратного портала с Древних высот") end
    if not crystal or not crystal:FindFirstChild("AncientHeightsPortal") then fail("Нет портала к Древним высотам") end
    local void = world and world:FindFirstChild("VoidFrontier")
    if not void or not void:FindFirstChild("VoidLanding") then
        fail("Нет стартовой площадки Границы пустоты")
    end
    if not void or not void:FindFirstChild("VoidReturnPortal") then
        fail("Нет обратного портала с Границы пустоты")
    end
    if not ancient or not ancient:FindFirstChild("VoidFrontierPortal") then
        fail("Нет портала с Древних высот к Границе пустоты")
    end
    if void then
        local trial = void:FindFirstChild("VoidTrial")
        local runeFolder = trial and trial:FindFirstChild("VoidTrialRunes")
        local runeCount = 0
        for _, descendant in ipairs(runeFolder and runeFolder:GetDescendants() or {}) do
            if descendant:IsA("ProximityPrompt") and descendant.Name == "VoidTrialRunePrompt" then
                runeCount += 1
            end
        end
        if runeCount < 3 then fail(string.format("Руны Испытания пустоты: %d из 3", runeCount)) end
        local altar = trial and trial:FindFirstChild("VoidTrialAltar")
        local altarPrompt = altar and altar:FindFirstChild("VoidTrialAltarPrompt")
        if not altarPrompt or not altarPrompt:IsA("ProximityPrompt") then
            fail("Нет алтаря Испытания пустоты")
        end
        if not trial or not trial:FindFirstChild("VoidTrialClueSign") then
            fail("Нет подсказки к последовательности Испытания пустоты")
        end
        local arena = void:FindFirstChild("VoidBossArena")
        local boss = arena and arena:FindFirstChild("StarEater")
        local core = boss and boss:FindFirstChild("StarEaterCore")
        local bossPrompt = core and core:FindFirstChild("VoidBossPrompt")
        if not arena or not arena:FindFirstChild("VoidBossArenaFloor") then
            fail("Нет арены Пожирателя звёзд")
        end
        if not boss or not boss:IsA("Model") or not core or not bossPrompt
            or not bossPrompt:IsA("ProximityPrompt") then
            fail("Нет Пожирателя звёзд или его точки атаки")
        end
        local pylonCount = 0
        for index = 1, 8 do
            if arena and arena:FindFirstChild("VoidArenaPylon_" .. index)
                and arena:FindFirstChild("VoidArenaPylonCore_" .. index) then pylonCount += 1 end
        end
        if pylonCount < 8 then fail(string.format("Пилоны арены Пустоты: %d из 8", pylonCount)) end
        if not arena or not arena:FindFirstChild("VoidBossSign") then fail("Нет таблички Пожирателя звёзд") end
        local voidEggs = void:FindFirstChild("EggSpawnPoints")
        local voidEggCount = 0
        for _, egg in ipairs(voidEggs and voidEggs:GetChildren() or {}) do
            if egg:IsA("BasePart") and egg:GetAttribute("WorldEgg")
                and egg:FindFirstChild("CollectEggPrompt") then voidEggCount += 1 end
        end
        if voidEggCount < 3 then fail(string.format("Яйца Границы пустоты: %d из 3", voidEggCount)) end
        local voidNodes = void:FindFirstChild("VoidStarshardNodes")
        local voidNodeCount = 0
        for _, node in ipairs(voidNodes and voidNodes:GetChildren() or {}) do
            if node:IsA("BasePart") and type(node:GetAttribute("VoidShardNodeId")) == "string"
                and node:FindFirstChild("MineVoidShardPrompt") then voidNodeCount += 1 end
        end
        if voidNodeCount < 6 then fail(string.format("Звёздные жилы: %d из 6", voidNodeCount)) end
        local voidForge = void:FindFirstChild("VoidForge")
        local forgeStation = voidForge and voidForge:FindFirstChild("VoidForgeAnvil")
        local forgePrompt = forgeStation and forgeStation:FindFirstChild("OpenVoidForgePrompt")
        if not voidForge or not voidForge:FindFirstChild("VoidForgeFloor")
            or not voidForge:FindFirstChild("VoidForgeCore") then
            fail("Нет физической Кузницы пустоты")
        end
        if not forgeStation or not forgePrompt or not forgePrompt:IsA("ProximityPrompt") then
            fail("Нет взаимодействия с Кузницей пустоты")
        end
        local bridge = void:FindFirstChild("VoidCauseway")
        local bridgeCount = 0
        for _, segment in ipairs(bridge and bridge:GetChildren() or {}) do
            if segment:IsA("BasePart") and segment.Name:match("^VoidBridgeSegment_") then
                bridgeCount += 1
            end
        end
        if bridgeCount < 18 then fail(string.format("Мост Границы пустоты: %d из 18 секций", bridgeCount)) end
        if not void:FindFirstChild("VoidBeacon") then fail("Нет маяка Границы пустоты") end
        if not void:FindFirstChild("VoidWelcomeSign") then fail("Нет приветственной таблички Границы пустоты") end
    end
    if ancient then
        local ancientEggs = ancient:FindFirstChild("EggSpawnPoints")
        local ancientEggCount = 0
        for _, egg in ipairs(ancientEggs and ancientEggs:GetChildren() or {}) do
            if egg:IsA("BasePart") and egg:GetAttribute("WorldEgg")
                and egg:GetAttribute("BiomeId") == "AncientHeights"
                and egg:GetAttribute("EggId") == "AncientEgg"
                and egg:FindFirstChild("CollectEggPrompt") then
                ancientEggCount += 1
            end
        end
        if ancientEggCount < 3 then fail(string.format("Яйца Древних высот: %d из 3", ancientEggCount)) end
        if not ancient:FindFirstChild("ElderCanopy") then fail("Нет рощи Древних высот") end
        if not ancient:FindFirstChild("AncientEggOddsSign") then fail("Нет таблицы вероятностей древнего яйца") end
        local forgottenCave = ancient:FindFirstChild("ForgottenHeartCave")
        local caveBridge = forgottenCave and forgottenCave:FindFirstChild("ForgottenCaveBridge")
        local caveFloor = forgottenCave and forgottenCave:FindFirstChild("ForgottenCaveFloor")
        local caveClue = forgottenCave and forgottenCave:FindFirstChild("ForgottenCaveClue")
        if not caveBridge or not caveFloor then fail("Нет моста или пола пещеры забытого сердца") end
        if not caveClue then fail("Нет подсказки к кристаллам пещеры") end
        if not forgottenCave or not forgottenCave:FindFirstChild("ForgottenCaveEggOddsSign") then
            fail("Нет таблицы вероятностей яйца забытого сердца")
        end
        local caveCrystalCount = 0
        for _, child in ipairs(forgottenCave and forgottenCave:GetChildren() or {}) do
            if child:IsA("BasePart") and child:GetAttribute("CaveCrystalId")
                and child:FindFirstChild("CaveCrystalPrompt") then
                caveCrystalCount += 1
            end
        end
        if caveCrystalCount < 3 then
            fail(string.format("Кристаллы пещеры: %d из 3", caveCrystalCount))
        end
        local caveCache = forgottenCave and forgottenCave:FindFirstChild("ForgottenCaveCache")
        local caveChest = caveCache and caveCache:FindFirstChild("ForgottenCaveChest")
        local caveChestPrompt = caveChest and caveChest:FindFirstChild("ForgottenCaveChestPrompt")
        if not caveChestPrompt or not caveChestPrompt:IsA("ProximityPrompt") then
            fail("Нет сокровищницы забытого сердца")
        end
        local caveBoss = forgottenCave and forgottenCave:FindFirstChild("ForgottenHeartGuardian")
        local caveBossCore = caveBoss and caveBoss:FindFirstChild("ForgottenHeartCore")
        local caveBossPrompt = caveBossCore and caveBossCore:FindFirstChild("ForgottenHeartBossPrompt")
        if not caveBoss or not caveBoss:IsA("Model") or not caveBossCore or not caveBossPrompt
            or not caveBossPrompt:IsA("ProximityPrompt") then
            fail("Нет арены или взаимодействия с Хранителем забытого сердца")
        end
        if not forgottenCave or not forgottenCave:FindFirstChild("ForgottenHeartBossArena")
            or not forgottenCave:FindFirstChild("ForgottenHeartBossSign") then
            fail("Нет арены или таблички Хранителя забытого сердца")
        end
        local bossArenaCrystalCount = 0
        for index = 1, 8 do
            local crystalCluster = forgottenCave and forgottenCave:FindFirstChild("ForgottenHeartArenaCrystal_" .. index)
            if crystalCluster and crystalCluster:FindFirstChild("CrystalCore") and crystalCluster:FindFirstChild("CrystalShard") then
                bossArenaCrystalCount += 1
            end
        end
        if bossArenaCrystalCount ~= 8 then
            fail(string.format("Кристаллы арены Хранителя: %d из 8", bossArenaCrystalCount))
        end
        local whisperingGrove = ancient:FindFirstChild("WhisperingGrove")
        local groveAltar = whisperingGrove and whisperingGrove:FindFirstChild("ElderHeartAltar")
        local grovePrompt = groveAltar and groveAltar:FindFirstChild("ElderHeartPrompt")
        local groveSteps = 0
        for _, child in ipairs(whisperingGrove and whisperingGrove:GetChildren() or {}) do
            if child:IsA("BasePart") and child.Name:match("^GroveStep_%d+$") then groveSteps += 1 end
        end
        if not grovePrompt or not grovePrompt:IsA("ProximityPrompt") then fail("Нет алтаря Сердца древней рощи") end
        if groveSteps < 4 then fail(string.format("Тайная тропа рощи: %d из 4 ступеней", groveSteps)) end
        if not whisperingGrove or not whisperingGrove:FindFirstChild("WhisperingGrovePlatform") then
            fail("Нет тайной площадки Шепчущей рощи")
        end
        if not whisperingGrove or not whisperingGrove:FindFirstChild("WhisperingGroveSign") then
            fail("Нет подсказки к четырём рунам тайника рощи")
        end
        local cacheModel = whisperingGrove and whisperingGrove:FindFirstChild("WhisperingGroveCache")
        local cacheBase = cacheModel and cacheModel:FindFirstChild("WhisperingGroveCacheBase")
        local cachePrompt = cacheBase and cacheBase:FindFirstChild("WhisperingGroveCachePrompt")
        if not cachePrompt or not cachePrompt:IsA("ProximityPrompt") then
            fail("Нет тайника четырёх рун в Шепчущей роще")
        end
        local cacheRuneCount = 0
        for _, child in ipairs(whisperingGrove and whisperingGrove:GetChildren() or {}) do
            if child:IsA("BasePart") and child:GetAttribute("GroveCacheRuneId")
                and child:FindFirstChild("GroveCacheRunePrompt") then
                cacheRuneCount += 1
            end
        end
        if cacheRuneCount < 4 then
            fail(string.format("Руны тайника рощи: %d из 4", cacheRuneCount))
        end
        local elderwoodNodes = ancient:FindFirstChild("ElderwoodNodes")
        local elderwoodCount = 0
        for _, node in ipairs(elderwoodNodes and elderwoodNodes:GetChildren() or {}) do
            if node:IsA("BasePart") and type(node:GetAttribute("ElderwoodNodeId")) == "string"
                and node:FindFirstChild("HarvestElderwoodPrompt") then
                elderwoodCount += 1
            end
        end
        if elderwoodCount < 6 then fail(string.format("Древние корни: %d из 6", elderwoodCount)) end
        local workshop = ancient:FindFirstChild("ElderwoodWorkshop")
        local craftStation = workshop and workshop:FindFirstChild("AncientEggCraftingStation")
        local craftPrompt = craftStation and craftStation:FindFirstChild("CraftAncientEggPrompt")
        if not craftPrompt or not craftPrompt:IsA("ProximityPrompt") then
            fail("Нет мастерской создания древних яиц")
        end
        local temple = ancient:FindFirstChild("AncientTreeTemple")
        local templeFloor = temple and temple:FindFirstChild("TempleSanctuaryFloor")
        local causeway = temple and temple:FindFirstChild("TempleCauseway")
        local runeFolder = temple and temple:FindFirstChild("TempleRunes")
        local runeCount = 0
        for _, descendant in ipairs(runeFolder and runeFolder:GetDescendants() or {}) do
            if descendant:IsA("ProximityPrompt") and descendant.Name == "AncientTempleRunePrompt" then
                runeCount += 1
            end
        end
        local treasure = temple and temple:FindFirstChild("AncientTempleTreasure")
        local chest = treasure and treasure:FindFirstChild("AncientTempleChest")
        local chestPrompt = chest and chest:FindFirstChild("AncientTempleChestPrompt")
        if not templeFloor then fail("Нет пола Храма Древнего древа") end
        if not causeway then fail("Нет каменной дороги к Храму Древнего древа") end
        if runeCount < 3 then fail(string.format("Руны храма: %d из 3", runeCount)) end
        if not temple or not temple:FindFirstChild("AncientTempleClueSign") then
            fail("Нет подсказки к последовательности рун храма")
        end
        if not chestPrompt or not chestPrompt:IsA("ProximityPrompt") then
            fail("Нет сундука Сердца рощи")
        end
        local guardian = temple and temple:FindFirstChild("AncientTempleGuardian")
        local guardianCore = guardian and guardian:FindFirstChild("GuardianHeartCore")
        local guardianPrompt = guardianCore and guardianCore:FindFirstChild("AncientTempleBossPrompt")
        if not guardianPrompt or not guardianPrompt:IsA("ProximityPrompt") then
            fail("Нет Стража Сердца Древа или его точки взаимодействия")
        end
        local guardianEffects = guardianCore and guardianCore:FindFirstChild("GuardianEffectAttachment")
        local guardianBurst = guardianEffects and guardianEffects:FindFirstChild("GuardianWindupBurst")
        if not guardianBurst or not guardianBurst:IsA("ParticleEmitter") then
            fail("Нет эффектов предупреждения атак Стража")
        end
        for _, partName in ipairs({
            "GuardianBody", "GuardianHead",
            "GuardianArm_-1", "GuardianArm_1",
            "GuardianBranch_-1", "GuardianBranch_1",
        }) do
            local animatedPart = guardian and guardian:FindFirstChild(partName)
            if not animatedPart or not animatedPart:IsA("BasePart") then
                fail("Нет анимируемой части Стража: " .. partName)
            end
        end
        local skyroot = ancient:FindFirstChild("SkyrootObservatory")
        local skyrootPlatform = skyroot and skyroot:FindFirstChild("SkyrootObservatoryPlatform")
        local skyrootCauseway = skyroot and skyroot:FindFirstChild("SkyrootCauseway")
        local skyrootSpire = skyroot and skyroot:FindFirstChild("SkyrootObservatorySpire")
        local skyrootSign = skyroot and skyroot:FindFirstChild("SkyrootObservatorySign")
        if not skyrootPlatform or not skyrootPlatform:GetAttribute("SkyrootWalkable") then
            fail("Нет доступной площадки Небесной обсерватории")
        end
        if not skyrootCauseway or not skyrootCauseway:GetAttribute("SkyrootWalkable") then
            fail("Нет соединённой дороги к Небесной обсерватории")
        end
        if not skyrootSpire or not skyrootSign then
            fail("Нет шпиля или указателя Небесной обсерватории")
        end
        local skyrootFragments = skyroot and skyroot:FindFirstChild("SkyrootFragments")
        local skyrootFragmentCount = 0
        for _, fragment in ipairs(skyrootFragments and skyrootFragments:GetChildren() or {}) do
            if fragment:IsA("BasePart") and type(fragment:GetAttribute("SkyrootFragmentId")) == "string"
                and fragment:FindFirstChild("CollectSkyrootFragmentPrompt") then
                skyrootFragmentCount += 1
            end
        end
        if skyrootFragmentCount < 4 then
            fail(string.format("Осколки Небесной обсерватории: %d из 4", skyrootFragmentCount))
        end
    end

    return #issues == 0, issues
end

return WorldHealthCheck
