local ItemsHandler = require("Archipelago.Inbound.ItemsHandler")

---Save-related hooks
---@class SaveHooks
local SaveHooks = {}

---Register all save hooks
---@param hookManager HookManager
function SaveHooks:Register(hookManager)

    self.AddingButtonHook = false

    hookManager:Register(
        "/Game/Gameplay/Save/BP_SaveManager.BP_SaveManager_C:SaveGameToFile",
        self:SaveGame(hookManager),
        "Save - Game Save"
    )

    hookManager:Register(
        "/Game/UI/Widgets/FullScreenNotificationSystem/WBP_FullScreenNotificationContainer.WBP_FullScreenNotificationContainer_C:OnSaveGameSlotStarted",
        self:SaveNotificationUI(),
        "Save - Save Notification UI"
    )

    hookManager:Register(
        "/Game/jRPGTemplate/Blueprints/Basics/BP_jRPG_GI_Custom.BP_jRPG_GI_Custom_C:GetAllNamedIDs",
        self:AddNamedID(),
        "Save - Get All Named ID"
    )

    hookManager:Register(
        "/Game/Gameplay/Save/BP_SaveManager.BP_SaveManager_C:GetNewGameData",
        self:SetSpringMeadowsSpawnpointWhenNewSave(),
        "Save - Set Spawn point in SM when New Save"
    )

    hookManager:Register(
        "/Game/Gameplay/Save/BP_SaveManager.BP_SaveManager_C:OnLoadOperationsDone",
        self:OnSaveLoaded(),
        "Save - Rollback items on save load"
    )

    Logger:info("Save hooks registered")
end

function SaveHooks:SaveGame(hookManager)
    return function(ctx, SaveName)
        local manager = ctx:get() ---@type UBP_SaveManager_C
        if not Archipelago:IsInitialized() or not manager or not manager:IsValid() then
            return
        end

        local data = FindFirstOf(CONSTANTS.BLUEPRINT.SAVE_GAME_DATA) ---@type UBP_SaveGameData_C
        if not data or not data:IsValid() then
            Logger:error("Impossible to save: SaveGameData nil")
            return
        end
        
        -- World map does not have this widget (and to avoid big errors in log for nothing)
        if not self.AddingButtonHook and ClientBP:GetLevelName() ~= Regions.BY_NAME.WorldMap.asset then
            local registered = Logger:safeCall(function()
                return hookManager:Register(
                    "/Game/UI/Widgets/HUD_Exploration/WBP_SavePointMenu.WBP_SavePointMenu_C:UpdateUpgradeWeaponsButtonVisibility",
                    function (context)
                        local a = context:get() ---@cast a UWBP_SavePointMenu_C
                        if a == nil or not a:IsValid() then return end
                        a.UpgradeWeaponsButton:SetVisibility(0)
                        a.UpgradeTeamButton:SetVisibility(0)
                        a.BackToWorldMapButton:SetVisibility(0)
                    end,
                    "Save - AddingButtonSavePoint"
                )
            end)

            self.AddingButtonHook = registered == true
        end

        -- Build flags for PopTracker (not stored in Storage)
        local flags = data.UnlockedSpawnPoints ---@type TArray<FS_LevelSpawnPointsData>
        local currentFlags = {}

        flags:ForEach(function(_, element)
            local value = element:get() ---@type FS_LevelSpawnPointsData
            local levelName = value.LevelAssetName_7_D872F94549A7C2601ECF70AC3C4BAB27:ToString()

            if currentFlags[levelName] == nil then
                currentFlags[levelName] = {}
            end

            local points = value.SpawnPointTags_3_511D41A44873049B1F83559F7CCBA8D7 ---@type TArray<FGameplayTag>
            points:ForEach(function(_, point)
                local tag = point:get() ---@type FGameplayTag
                local tagname = tag.TagName:ToString()
                local last = tagname:match("([^%.]+)$")

                if not Contains(currentFlags[levelName], last) then
                    table.insert(currentFlags[levelName], last)
                end
            end)
        end)

        -- Send to AP server (only operation, no storage)
        local operation = {
            operation = "update",
            value = currentFlags
        }
        
        if Archipelago:IsConnected() then
            local playerInfo = Archipelago:GetClient():GetPlayerInfo()
            Archipelago:GetClient():SetDataStorage(
                playerInfo.number .. "-coe33-flags",
                currentFlags,
                false,
                {operation}
            )
        end

        -- Update party and characters
        -- Characters:EnableCharactersInCollectionOnlyUnlocked()
        Characters:ModifyPartyIfNeeded()
        Characters:ModifyCollectionIfNeeded()
        Capacities:ToggleFreeAimIfNeeded()
        Capacities:TogglePaintBreakIfNeeded()

        local lastReceived = Storage:Get("lastReceivedItemIndex")
        Storage:Set("lastSavedItemIndex", lastReceived)
        Storage:Update("SaveHooks:SaveGameToFile")
        Storage:Flush()
    end
end

function SaveHooks:SaveNotificationUI()
    return function(ctx)
        if not RuntimeState.change_save_icon then return end
        local a = ctx:get() ---@cast a UWBP_FullScreenNotificationContainer_C

        local random_string = Utils.TableHelper.GetRandomElement(CONSTANTS.GAME.SAVE_NOTIFICATION)
        a.WBP_SaveGameNotification.TextBlock_SaveInProgress:SetText(FText(random_string))

        local texture = ClientBP:GetSaveIconTexture()
        if texture ~= nil then
            a.WBP_SaveGameNotification.Image_CircleDot:SetBrushFromTexture(texture, false)
        end
    end
end

function SaveHooks:AddNamedID()
    return function(ctx, ids)
        local ctx = ctx:get() ---@type UBP_jRPG_GI_Custom_C
        local namedID = ids:get() ---@type TArray<UNamedID>

        namedID:ForEach(function (index, element)
            local value = element:get() ---@type UNamedID
            local name = value.Name:ToString()

            local wanted = RuntimeState.named_ids_to_write[name]
            if wanted ~= nil then
                ctx:WritePersistentFlag(value, wanted)
                RuntimeState:ClearNamedIdWrite(name)
            end
        end)
   end
end

function SaveHooks:SetSpringMeadowsSpawnpointWhenNewSave()
    return function(_, _, LevelAssetName, SpawnPointTag)
        LevelAssetName:set(FName(Regions.BY_AP_NAME["Spring Meadows"].asset))
        local spawnpoint = SpawnPointTag:get() ---@cast spawnpoint FGameplayTag
        spawnpoint.TagName = FName("Level.SpawnPoint.SpringMeadows.Entry")
        
        Storage:Reset()
        ItemsHandler.queue = {}

        RuntimeState.needs_new_game_setup = true
        Logger:info("Starting a new save...")
    end
end

function SaveHooks:OnSaveLoaded() 
    return function()
        if not Storage:Get("initialized") then return end

        Logger:info("Save loaded, rollback to last saved item index")
        ItemsHandler:RollbackToLastSave()
        Archipelago.waitingForSync = true
    end
end

return SaveHooks