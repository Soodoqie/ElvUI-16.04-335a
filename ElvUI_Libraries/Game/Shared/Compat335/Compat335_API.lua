-- Compat335_API.lua: Modern C_* namespaces, Group/Unit/CombatLog shims for WoW 3.3.5a
-- Preserves Blizzard 3.3.5a globals (never breaks UnitGroupRolesAssigned/UnitCastingInfo for Blizzard UI).

local _G = _G
local type, pairs, ipairs, next, select = type, pairs, ipairs, next, select
local tonumber, tostring, pcall, unpack = tonumber, tostring, pcall, unpack
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local format, gsub, strmatch, strfind, strsub, strbyte, strchar =
	string.format, string.gsub, string.match, string.find, string.sub, string.byte, string.char
local tinsert, tconcat, wipe = table.insert, table.concat, wipe

local Compat = _G.ElvUI_Compat335 or {}
_G.ElvUI_Compat335 = Compat

-- Safe partial-table merger: WoW-Prime SharedXML pre-defines partial C_* tables (e.g. C_CVar, C_SpellBook, C_CreatureInfo).
-- Always preserve any existing native functions while filling in missing modern methods!
local function mergeNS(name, methods, addFallbackMT)
	local t = _G[name]
	if type(t) ~= 'table' then
		t = {}
		_G[name] = t
	end
	if type(methods) == 'table' then
		for k, v in pairs(methods) do
			if t[k] == nil then
				t[k] = v
			end
		end
	end
	if addFallbackMT and not getmetatable(t) then
		setmetatable(t, {
			__index = function()
				return function() return nil end
			end,
		})
	end
	return t
end
Compat.MergeNamespace = mergeNS

-------------------------------------------------------------------------------
-- 1. Safe Role & Castbar Adapters (keep Blizzard 3.3.5a globals intact!)
-------------------------------------------------------------------------------
-- In 3.3.5a, native UnitGroupRolesAssigned(unit) returns 3 booleans: isTank, isHealer, isDamage.
-- ElvUI 16.04 / oUF 12.x expects string: 'TANK' | 'HEALER' | 'DAMAGER' | 'NONE'.
do
	local nativeRoleFn = _G.UnitGroupRolesAssigned
	function Compat.UnitGroupRolesAssigned(unit)
		if not unit or not nativeRoleFn then return 'NONE' end
		local r1, r2, r3 = nativeRoleFn(unit)
		if type(r1) == 'string' then
			return r1
		end
		if r1 then return 'TANK' end
		if r2 then return 'HEALER' end
		if r3 then return 'DAMAGER' end
		return 'NONE'
	end
end

-- In 3.3.5a, UnitCastingInfo returns nameSubtext as arg #2 (Wrath Classic omits it).
do
	function Compat.UnitCastingInfo(unit)
		local nativeCast = _G.UnitCastingInfo
		if not nativeCast then return end
		local name, _, text, texture, startTime, endTime, isTradeSkill, castID, notInterruptible = nativeCast(unit)
		if not name then return end
		return name, text, texture, startTime, endTime, isTradeSkill, castID, notInterruptible, nil
	end
	function Compat.UnitChannelInfo(unit)
		local nativeChannel = _G.UnitChannelInfo
		if not nativeChannel then return end
		local name, _, text, texture, startTime, endTime, isTradeSkill, notInterruptible = nativeChannel(unit)
		if not name then return end
		return name, text, texture, startTime, endTime, isTradeSkill, notInterruptible, nil
	end
end

-------------------------------------------------------------------------------
-- 2. Group, Raid, Unit & Environment Global Shims (missing in 3.3.5a)
-------------------------------------------------------------------------------
if not _G.IsInRaid then
	local GetNumRaidMembers = _G.GetNumRaidMembers
	function _G.IsInRaid()
		return (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0
	end
end

if not _G.IsInGroup then
	local GetNumRaidMembers = _G.GetNumRaidMembers
	local GetNumPartyMembers = _G.GetNumPartyMembers
	function _G.IsInGroup()
		return ((GetNumRaidMembers and GetNumRaidMembers() or 0) > 0)
			or ((GetNumPartyMembers and GetNumPartyMembers() or 0) > 0)
	end
end

if not _G.GetNumGroupMembers then
	local GetNumRaidMembers = _G.GetNumRaidMembers
	local GetNumPartyMembers = _G.GetNumPartyMembers
	function _G.GetNumGroupMembers()
		local raid = GetNumRaidMembers and GetNumRaidMembers() or 0
		if raid > 0 then return raid end
		local party = GetNumPartyMembers and GetNumPartyMembers() or 0
		return party > 0 and (party + 1) or 0
	end
end

if not _G.GetNumSubgroupMembers then
	local GetNumPartyMembers = _G.GetNumPartyMembers
	function _G.GetNumSubgroupMembers()
		return GetNumPartyMembers and GetNumPartyMembers() or 0
	end
end

if not _G.UnitIsGroupLeader then
	local UnitIsPartyLeader = _G.UnitIsPartyLeader
	local IsRaidLeader = _G.IsRaidLeader
	local IsPartyLeader = _G.IsPartyLeader
	local UnitIsUnit = _G.UnitIsUnit
	local GetRaidRosterInfo = _G.GetRaidRosterInfo
	local GetNumRaidMembers = _G.GetNumRaidMembers
	function _G.UnitIsGroupLeader(unit)
		if not unit then return false end
		if UnitIsUnit and UnitIsUnit(unit, 'player') then
			if (GetNumRaidMembers and GetNumRaidMembers() or 0) > 0 then
				return IsRaidLeader and IsRaidLeader() and true or false
			end
			return IsPartyLeader and IsPartyLeader() and true or false
		end
		local raidNum = GetNumRaidMembers and GetNumRaidMembers() or 0
		if raidNum > 0 and GetRaidRosterInfo then
			for i = 1, raidNum do
				if UnitIsUnit and UnitIsUnit(unit, 'raid' .. i) then
					local _, rank = GetRaidRosterInfo(i)
					return rank == 2
				end
			end
		end
		return UnitIsPartyLeader and UnitIsPartyLeader(unit) and true or false
	end
end
if not _G.UnitLeadsAnyGroup then
	_G.UnitLeadsAnyGroup = _G.UnitIsGroupLeader
end
if not _G.FCF_GetNumActiveChatFrames then
	function _G.FCF_GetNumActiveChatFrames()
		local count = 0
		for i = 1, (_G.NUM_CHAT_WINDOWS or 10) do
			local f = _G['ChatFrame' .. i]
			if f and (f.isDocked or (f.IsShown and f:IsShown())) then
				count = count + 1
			end
		end
		return count > 0 and count or 1
	end
end

if not _G.UnitIsGroupAssistant then
	local IsRaidOfficer = _G.IsRaidOfficer
	local UnitIsUnit = _G.UnitIsUnit
	local GetRaidRosterInfo = _G.GetRaidRosterInfo
	local GetNumRaidMembers = _G.GetNumRaidMembers
	function _G.UnitIsGroupAssistant(unit)
		if not unit then return false end
		if UnitIsUnit and UnitIsUnit(unit, 'player') then
			return IsRaidOfficer and IsRaidOfficer() and true or false
		end
		local raidNum = GetNumRaidMembers and GetNumRaidMembers() or 0
		if raidNum > 0 and GetRaidRosterInfo then
			for i = 1, raidNum do
				if UnitIsUnit and UnitIsUnit(unit, 'raid' .. i) then
					local _, rank = GetRaidRosterInfo(i)
					return rank == 1
				end
			end
		end
		return false
	end
end

if not _G.UnitFullName then
	local UnitName = _G.UnitName
	function _G.UnitFullName(unit)
		if not UnitName then return nil, nil end
		local name, realm = UnitName(unit)
		if name and (not realm or realm == '') then
			realm = _G.GetNormalizedRealmName and _G.GetNormalizedRealmName() or ''
		end
		return name, realm
	end
end

if not _G.UnitNameUnmodified then
	_G.UnitNameUnmodified = _G.UnitName
end

if not _G.UnitClassBase then
	local UnitClass = _G.UnitClass
	function _G.UnitClassBase(unit)
		if not UnitClass then return nil end
		local _, classFile = UnitClass(unit)
		return classFile
	end
end

if not _G.ChatFrameUtil then
	_G.ChatFrameUtil = {
		ActivateChat = function(editBox) if _G.ChatEdit_ActivateChat then return _G.ChatEdit_ActivateChat(editBox) end end,
		OpenChat = function(text, chatFrame, desiredCursorPosition) if _G.ChatFrame_OpenChat then return _G.ChatFrame_OpenChat(text, chatFrame) end end,
		ChooseBoxForSend = function(chatFrame)
			if _G.ChatEdit_ChooseBoxForSend then return _G.ChatEdit_ChooseBoxForSend(chatFrame) end
			return (chatFrame and chatFrame.editBox) or _G.ChatFrame1EditBox or _G.ChatFrameEditBox
		end,
		GetActiveWindow = function() return _G.ChatEdit_GetActiveWindow and _G.ChatEdit_GetActiveWindow() end,
		GetLastActiveWindow = function() return _G.ChatEdit_GetLastActiveWindow and _G.ChatEdit_GetLastActiveWindow() end,
		SetLastActiveWindow = function(editBox) if _G.ChatEdit_SetLastActiveWindow then return _G.ChatEdit_SetLastActiveWindow(editBox) end end,
		SetLastTellTarget = function(target, chatType) if _G.ChatEdit_SetLastTellTarget then return _G.ChatEdit_SetLastTellTarget(target, chatType) end end,
		FocusActiveWindow = function()
			local eb = _G.ChatEdit_GetActiveWindow and _G.ChatEdit_GetActiveWindow()
			if eb and eb.SetFocus then eb:SetFocus() end
		end,
		InsertLink = function(text)
			if _G.ChatEdit_InsertLink then return _G.ChatEdit_InsertLink(text) end
			return false
		end,
		SendTell = function(name, chatFrame)
			if _G.ChatFrame_SendTell then return _G.ChatFrame_SendTell(name, chatFrame) end
		end,
		SendBNetTell = function() end,
		AddMessageEventFilter = function(event, filter)
			if _G.ChatFrame_AddMessageEventFilter then return _G.ChatFrame_AddMessageEventFilter(event, filter) end
		end,
		RemoveMessageEventFilter = function(event, filter)
			if _G.ChatFrame_RemoveMessageEventFilter then return _G.ChatFrame_RemoveMessageEventFilter(event, filter) end
		end,
		GetMessageEventFilters = function(event)
			return _G.ChatFrame_GetMessageEventFilters and _G.ChatFrame_GetMessageEventFilters(event)
		end,
		ProcessMessageEventFilters = function(chatFrame, event, arg1, ...)
			local filters = _G.ChatFrame_GetMessageEventFilters and _G.ChatFrame_GetMessageEventFilters(event)
			if filters then
				local args = { arg1, ... }
				for _, filterFunc in next, filters do
					local filtered, new1 = filterFunc(chatFrame, event, unpack(args))
					if filtered then return true end
					if new1 ~= nil then args[1] = new1 end
				end
				return false, unpack(args)
			end
			return false, arg1, ...
		end,
		GetChatCategory = function(chatType)
			if _G.Chat_GetChatCategory then return _G.Chat_GetChatCategory(chatType) end
			return chatType
		end,
		ShouldColorChatByClass = function(chatTypeInfo)
			return chatTypeInfo and chatTypeInfo.colorNameByClass and true or false
		end,
		ResolvePrefixedChannelName = function(communityChannel) return communityChannel end,
		CanChatGroupPerformExpressionExpansion = function() return false end,
		GetMentorChannelStatus = function() return 0 end,
		GetMobileEmbeddedTexture = function() return '' end,
		HandleCautionaryChatMessage = function() end,
		FormatDiscordMessage = function(_, msg) return msg end,
		DiscordNameColorize = function(name) return name end,
	}
end

if not _G.MapUtil then
	_G.MapUtil = {
		GetMapParentInfo = function(mapID, mapType)
			return _G.C_Map and _G.C_Map.GetMapInfo(mapID)
		end,
		GetDisplayableMapForPlayer = function()
			return _G.GetCurrentMapAreaID and _G.GetCurrentMapAreaID() or 0
		end,
	}
end

if not _G.UnitGetIncomingHeals then
	function _G.UnitGetIncomingHeals() return 0 end
end
if not _G.UnitGetTotalAbsorbs then
	function _G.UnitGetTotalAbsorbs() return 0 end
end
if not _G.UnitGetTotalHealAbsorbs then
	function _G.UnitGetTotalHealAbsorbs() return 0 end
end
if not _G.UnitPhaseReason then
	function _G.UnitPhaseReason() return nil end
end
if not _G.UnitInPhase then
	function _G.UnitInPhase() return true end
end
if not _G.UnitInOtherParty then
	function _G.UnitInOtherParty() return false end
end
if not _G.UnitIsWildBattlePet then
	function _G.UnitIsWildBattlePet() return false end
end
if not _G.UnitIsBattlePetCompanion then
	function _G.UnitIsBattlePetCompanion() return false end
end
if not _G.UnitIsGameObject then
	function _G.UnitIsGameObject() return false end
end
if not _G.BNConnected then
	function _G.BNConnected() return false end
end
if not _G.UnitEffectiveLevel then
	_G.UnitEffectiveLevel = _G.UnitLevel
end
if not _G.GetCreatureDifficultyColor then
	_G.GetCreatureDifficultyColor = _G.GetQuestDifficultyColor or _G.GetDifficultyColor or function() return { r = 1, g = 1, b = 0 } end
end
if not _G.UnitIsTapDenied then
	local UnitIsTapped = _G.UnitIsTapped
	local UnitIsTappedByPlayer = _G.UnitIsTappedByPlayer
	local UnitIsTappedByAllThreatList = _G.UnitIsTappedByAllThreatList
	function _G.UnitIsTapDenied(unit)
		if not UnitIsTapped or not UnitIsTapped(unit) then return false end
		if UnitIsTappedByPlayer and UnitIsTappedByPlayer(unit) then return false end
		if UnitIsTappedByAllThreatList and UnitIsTappedByAllThreatList(unit) then return false end
		return true
	end
end
if not _G.UnitIsBattlePet then
	function _G.UnitIsBattlePet() return false end
end
if not _G.UnitIsPVPSanctuary then
	function _G.UnitIsPVPSanctuary() return false end
end
if not _G.IsUnitModelReadyForUI then
	function _G.IsUnitModelReadyForUI() return true end
end
if not _G.UnitHasIncomingResurrection then
	function _G.UnitHasIncomingResurrection() return false end
end
if not _G.EJ_GetNumTiers then
	function _G.EJ_GetNumTiers() return 0 end
end
if not _G.EJ_SelectTier then
	function _G.EJ_SelectTier() end
end
if not _G.EJ_GetInstanceByIndex then
	function _G.EJ_GetInstanceByIndex() return nil end
end
if not _G.IsEncounterInProgress then
	function _G.IsEncounterInProgress() return false end
end
if not _G.GetCurrentRegion then
	function _G.GetCurrentRegion() return 3 end -- EU default for ruRU
end
if not _G.GetCurrentRegionName then
	function _G.GetCurrentRegionName() return 'EU' end
end

if not _G.IsXPUserDisabled then
	function _G.IsXPUserDisabled() return false end
end
if not _G.IsEveryoneAssistant then
	function _G.IsEveryoneAssistant() return false end
end
if not _G.IsRestrictedAccount then
	function _G.IsRestrictedAccount() return false end
end
if not _G.IsTrialAccount then
	function _G.IsTrialAccount() return false end
end
if not _G.IsVeteranTrialAccount then
	function _G.IsVeteranTrialAccount() return false end
end
if not _G.IsPlayerAtEffectiveMaxLevel then
	function _G.IsPlayerAtEffectiveMaxLevel()
		return (_G.UnitLevel and _G.UnitLevel('player') or 0) >= 80
	end
end
if not _G.IsLevelAtEffectiveMaxLevel then
	function _G.IsLevelAtEffectiveMaxLevel(level)
		return (level or 0) >= 80
	end
end
if not _G.SetUIPanelAttribute then
	function _G.SetUIPanelAttribute(frame, name, value)
		if frame and _G.UIPanelWindows then
			local fName = frame.GetName and frame:GetName()
			if fName and _G.UIPanelWindows[fName] then
				_G.UIPanelWindows[fName][name] = value
			end
		end
	end
end
if not _G.ClearPetActionHighlightMarks then
	function _G.ClearPetActionHighlightMarks() end
end

-- Dungeon & Raid Difficulty IDs (Wrath 3.3.5a GetDungeonDifficulty 1=5N,2=5H; GetRaidDifficulty 1=10N,2=25N,3=10H,4=25H)
if not _G.GetDungeonDifficultyID then
	function _G.GetDungeonDifficultyID()
		local d = _G.GetDungeonDifficulty and _G.GetDungeonDifficulty() or 1
		return d == 2 and 2 or 1
	end
end
if not _G.SetDungeonDifficultyID then
	function _G.SetDungeonDifficultyID(id)
		if _G.SetDungeonDifficulty then _G.SetDungeonDifficulty(id == 2 and 2 or 1) end
	end
end
if not _G.GetRaidDifficultyID then
	local MAP_335_TO_ID = { [1] = 3, [2] = 4, [3] = 5, [4] = 6 }
	function _G.GetRaidDifficultyID()
		local d = _G.GetRaidDifficulty and _G.GetRaidDifficulty() or 1
		return MAP_335_TO_ID[d] or 3
	end
end
if not _G.SetRaidDifficultyID then
	local MAP_ID_TO_335 = { [3] = 1, [4] = 2, [5] = 3, [6] = 4, [14] = 1, [15] = 3 }
	function _G.SetRaidDifficultyID(id)
		if _G.SetRaidDifficulty then _G.SetRaidDifficulty(MAP_ID_TO_335[id] or 1) end
	end
end
if not _G.GetLegacyRaidDifficultyID then
	_G.GetLegacyRaidDifficultyID = _G.GetRaidDifficultyID
end
if not _G.SetLegacyRaidDifficultyID then
	_G.SetLegacyRaidDifficultyID = _G.SetRaidDifficultyID
end
if not _G.GetDifficultyInfo then
	local DIFF_INFO = {
		[1] = { 'Normal', 'party', false, false, false, false, 5 },
		[2] = { 'Heroic', 'party', true, false, false, false, 5 },
		[3] = { '10 Player', 'raid', false, false, false, false, 10 },
		[4] = { '25 Player', 'raid', false, false, false, false, 25 },
		[5] = { '10 Player (Heroic)', 'raid', true, false, false, false, 10 },
		[6] = { '25 Player (Heroic)', 'raid', true, false, false, false, 25 },
		[14] = { 'Normal', 'raid', false, false, false, false, 25 },
		[15] = { 'Heroic', 'raid', true, false, false, false, 25 },
	}
	function _G.GetDifficultyInfo(id)
		local info = DIFF_INFO[id]
		if info then return unpack(info) end
		return 'Normal', 'party', false, false, false, false, 5
	end
end
if not _G.Sound_GameSystem_GetNumOutputDrivers then
	function _G.Sound_GameSystem_GetNumOutputDrivers() return 0 end
end
if not _G.Sound_GameSystem_GetOutputDriverNameByIndex then
	function _G.Sound_GameSystem_GetOutputDriverNameByIndex() return 'Default' end
end
if not _G.Sound_GameSystem_RestartSoundSystem then
	function _G.Sound_GameSystem_RestartSoundSystem() end
end

if not _G.GetPhysicalScreenSize then
	local GetCVar = _G.GetCVar
	local GetScreenWidth = _G.GetScreenWidth
	local GetScreenHeight = _G.GetScreenHeight
	function _G.GetPhysicalScreenSize()
		local res = GetCVar and GetCVar('gxResolution')
		if type(res) == 'string' then
			local w, h = strmatch(res, '(%d+)x(%d+)')
			w, h = tonumber(w), tonumber(h)
			if w and h and w > 0 and h > 0 then
				return w, h
			end
		end
		return (GetScreenWidth and floor(GetScreenWidth() + 0.5)) or 1920,
			(GetScreenHeight and floor(GetScreenHeight() + 0.5)) or 1080
	end
end

if not _G.GetActiveSpecGroup then
	_G.GetActiveSpecGroup = function()
		return _G.GetActiveTalentGroup and _G.GetActiveTalentGroup() or 1
	end
end
if not _G.GetNumSpecGroups then
	_G.GetNumSpecGroups = function()
		return _G.GetNumTalentGroups and _G.GetNumTalentGroups() or 1
	end
end
if not _G.GetSpecialization then
	function _G.GetSpecialization()
		if not _G.GetNumTalentTabs or not _G.GetTalentTabInfo then return 1 end
		local bestTab, bestPoints = 1, -1
		local numTabs = _G.GetNumTalentTabs() or 0
		for i = 1, numTabs do
			local _, _, points = _G.GetTalentTabInfo(i)
			if points and points > bestPoints then
				bestPoints = points
				bestTab = i
			end
		end
		return bestTab
	end
end
if not _G.GetSpecializationInfo then
	function _G.GetSpecializationInfo(specIndex)
		if not specIndex or not _G.GetTalentTabInfo then return nil end
		local name, icon, points, bg = _G.GetTalentTabInfo(specIndex)
		if not name then return nil end
		return specIndex, name, '', icon, 'DAMAGER', false, nil
	end
end
if not _G.GetNumSpecializations then
	function _G.GetNumSpecializations()
		return _G.GetNumTalentTabs and _G.GetNumTalentTabs() or 3
	end
end

if not _G.GetDetailedItemLevelInfo then
	local GetItemInfo = _G.GetItemInfo
	function _G.GetDetailedItemLevelInfo(item)
		if not item or not GetItemInfo then return nil end
		local _, _, _, ilvl = GetItemInfo(item)
		return ilvl, false, ilvl
	end
end

if not _G.GetItemInfoInstant then
	local GetItemInfo = _G.GetItemInfo
	function _G.GetItemInfoInstant(item)
		if not item then return nil end
		local id = tonumber(item)
		if not id and type(item) == 'string' then
			id = tonumber(strmatch(item, 'item:(%d+)'))
		end
		local _, _, _, _, _, itemType, itemSubType, _, equipLoc, icon = GetItemInfo and GetItemInfo(item)
		return id, itemType, itemSubType, equipLoc, icon, nil, nil
	end
end

if not _G.GetItemClassInfo then
	local CLASS_NAMES = {
		[0] = 'Consumable', [1] = 'Container', [2] = 'Weapon', [3] = 'Gem',
		[4] = 'Armor', [5] = 'Reagent', [6] = 'Projectile', [7] = 'Trade Goods',
		[9] = 'Recipe', [11] = 'Quiver', [12] = 'Quest', [13] = 'Key',
		[15] = 'Miscellaneous', [16] = 'Glyph',
	}
	function _G.GetItemClassInfo(classID)
		return CLASS_NAMES[classID] or ''
	end
end
if not _G.GetItemSubClassInfo then
	function _G.GetItemSubClassInfo() return '' end
end

-------------------------------------------------------------------------------
-- 3. CombatLogGetCurrentEventInfo (translates 3.3.5a 8-arg header -> 11-arg)
-------------------------------------------------------------------------------
do
	local currentArgs = {}
	local currentCount = 0
	local clFrame = _G.CreateFrame and _G.CreateFrame('Frame', 'ElvUI_Compat335_CombatLogFrame')
	if clFrame then
		clFrame:RegisterEvent('COMBAT_LOG_EVENT_UNFILTERED')
		clFrame:SetScript('OnEvent', function(_, _, timestamp, subevent, srcGUID, srcName, srcFlags, dstGUID, dstName, dstFlags, ...)
			wipe(currentArgs)
			currentArgs[1] = timestamp
			currentArgs[2] = subevent
			currentArgs[3] = false -- hideCaster
			currentArgs[4] = srcGUID
			currentArgs[5] = srcName
			currentArgs[6] = srcFlags
			currentArgs[7] = 0 -- sourceRaidFlags
			currentArgs[8] = dstGUID
			currentArgs[9] = dstName
			currentArgs[10] = dstFlags
			currentArgs[11] = 0 -- destRaidFlags
			local extra = select('#', ...)
			for i = 1, extra do
				currentArgs[11 + i] = select(i, ...)
			end
			currentCount = 11 + extra
		end)
	end

	if not _G.CombatLogGetCurrentEventInfo then
		function _G.CombatLogGetCurrentEventInfo()
			if currentCount > 0 then
				return unpack(currentArgs, 1, currentCount)
			end
		end
	end
	do
		mergeNS('C_CombatLog', {
			GetCurrentEventInfo = _G.CombatLogGetCurrentEventInfo,
		})
	end
end

-------------------------------------------------------------------------------
-- 4. Core C_* Namespaces (Real 3.3.5a Polyfills)
-------------------------------------------------------------------------------

-- C_AddOns
do
	local GetAddOnInfo = _G.GetAddOnInfo
	local IsAddOnLoaded = _G.IsAddOnLoaded
	local LoadAddOn = _G.LoadAddOn
	local EnableAddOn = _G.EnableAddOn
	local DisableAddOn = _G.DisableAddOn
	local GetNumAddOns = _G.GetNumAddOns
	local GetAddOnMetadata = _G.GetAddOnMetadata
	local GetAddOnDependencies = _G.GetAddOnDependencies
	local IsAddOnLoadOnDemand = _G.IsAddOnLoadOnDemand
	mergeNS('C_AddOns', {
		IsAddOnLoaded = function(addon)
			if not IsAddOnLoaded then return false, false end
			local loaded = IsAddOnLoaded(addon)
			return loaded and true or false, loaded and true or false
		end,
		LoadAddOn = function(addon)
			if not LoadAddOn then return false, 'MISSING' end
			return LoadAddOn(addon)
		end,
		EnableAddOn = function(addon)
			if EnableAddOn then return EnableAddOn(addon) end
		end,
		DisableAddOn = function(addon)
			if DisableAddOn then return DisableAddOn(addon) end
		end,
		GetNumAddOns = function()
			return GetNumAddOns and GetNumAddOns() or 0
		end,
		GetAddOnInfo = function(addon)
			if not GetAddOnInfo then return end
			return GetAddOnInfo(addon)
		end,
		GetAddOnMetadata = function(addon, field)
			return GetAddOnMetadata and GetAddOnMetadata(addon, field) or nil
		end,
		GetAddOnEnableState = function(addon)
			if not GetAddOnInfo then return 0 end
			local _, _, _, enabled = GetAddOnInfo(addon)
			return enabled and 2 or 0
		end,
		GetAddOnDependencies = function(addon)
			if GetAddOnDependencies then return GetAddOnDependencies(addon) end
		end,
		GetAddOnOptionalDependencies = function() return end,
		IsAddOnLoadOnDemand = function(addon)
			return IsAddOnLoadOnDemand and IsAddOnLoadOnDemand(addon) and true or false
		end,
		DoesAddOnExist = function(addon)
			local name = GetAddOnInfo and GetAddOnInfo(addon)
			return name ~= nil
		end,
		SaveAddOns = function() end,
	})
end

-- C_CVar
do
	local GetCVar = _G.GetCVar
	local SetCVar = _G.SetCVar
	local GetCVarBool = _G.GetCVarBool
	local GetCVarDefault = _G.GetCVarDefault
	mergeNS('C_CVar', {
		GetCVar = function(name)
			if not GetCVar or not name then return nil end
			local ok, val = pcall(GetCVar, name)
			return ok and val or nil
		end,
		SetCVar = function(name, value, scriptCVar)
			if not SetCVar or not name then return false end
			local ok, res = pcall(SetCVar, name, value, scriptCVar)
			return ok and res or false
		end,
		GetCVarBool = function(name)
			if not name then return false end
			if GetCVarBool then
				local ok, val = pcall(GetCVarBool, name)
				return ok and val and true or false
			end
			if GetCVar then
				local ok, v = pcall(GetCVar, name)
				return ok and (v == '1' or v == 1 or v == true) or false
			end
			return false
		end,
		GetCVarDefault = function(name)
			if not GetCVarDefault or not name then return nil end
			local ok, val = pcall(GetCVarDefault, name)
			return ok and val or nil
		end,
		RegisterCVar = function(name, value)
			if _G.RegisterCVar and name then return pcall(_G.RegisterCVar, name, value) end
		end,
	})
end

-- C_ClassColor
do
	local cache = {}
	mergeNS('C_ClassColor', {
		GetClassColor = function(className)
			if not className then return nil end
			if cache[className] then return cache[className] end
			local tbl = (_G.CUSTOM_CLASS_COLORS and _G.CUSTOM_CLASS_COLORS[className])
				or (_G.RAID_CLASS_COLORS and _G.RAID_CLASS_COLORS[className])
			if tbl then
				local col = _G.CreateColor(tbl.r, tbl.g, tbl.b, 1)
				cache[className] = col
				return col
			end
			return nil
		end,
	})
end

-- C_Spell
do
	local GetSpellInfo = _G.GetSpellInfo
	local GetSpellTexture = _G.GetSpellTexture
	local GetSpellCooldown = _G.GetSpellCooldown
	local GetSpellCount = _G.GetSpellCount
	local IsSpellInRange = _G.IsSpellInRange
	local IsUsableSpell = _G.IsUsableSpell
	local GetSpellLink = _G.GetSpellLink
	local PickupSpell = _G.PickupSpell
	mergeNS('C_Spell', {
		GetSpellInfo = function(spellIdentifier)
			if not spellIdentifier or not GetSpellInfo then return nil end
			local name, rank, icon, _, _, _, castTime, minRange, maxRange = GetSpellInfo(spellIdentifier)
			if not name then return nil end
			return {
				name = name,
				rank = rank,
				iconID = icon,
				originalIconID = icon,
				castTime = castTime or 0,
				minRange = minRange or 0,
				maxRange = maxRange or 0,
				spellID = type(spellIdentifier) == 'number' and spellIdentifier or nil,
			}
		end,
		GetSpellName = function(spellIdentifier)
			if not spellIdentifier or not GetSpellInfo then return nil end
			local name = GetSpellInfo(spellIdentifier)
			return name
		end,
		GetSpellTexture = function(spellIdentifier)
			if not spellIdentifier then return nil end
			if GetSpellTexture then
				local icon = GetSpellTexture(spellIdentifier)
				if icon then return icon, icon end
			end
			if GetSpellInfo then
				local _, _, icon = GetSpellInfo(spellIdentifier)
				return icon, icon
			end
		end,
		GetSpellCooldown = function(spellIdentifier)
			if not spellIdentifier or not GetSpellCooldown then return nil end
			local start, duration, enabled = GetSpellCooldown(spellIdentifier)
			if not start then return nil end
			return {
				startTime = start or 0,
				duration = duration or 0,
				isEnabled = (enabled == 1 or enabled == true),
				modRate = 1,
			}
		end,
		GetSpellCharges = function() return nil end,
		GetSpellCastCount = function(spellIdentifier)
			return GetSpellCount and GetSpellCount(spellIdentifier) or 0
		end,
		GetSpellDisplayCount = function(spellIdentifier)
			local c = GetSpellCount and GetSpellCount(spellIdentifier)
			return c and c > 0 and tostring(c) or ''
		end,
		IsSpellInRange = function(spellIdentifier, targetUnit)
			if not IsSpellInRange then return nil end
			local name = type(spellIdentifier) == 'number' and (GetSpellInfo and GetSpellInfo(spellIdentifier)) or spellIdentifier
			if not name then return nil end
			local r = IsSpellInRange(name, targetUnit)
			if r == 1 then return true elseif r == 0 then return false end
			return nil
		end,
		IsSpellUsable = function(spellIdentifier)
			if not IsUsableSpell then return false, false end
			return IsUsableSpell(spellIdentifier)
		end,
		GetSpellLink = function(spellIdentifier)
			return GetSpellLink and GetSpellLink(spellIdentifier) or nil
		end,
		GetSpellSubtext = function(spellIdentifier)
			if not GetSpellInfo then return '' end
			local _, rank = GetSpellInfo(spellIdentifier)
			return rank or ''
		end,
		GetSpellDescription = function() return '' end,
		DoesSpellExist = function(spellIdentifier)
			return GetSpellInfo and (GetSpellInfo(spellIdentifier) ~= nil) or false
		end,
		GetSpellPowerCost = function(spellIdentifier)
			if not GetSpellInfo then return {} end
			local _, _, _, cost, _, powerType = GetSpellInfo(spellIdentifier)
			if cost and cost > 0 then
				return { { cost = cost, minCost = cost, type = powerType or 0 } }
			end
			return {}
		end,
		PickupSpell = function(spellIdentifier)
			if PickupSpell then return PickupSpell(spellIdentifier) end
		end,
		IsCurrentSpell = function(spellIdentifier)
			return _G.IsCurrentSpell and _G.IsCurrentSpell(spellIdentifier) and true or false
		end,
		IsAutoRepeatSpell = function(spellIdentifier)
			return _G.IsAutoRepeatSpell and _G.IsAutoRepeatSpell(spellIdentifier) and true or false
		end,
		IsSpellPassive = function(spellIdentifier)
			return _G.IsPassiveSpell and _G.IsPassiveSpell(spellIdentifier) and true or false
		end,
	})
end

-- C_SpellBook
do
	local IsSpellKnown = _G.IsSpellKnown
	local GetSpellName = _G.GetSpellName
	local GetSpellBookItemName = _G.GetSpellBookItemName
	mergeNS('C_SpellBook', {
		IsSpellKnown = function(spellID, spellBank)
			if not IsSpellKnown then return false end
			return IsSpellKnown(spellID, spellBank == 1) and true or false
		end,
		IsSpellInSpellBook = function(spellID, spellBank)
			return IsSpellKnown and IsSpellKnown(spellID, spellBank == 1) and true or false
		end,
		GetSpellBookItemName = function(slot, bank)
			local bookType = (bank == 1 or bank == 'pet') and 'pet' or 'spell'
			if GetSpellBookItemName then return GetSpellBookItemName(slot, bookType) end
			if GetSpellName then return GetSpellName(slot, bookType) end
		end,
		GetSpellBookItemInfo = function(slot, bank)
			local bookType = (bank == 1 or bank == 'pet') and 'pet' or 'spell'
			local name, sub = _G.C_SpellBook.GetSpellBookItemName(slot, bookType)
			if not name then return nil end
			return { name = name, subName = sub, itemType = 0, actionID = slot, spellID = nil }
		end,
		FindSpellBookSlotForSpell = function() return nil end,
		GetNumSpellTabs = function() return _G.GetNumSpellTabs and _G.GetNumSpellTabs() or 0 end,
		GetSpellTabInfo = function(tabIndex)
			if not _G.GetSpellTabInfo then return nil end
			local name, icon, offset, numEntries = _G.GetSpellTabInfo(tabIndex)
			if not name then return nil end
			return { name = name, iconID = icon, itemIndexOffset = offset, numSpellBookItems = numEntries }
		end,
	})
end

-- C_Container
do
	local GetContainerNumSlots = _G.GetContainerNumSlots
	local GetContainerNumFreeSlots = _G.GetContainerNumFreeSlots
	local ContainerIDToInventoryID = _G.ContainerIDToInventoryID
	local GetContainerItemID = _G.GetContainerItemID
	local GetContainerItemLink = _G.GetContainerItemLink
	local GetContainerItemCooldown = _G.GetContainerItemCooldown
	local GetContainerItemInfo = _G.GetContainerItemInfo
	local PickupContainerItem = _G.PickupContainerItem
	local UseContainerItem = _G.UseContainerItem
	local SplitContainerItem = _G.SplitContainerItem
	local GetBagName = _G.GetBagName
	local insertLeftToRight = false
	local sortRightToLeft = false
	local currentItemSearch = ''
	local currentItemSearchLower = ''

	-- Simple UTF-8 Cyrillic + ASCII lowercase helper for 3.3.5a bag search
	local function lowerSearchStr(s)
		if type(s) ~= 'string' or s == '' then return '' end
		local out = string.lower(s)
		-- Cyrillic uppercase UTF-8: А-П (D0 90..9F -> D0 B0..BF), Р-Я (D0 A0..AF -> D1 80..8F), Ё (D0 81 -> D1 91)
		out = gsub(out, '\208\129', '\209\145')
		out = gsub(out, '\208([\144-\159])', function(c)
			return '\208' .. strchar(strbyte(c) + 32)
		end)
		out = gsub(out, '\208([\160-\175])', function(c)
			return '\209' .. strchar(strbyte(c) - 32)
		end)
		return out
	end

	mergeNS('C_Container', {
		SetItemSearch = function(query)
			if type(query) == 'string' then
				currentItemSearch = query
				currentItemSearchLower = lowerSearchStr(query)
			else
				currentItemSearch = ''
				currentItemSearchLower = ''
			end
		end,
		GetItemSearch = function()
			return currentItemSearch
		end,
		GetContainerNumSlots = function(bagID)
			return GetContainerNumSlots and GetContainerNumSlots(bagID) or 0
		end,
		GetContainerNumFreeSlots = function(bagID)
			if GetContainerNumFreeSlots then return GetContainerNumFreeSlots(bagID) end
			return 0, 0
		end,
		ContainerIDToInventoryID = function(bagID)
			return ContainerIDToInventoryID and ContainerIDToInventoryID(bagID)
		end,
		GetContainerItemID = function(bagID, slot)
			return GetContainerItemID and GetContainerItemID(bagID, slot)
		end,
		GetContainerItemLink = function(bagID, slot)
			return GetContainerItemLink and GetContainerItemLink(bagID, slot)
		end,
		GetContainerItemCooldown = function(bagID, slot)
			if GetContainerItemCooldown then return GetContainerItemCooldown(bagID, slot) end
			return 0, 0, 0
		end,
		GetContainerItemInfo = function(bagID, slot)
			if not GetContainerItemInfo then return nil end
			local icon, count, locked, quality, readable, lootable, link = GetContainerItemInfo(bagID, slot)
			if not icon then return nil end
			local itemID = GetContainerItemID and GetContainerItemID(bagID, slot)
			if not itemID and link then
				itemID = tonumber(strmatch(link, 'item:(%d+)'))
			end
			if (not quality or quality == -1) and link and _G.GetItemInfo then
				local _, _, q = _G.GetItemInfo(link)
				quality = q or quality
			end
			local isFiltered = false
			if currentItemSearchLower ~= '' then
				local itemName = link and strmatch(link, '%[([^%]]+)%]')
				if not itemName and link and _G.GetItemInfo then
					itemName = _G.GetItemInfo(link)
				end
				if not itemName then
					isFiltered = true
				else
					local lowered = lowerSearchStr(itemName)
					if not strfind(lowered, currentItemSearchLower, 1, true)
						and not strfind(itemName, currentItemSearch, 1, true) then
						isFiltered = true
					end
				end
			end
			return {
				iconFileID = icon,
				stackCount = count or 1,
				isLocked = locked and true or false,
				quality = quality,
				isReadable = readable and true or false,
				hasLoot = lootable and true or false,
				hyperlink = link,
				isFiltered = isFiltered,
				hasNoValue = false,
				itemID = itemID,
				isBound = false,
			}
		end,
		GetContainerItemQuestInfo = function(bagID, slot)
			if _G.GetContainerItemQuestInfo then
				local isQuest, questID, isActive = _G.GetContainerItemQuestInfo(bagID, slot)
				return { isQuestItem = isQuest and true or false, questID = questID, isActive = isActive and true or false }
			end
			return { isQuestItem = false, isActive = false }
		end,
		PickupContainerItem = function(bagID, slot)
			if PickupContainerItem then return PickupContainerItem(bagID, slot) end
		end,
		UseContainerItem = function(bagID, slot, target, reagentBank)
			if UseContainerItem then return UseContainerItem(bagID, slot, target) end
		end,
		SplitContainerItem = function(bagID, slot, amount)
			if SplitContainerItem then return SplitContainerItem(bagID, slot, amount) end
		end,
		GetBagName = function(bagID)
			return GetBagName and GetBagName(bagID) or ''
		end,
		GetBagSlotFlag = function() return false end,
		SetBagSlotFlag = function() end,
		SetInsertItemsLeftToRight = function(v) insertLeftToRight = v and true or false end,
		GetInsertItemsLeftToRight = function() return insertLeftToRight end,
		SetSortBagsRightToLeft = function(v) sortRightToLeft = v and true or false end,
		GetSortBagsRightToLeft = function() return sortRightToLeft end,
		SortBags = function() end,
		SortBankBags = function() end,
		GetContainerItemDurability = function(bagID, slot)
			if _G.GetContainerItemDurability then return _G.GetContainerItemDurability(bagID, slot) end
		end,
	})
end

-- C_Item
do
	local GetItemInfo = _G.GetItemInfo
	local GetItemCount = _G.GetItemCount
	local GetItemIcon = _G.GetItemIcon
	local GetItemQualityColor = _G.GetItemQualityColor
	local GetItemSpell = _G.GetItemSpell
	local GetItemCooldown = _G.GetItemCooldown
	local IsEquippedItem = _G.IsEquippedItem
	local IsCurrentItem = _G.IsCurrentItem
	local IsUsableItem = _G.IsUsableItem
	local IsEquippableItem = _G.IsEquippableItem
	local IsDressableItem = _G.IsDressableItem
	local IsItemInRange = _G.IsItemInRange
	local PickupItem = _G.PickupItem
	mergeNS('C_Item', {
		GetItemInfo = function(item) return GetItemInfo and GetItemInfo(item) end,
		GetItemInfoInstant = _G.GetItemInfoInstant,
		GetItemCount = function(item, includeBank, includeUses, includeReagentBank)
			return GetItemCount and GetItemCount(item, includeBank, includeUses) or 0
		end,
		GetItemQualityByID = function(item)
			if not item or not GetItemInfo then return nil end
			local _, _, quality = GetItemInfo(item)
			return quality
		end,
		GetItemIconByID = function(item)
			if GetItemIcon then return GetItemIcon(item) end
			if GetItemInfo then
				local _, _, _, _, _, _, _, _, _, icon = GetItemInfo(item)
				return icon
			end
		end,
		GetItemQualityColor = function(quality)
			if GetItemQualityColor then return GetItemQualityColor(quality or 1) end
			return 1, 1, 1, '|cffffffff'
		end,
		GetItemSpell = function(item) return GetItemSpell and GetItemSpell(item) end,
		GetItemCooldown = function(item)
			if GetItemCooldown then return GetItemCooldown(item) end
			return 0, 0, 0
		end,
		GetDetailedItemLevelInfo = _G.GetDetailedItemLevelInfo,
		GetItemClassInfo = _G.GetItemClassInfo,
		GetItemSubClassInfo = _G.GetItemSubClassInfo,
		GetItemStats = function(link, statTable)
			return _G.GetItemStats and _G.GetItemStats(link, statTable) or statTable or {}
		end,
		IsEquippedItem = function(item) return IsEquippedItem and IsEquippedItem(item) and true or false end,
		IsCurrentItem = function(item) return IsCurrentItem and IsCurrentItem(item) and true or false end,
		IsUsableItem = function(item)
			if IsUsableItem then return IsUsableItem(item) end
			return false, false
		end,
		IsEquippableItem = function(item) return IsEquippableItem and IsEquippableItem(item) and true or false end,
		IsDressableItem = function(item) return IsDressableItem and IsDressableItem(item) and true or false end,
		IsItemInRange = function(item, unit)
			if not IsItemInRange then return nil end
			local r = IsItemInRange(item, unit)
			if r == 1 then return true elseif r == 0 then return false end
			return nil
		end,
		PickupItem = function(item) if PickupItem then return PickupItem(item) end end,
		RequestLoadItemDataByID = function() end,
		GetItemInventoryTypeByID = function() return 0 end,
		DoesItemExist = function() return false end,
		IsBound = function() return false end,
		LockItem = function() end,
		UnlockItem = function() end,
		IsItemDataCachedByID = function(item)
			return GetItemInfo and (GetItemInfo(item) ~= nil) or false
		end,
	})
end

-- C_UnitAuras (maps 3.3.5a 11-return UnitAura -> modern AuraData table!)
do
	local HARMFUL_SLOT_OFFSET = 1000
	local instanceCache = setmetatable({}, { __mode = 'v' })
	local unitCaches = {}

	local function hashName(name)
		local h = 5381
		for i = 1, #name do
			h = (h * 33 + string.byte(name, i)) % 9999999
		end
		return h
	end

	local function makeAuraID(isHarmful, index, spellId, name)
		local slotTag = (isHarmful and 100 or 0) + (index % 100)
		local spellTag = (type(spellId) == 'number' and (spellId % 10000000)) or (type(name) == 'string' and hashName(name)) or 0
		return slotTag * 10000000 + spellTag
	end

	local function packAura(unit, index, filter)
		local unitAura = _G.UnitAura
		if not unit or not index or not unitAura then return nil end
		local name, _, icon, count, dispelName, duration, expirationTime, sourceUnit, isStealable, shouldConsolidate, spellId = unitAura(unit, index, filter)
		if not name then return nil end
		local isHarmful = (type(filter) == 'string' and strfind(filter, 'HARMFUL', 1, true) ~= nil)
		local auraID = makeAuraID(isHarmful, index, spellId, name)
		local data = {
			name = name,
			icon = icon,
			applications = count or 0,
			dispelName = dispelName,
			duration = duration or 0,
			expirationTime = expirationTime or 0,
			sourceUnit = sourceUnit,
			isStealable = isStealable and true or false,
			nameplateShowPersonal = false,
			spellId = spellId,
			canApplyAura = false,
			isBossAura = false,
			isFromPlayerOrPlayerPet = (sourceUnit == 'player' or sourceUnit == 'pet' or sourceUnit == 'vehicle'),
			nameplateShowAll = false,
			timeMod = 1,
			points = {},
			auraInstanceID = auraID,
			isHelpful = not isHarmful,
			isHarmful = isHarmful,
			isRaid = false,
			isNameplateOnly = false,
			_unit = unit,
			_index = index,
			_filter = filter or (isHarmful and 'HARMFUL' or 'HELPFUL'),
		}
		instanceCache[auraID] = data
		local uCache = unitCaches[unit]
		if not uCache then
			uCache = { HELPFUL = {}, HARMFUL = {} }
			unitCaches[unit] = uCache
		end
		uCache[isHarmful and 'HARMFUL' or 'HELPFUL'][auraID] = data
		return data
	end

	local function getCachedAura(unit, auraInstanceID)
		if not auraInstanceID then return nil end
		local uCache = unit and unitCaches[unit]
		if uCache then
			local found = uCache.HELPFUL[auraInstanceID] or uCache.HARMFUL[auraInstanceID]
			if found then return found end
		end
		return instanceCache[auraInstanceID]
	end

	mergeNS('C_UnitAuras', {
		GetAuraDataByIndex = function(unit, index, filter)
			return packAura(unit, index, filter)
		end,
		GetBuffDataByIndex = function(unit, index, filter)
			return packAura(unit, index, filter and ('HELPFUL|' .. filter) or 'HELPFUL')
		end,
		GetDebuffDataByIndex = function(unit, index, filter)
			return packAura(unit, index, filter and ('HARMFUL|' .. filter) or 'HARMFUL')
		end,
		GetAuraDataBySlot = function(unit, slot)
			if not unit or not slot then return nil end
			if slot > HARMFUL_SLOT_OFFSET then
				return packAura(unit, slot - HARMFUL_SLOT_OFFSET, 'HARMFUL')
			end
			return packAura(unit, slot, 'HELPFUL')
		end,
		GetAuraSlots = function(unit, filter, maxSlots)
			local unitAura = _G.UnitAura
			if not unit or not unitAura then return nil end
			local isHarmful = (type(filter) == 'string' and strfind(filter, 'HARMFUL', 1, true) ~= nil)
			local uCache = unitCaches[unit]
			if uCache then
				local bucket = uCache[isHarmful and 'HARMFUL' or 'HELPFUL']
				if bucket then
					for k in pairs(bucket) do bucket[k] = nil end
				end
			end
			local baseOffset = isHarmful and HARMFUL_SLOT_OFFSET or 0
			local slots = {}
			local i = 1
			while true do
				local name = unitAura(unit, i, filter)
				if not name then break end
				tinsert(slots, baseOffset + i)
				if maxSlots and #slots >= maxSlots then break end
				i = i + 1
			end
			return nil, unpack(slots)
		end,
		GetPlayerAuraBySpellID = function(spellID)
			if not spellID or not _G.UnitAura then return nil end
			for _, filter in ipairs({ 'HELPFUL', 'HARMFUL' }) do
				local i = 1
				while true do
					local data = packAura('player', i, filter)
					if not data then break end
					if data.spellId == spellID then return data end
					i = i + 1
				end
			end
			return nil
		end,
		GetAuraDataBySpellName = function(unit, spellName, filter)
			if not unit or not spellName or not _G.UnitAura then return nil end
			local i = 1
			while true do
				local data = packAura(unit, i, filter)
				if not data then break end
				if data.name == spellName then return data end
				i = i + 1
			end
			return nil
		end,
		GetAuraDataByAuraInstanceID = function(unit, auraInstanceID)
			return getCachedAura(unit, auraInstanceID)
		end,
		GetAuraApplicationDisplayCount = function(unit, auraInstanceID, minDisplay, maxDisplay)
			local data = getCachedAura(unit, auraInstanceID)
			local apps = data and data.applications or 0
			if apps < (minDisplay or 2) then return '' end
			if maxDisplay and apps > maxDisplay then return '*' end
			return tostring(apps)
		end,
		GetAuraDuration = function(unit, auraInstanceID)
			local data = getCachedAura(unit, auraInstanceID)
			if not data then return nil end
			return {
				start = (data.expirationTime or 0) - (data.duration or 0),
				duration = data.duration or 0,
				expirationTime = data.expirationTime or 0,
				GetRemainingDuration = function()
					local now = _G.GetTime and _G.GetTime() or 0
					return max(0, (data.expirationTime or 0) - now)
				end,
				IsZero = function() return (data.duration or 0) == 0 end,
			}
		end,
		GetAuraDispelTypeColor = function() return nil end,
		IsAuraFilteredOutByInstanceID = function(unit, auraInstanceID, filter)
			local data = getCachedAura(unit, auraInstanceID)
			if not data then return true end
			if not filter or filter == '' then return false end
			for token in string.gmatch(filter, '[^|%s]+') do
				if token == 'HELPFUL' then
					if not data.isHelpful then return true end
				elseif token == 'HARMFUL' then
					if not data.isHarmful then return true end
				elseif token == 'PLAYER' then
					if data.sourceUnit ~= 'player' and data.sourceUnit ~= 'vehicle' then return true end
				elseif token == 'RAID' then
					if not data.isRaid then return true end
				elseif token == 'CANCELABLE' then
					if not data.isHelpful then return true end
				elseif token == 'NOT_CANCELABLE' then
					if data.isHelpful then return true end
				elseif token == 'RAID_PLAYER_DISPELLABLE' then
					if not (data.isHarmful and data.dispelName and data.dispelName ~= '') then return true end
				elseif token == 'CROWD_CONTROL' or token == 'BIG_DEFENSIVE' or token == 'EXTERNAL_DEFENSIVE' or token == 'RAID_IN_COMBAT' or token == 'IMPORTANT' then
					return true
				end
			end
			return false
		end,
		WantsAlteredForm = function() return false end,
	})
end

-- C_ActionBar
do
	local GetActionInfo = _G.GetActionInfo
	local GetActionCooldown = _G.GetActionCooldown
	local GetActionCount = _G.GetActionCount
	local HasAction = _G.HasAction
	local IsUsableAction = _G.IsUsableAction
	local IsConsumableAction = _G.IsConsumableAction
	local IsStackableAction = _G.IsStackableAction
	mergeNS('C_ActionBar', {
		IsItemAction = function(slot)
			if not GetActionInfo then return false end
			local actionType = GetActionInfo(slot)
			return actionType == 'item'
		end,
		ShouldShowKeyring = function()
			return _G.HasKey and _G.HasKey() and true or false
		end,
		GetActionCooldownDuration = function(slot)
			if not GetActionCooldown then return nil end
			local start, duration = GetActionCooldown(slot)
			return { start = start or 0, duration = duration or 0 }
		end,
		GetActionDisplayCount = function(slot, maxDisplay)
			local count = GetActionCount and GetActionCount(slot) or 0
			if count <= 0 then return '' end
			if maxDisplay and count > maxDisplay then return '*' end
			return tostring(count)
		end,
		EnableActionRangeCheck = function() end,
		IsAssistedCombatAction = function() return false end,
		HasAssistedCombatActionButtons = function() return false end,
		IsEquippedGearOutfitAction = function() return false end,
		HasAction = function(slot) return HasAction and HasAction(slot) and true or false end,
		GetActionCharges = function() return nil end,
		IsHarmfulAction = function() return false end,
		IsHelpfulAction = function() return false end,
		IsUsableAction = function(slot)
			if IsUsableAction then return IsUsableAction(slot) end
			return false, false
		end,
		IsConsumableAction = function(slot) return IsConsumableAction and IsConsumableAction(slot) and true or false end,
		IsStackableAction = function(slot) return IsStackableAction and IsStackableAction(slot) and true or false end,
		FindSpellActionButtons = function() return {} end,
		HasOverrideActionBar = function() return false end,
		IsPossessBarVisible = function() return _G.PossessBarFrame and _G.PossessBarFrame:IsShown() and true or false end,
		GetOverrideBarIndex = function() return 11 end,
		GetVehicleBarIndex = function() return 11 end,
		GetTempShapeshiftBarIndex = function() return 11 end,
		GetBonusBarIndex = function() return 7 end,
		GetProfessionQualityInfo = function() return nil end,
	})
end
if not _G.HasOverrideActionBar then _G.HasOverrideActionBar = _G.C_ActionBar.HasOverrideActionBar end
if not _G.IsPossessBarVisible then _G.IsPossessBarVisible = _G.C_ActionBar.IsPossessBarVisible end
if not _G.GetOverrideBarIndex then _G.GetOverrideBarIndex = _G.C_ActionBar.GetOverrideBarIndex end
if not _G.GetVehicleBarIndex then _G.GetVehicleBarIndex = _G.C_ActionBar.GetVehicleBarIndex end
if not _G.GetTempShapeshiftBarIndex then _G.GetTempShapeshiftBarIndex = _G.C_ActionBar.GetTempShapeshiftBarIndex end
if not _G.GetBonusBarIndex then _G.GetBonusBarIndex = _G.C_ActionBar.GetBonusBarIndex end

-- C_ChatInfo
do
	local registeredPrefixes = {}
	mergeNS('C_ChatInfo', {
		SendChatMessage = function(msg, chatType, language, channel)
			if _G.SendChatMessage then
				return _G.SendChatMessage(msg, chatType, language, channel)
			end
		end,
		SendAddonMessage = function(prefix, message, chatType, target)
			if _G.SendAddonMessage then
				_G.SendAddonMessage(prefix, message, chatType, target)
				return true
			end
			return false
		end,
		SendAddonMessageLogged = function(prefix, message, chatType, target)
			if _G.SendAddonMessage then
				_G.SendAddonMessage(prefix, message, chatType, target)
				return true
			end
			return false
		end,
		RegisterAddonMessagePrefix = function(prefix)
			if prefix then registeredPrefixes[prefix] = true end
			return true
		end,
		IsAddonMessagePrefixRegistered = function(prefix)
			return prefix and registeredPrefixes[prefix] == true or false
		end,
		GetRegisteredAddonMessagePrefixes = function()
			local res = {}
			for k in pairs(registeredPrefixes) do tinsert(res, k) end
			return res
		end,
		IsTimerunningPlayer = function() return false end,
		IsChatLineCensored = function() return false end,
		GetChannelRuleset = function() return 0 end,
		GetChannelRulesetForChannelID = function() return 0 end,
		GetGeneralChannelID = function() return 1 end,
	})
end

-- C_QuestLog
do
	local GetNumQuestLogEntries = _G.GetNumQuestLogEntries
	local GetQuestLogTitle = _G.GetQuestLogTitle
	local GetQuestLink = _G.GetQuestLink
	local GetQuestLogSelection = _G.GetQuestLogSelection
	local SelectQuestLogEntry = _G.SelectQuestLogEntry
	mergeNS('C_QuestLog', {
		GetNumQuestLogEntries = function()
			if GetNumQuestLogEntries then return GetNumQuestLogEntries() end
			return 0, 0
		end,
		GetInfo = function(index)
			if not GetQuestLogTitle then return nil end
			local title, level, questTag, suggestedGroup, isHeader, isCollapsed, isComplete, isDaily, questID = GetQuestLogTitle(index)
			if not title then return nil end
			if not questID and GetQuestLink then
				local link = GetQuestLink(index)
				if link then questID = tonumber(strmatch(link, 'quest:(%d+)')) end
			end
			return {
				title = title,
				questLogIndex = index,
				questID = questID or 0,
				level = level or 0,
				difficultyLevel = level or 0,
				suggestedGroup = suggestedGroup or 0,
				frequency = isDaily and 1 or 0,
				isHeader = isHeader and true or false,
				isCollapsed = isCollapsed and true or false,
				isComplete = isComplete,
				isTask = false,
				isBounty = false,
				isStory = false,
				isScaling = false,
				isOnMap = false,
				hasLocalPOI = false,
				isHidden = false,
				isAutoComplete = false,
				overridesSortOrder = false,
				readyForTranslation = true,
			}
		end,
		GetQuestIDForLogIndex = function(index)
			local info = _G.C_QuestLog.GetInfo(index)
			return info and info.questID or 0
		end,
		GetLogIndexForQuestID = function(questID)
			if not questID or not GetNumQuestLogEntries then return nil end
			local num = GetNumQuestLogEntries() or 0
			for i = 1, num do
				local info = _G.C_QuestLog.GetInfo(i)
				if info and info.questID == questID then return i end
			end
			return nil
		end,
		GetSelectedQuest = function()
			local idx = GetQuestLogSelection and GetQuestLogSelection() or 0
			return idx > 0 and _G.C_QuestLog.GetQuestIDForLogIndex(idx) or 0
		end,
		SetSelectedQuest = function(questID)
			local idx = _G.C_QuestLog.GetLogIndexForQuestID(questID)
			if idx and SelectQuestLogEntry then SelectQuestLogEntry(idx) end
		end,
		ReadyForTurnIn = function(questID)
			local idx = _G.C_QuestLog.GetLogIndexForQuestID(questID)
			if not idx then return false end
			local info = _G.C_QuestLog.GetInfo(idx)
			return info and info.isComplete == 1 or false
		end,
		IsComplete = function(questID) return _G.C_QuestLog.ReadyForTurnIn(questID) end,
		IsQuestFlaggedCompleted = function() return false end,
		GetQuestObjectives = function() return {} end,
		GetTrivialRange = function() return 8 end,
		GetMaxNumQuestsCanAccept = function() return 25 end,
		GetNumQuestWatches = function() return _G.GetNumQuestWatches and _G.GetNumQuestWatches() or 0 end,
		GetQuestIDForQuestWatchIndex = function(i)
			local idx = _G.GetQuestIndexForWatch and _G.GetQuestIndexForWatch(i)
			return idx and _G.C_QuestLog.GetQuestIDForLogIndex(idx) or nil
		end,
		GetTitleForQuestID = function(questID)
			local idx = _G.C_QuestLog.GetLogIndexForQuestID(questID)
			local info = idx and _G.C_QuestLog.GetInfo(idx)
			return info and info.title or nil
		end,
	})
end

-- C_Reputation
do
	local GetNumFactions = _G.GetNumFactions
	local GetFactionInfo = _G.GetFactionInfo
	local GetWatchedFactionInfo = _G.GetWatchedFactionInfo
	local ExpandAllFactionHeaders = _G.ExpandAllFactionHeaders
	local CollapseAllFactionHeaders = _G.CollapseAllFactionHeaders
	local ExpandFactionHeader = _G.ExpandFactionHeader
	local CollapseFactionHeader = _G.CollapseFactionHeader

	local function buildFaction(index)
		if not GetFactionInfo then return nil end
		local name, desc, standingID, barMin, barMax, barValue, atWarWith, canToggleAtWar, isHeader, isCollapsed, hasRep, isWatched, isChild = GetFactionInfo(index)
		if not name then return nil end
		return {
			factionID = index,
			name = name,
			description = desc or '',
			reaction = standingID or 4,
			currentReactionThreshold = barMin or 0,
			nextReactionThreshold = barMax or 0,
			currentStanding = barValue or 0,
			atWarWith = atWarWith and true or false,
			canToggleAtWar = canToggleAtWar and true or false,
			isHeader = isHeader and true or false,
			isCollapsed = isCollapsed and true or false,
			isHeaderWithRep = hasRep and true or false,
			isWatched = isWatched and true or false,
			isChild = isChild and true or false,
			canSetInactive = true,
			hasBonusRepGain = false,
			isAccountWide = false,
		}
	end

	mergeNS('C_Reputation', {
		GetNumFactions = function() return GetNumFactions and GetNumFactions() or 0 end,
		GetFactionDataByIndex = buildFaction,
		GetFactionDataByID = function() return nil end,
		GetWatchedFactionData = function()
			if not GetWatchedFactionInfo then return nil end
			local name, reaction, barMin, barMax, barValue = GetWatchedFactionInfo()
			if not name then return nil end
			return {
				factionID = 0,
				name = name,
				reaction = reaction or 4,
				currentReactionThreshold = barMin or 0,
				nextReactionThreshold = barMax or 0,
				currentStanding = barValue or 0,
			}
		end,
		GetGuildFactionData = function() return nil end,
		ExpandAllFactionHeaders = function() if ExpandAllFactionHeaders then ExpandAllFactionHeaders() end end,
		CollapseAllFactionHeaders = function() if CollapseAllFactionHeaders then CollapseAllFactionHeaders() end end,
		ExpandFactionHeader = function(i) if ExpandFactionHeader then ExpandFactionHeader(i) end end,
		CollapseFactionHeader = function(i) if CollapseFactionHeader then CollapseFactionHeader(i) end end,
		IsFactionParagonForCurrentPlayer = function() return false end,
		GetFactionParagonInfo = function() return nil end,
		IsMajorFaction = function() return false end,
	})
end

-- C_SpecializationInfo
do
	mergeNS('C_SpecializationInfo', {
		GetSpecialization = _G.GetSpecialization,
		GetSpecializationInfo = _G.GetSpecializationInfo,
		GetActiveSpecGroup = _G.GetActiveSpecGroup,
		SetActiveSpecGroup = function(group)
			if _G.SetActiveTalentGroup then return _G.SetActiveTalentGroup(group) end
		end,
		GetNumSpecGroups = _G.GetNumSpecGroups,
		GetNumSpecializationsForClassID = function() return 3 end,
		GetInspectSpecialization = function() return 0 end,
		CanPlayerUseTalentUI = function()
			return (_G.UnitLevel and _G.UnitLevel('player') or 0) >= 10
		end,
	})
end

-- C_CurrencyInfo
do
	local GetCurrencyListSize = _G.GetCurrencyListSize
	local GetCurrencyListInfo = _G.GetCurrencyListInfo
	local ExpandCurrencyList = _G.ExpandCurrencyList
	local GetBackpackCurrencyInfo = _G.GetBackpackCurrencyInfo
	local GetCoinTextureString = _G.GetCoinTextureString
	mergeNS('C_CurrencyInfo', {
		GetCurrencyListSize = function() return GetCurrencyListSize and GetCurrencyListSize() or 0 end,
		GetCurrencyListInfo = function(index)
			if not GetCurrencyListInfo then return nil end
			local name, isHeader, isExpanded, isUnused, isWatched, count, extraCurrencyType, icon, itemID = GetCurrencyListInfo(index)
			if not name then return nil end
			return {
				name = name,
				isHeader = isHeader and true or false,
				isHeaderExpanded = isExpanded and true or false,
				isTypeUnused = isUnused and true or false,
				isShowInBackpack = isWatched and true or false,
				quantity = count or 0,
				iconFileID = icon,
				currencyTypesID = itemID or index,
				currencyID = itemID or index,
				discovered = true,
				isDiscovered = true,
				maxQuantity = 0,
				canEarnPerWeek = false,
				quantityEarnedThisWeek = 0,
				useTotalEarnedForMaxQty = false,
			}
		end,
		GetCurrencyListLink = function(index)
			if _G.GetCurrencyListLink then return _G.GetCurrencyListLink(index) end
			return nil
		end,
		ExpandCurrencyList = function(index, expand)
			if ExpandCurrencyList then return ExpandCurrencyList(index, expand and 1 or 0) end
		end,
		SetCurrencyUnused = function(index, unused)
			if _G.SetCurrencyUnused then return _G.SetCurrencyUnused(index, unused and 1 or 0) end
		end,
		SetCurrencyBackpack = function(index, backpack)
			if _G.SetCurrencyBackpack then return _G.SetCurrencyBackpack(index, backpack and 1 or 0) end
		end,
		GetBackpackCurrencyInfo = function(index)
			if not GetBackpackCurrencyInfo then return nil end
			local name, count, extraType, icon, itemID = GetBackpackCurrencyInfo(index)
			if not name then return nil end
			return { name = name, quantity = count or 0, iconFileID = icon, currencyTypesID = itemID or 0 }
		end,
		GetCurrencyInfo = function(currencyID)
			if not currencyID or not GetCurrencyListSize or not GetCurrencyListInfo then return nil end
			local n = GetCurrencyListSize() or 0
			for i = 1, n do
				local name, isHeader, isExpanded, isUnused, isWatched, count, extraCurrencyType, icon, itemID = GetCurrencyListInfo(i)
				if not isHeader and (itemID == currencyID or i == currencyID) then
					return {
						name = name,
						quantity = count or 0,
						iconFileID = icon,
						currencyID = itemID or i,
						discovered = true,
						maxQuantity = 0,
						canEarnPerWeek = false,
						quantityEarnedThisWeek = 0,
						useTotalEarnedForMaxQty = false,
					}
				end
			end
			return nil
		end,
		GetCoinTextureString = function(amount, fontHeight)
			if GetCoinTextureString then return GetCoinTextureString(amount or 0, fontHeight) end
			return tostring(amount or 0)
		end,
	})
end

-- C_EquipmentSet
do
	local GetNumEquipmentSets = _G.GetNumEquipmentSets
	local GetEquipmentSetInfo = _G.GetEquipmentSetInfo
	local UseEquipmentSet = _G.UseEquipmentSet
	local PickupEquipmentSet = _G.PickupEquipmentSet
	mergeNS('C_EquipmentSet', {
		GetNumEquipmentSets = function() return GetNumEquipmentSets and GetNumEquipmentSets() or 0 end,
		GetEquipmentSetIDs = function()
			local ids = {}
			local num = GetNumEquipmentSets and GetNumEquipmentSets() or 0
			for i = 1, num do tinsert(ids, i) end
			return ids
		end,
		GetEquipmentSetInfo = function(setID)
			if not GetEquipmentSetInfo or not setID then return nil end
			local name, icon = GetEquipmentSetInfo(setID)
			if not name then return nil end
			return name, icon, setID, false, 0, 0, 0, 0, 0
		end,
		UseEquipmentSet = function(setID)
			if not UseEquipmentSet or not GetEquipmentSetInfo then return false end
			local name = type(setID) == 'string' and setID or GetEquipmentSetInfo(setID)
			if name then return UseEquipmentSet(name) end
		end,
		PickupEquipmentSet = function(setID)
			if not PickupEquipmentSet or not GetEquipmentSetInfo then return end
			local name = type(setID) == 'string' and setID or GetEquipmentSetInfo(setID)
			if name then return PickupEquipmentSet(name) end
		end,
	})
end

-- C_FriendList
do
	local GetNumFriends = _G.GetNumFriends
	local GetFriendInfo = _G.GetFriendInfo
	mergeNS('C_FriendList', {
		GetNumFriends = function()
			if not GetNumFriends then return 0 end
			local total = GetNumFriends()
			return total or 0
		end,
		GetNumOnlineFriends = function()
			if not GetNumFriends then return 0 end
			local _, online = GetNumFriends()
			return online or 0
		end,
		GetFriendInfoByIndex = function(index)
			if not GetFriendInfo then return nil end
			local name, level, class, area, connected, status, note = GetFriendInfo(index)
			if not name then return nil end
			return {
				name = name,
				level = level or 0,
				className = class or '',
				area = area or '',
				connected = connected and true or false,
				afk = status == '<AFK>',
				dnd = status == '<DND>',
				notes = note or '',
				guid = nil,
			}
		end,
		GetFriendInfo = function(name)
			if not GetFriendInfo then return nil end
			local n, level, class, area, connected, status, note = GetFriendInfo(name)
			if not n then return nil end
			return {
				name = n, level = level or 0, className = class or '', area = area or '',
				connected = connected and true or false, afk = status == '<AFK>', dnd = status == '<DND>', notes = note or '',
			}
		end,
		IsFriend = function(guidOrName)
			if not guidOrName or not GetNumFriends or not GetFriendInfo then return false end
			local total = GetNumFriends() or 0
			for i = 1, total do
				if GetFriendInfo(i) == guidOrName then return true end
			end
			return false
		end,
		ShowFriends = function() if _G.ShowFriends then _G.ShowFriends() end end,
		AddFriend = function(n, note) if _G.AddFriend then _G.AddFriend(n, note) end end,
		RemoveFriend = function(n) if _G.RemoveFriend then _G.RemoveFriend(n) end end,
		SendWho = function(filter) if _G.SendWho then _G.SendWho(filter) end end,
		GetNumWhoResults = function()
			if _G.GetNumWhoResults then return _G.GetNumWhoResults() end
			return 0, 0
		end,
		GetWhoInfo = function(index)
			if not _G.GetWhoInfo then return nil end
			local name, guild, level, race, class, zone, filename = _G.GetWhoInfo(index)
			if not name then return nil end
			return { fullName = name, fullGuildName = guild or '', level = level or 0, raceStr = race or '', classStr = class or '', area = zone or '', filename = filename or '' }
		end,
		SetWhoToUi = function(v) if _G.SetWhoToUI then _G.SetWhoToUI(v and 1 or 0) end end,
		GetNumIgnores = function() return _G.GetNumIgnores and _G.GetNumIgnores() or 0 end,
		GetIgnoreName = function(i) return _G.GetIgnoreName and _G.GetIgnoreName(i) end,
		IsIgnored = function() return false end,
	})
end

-- C_PartyInfo
do
	mergeNS('C_PartyInfo', {
		InviteUnit = function(name) if _G.InviteUnit then _G.InviteUnit(name) end end,
		RequestInviteFromUnit = function(name) if _G.InviteUnit then _G.InviteUnit(name) end end,
		UninviteUnit = function(name) if _G.UninviteUnit then _G.UninviteUnit(name) end end,
		LeaveParty = function() if _G.LeaveParty then _G.LeaveParty() end end,
		ConvertToRaid = function() if _G.ConvertToRaid then _G.ConvertToRaid() end end,
		ConvertToParty = function() if _G.ConvertToParty then _G.ConvertToParty() end end,
		GetLootMethod = function()
			if _G.GetLootMethod then return _G.GetLootMethod() end
			return 'group'
		end,
		DoCountdown = function() end,
		DoReadyCheck = function() if _G.DoReadyCheck then _G.DoReadyCheck() end end,
		SetEveryoneIsAssistant = function() end,
		SetRestrictPings = function() end,
		GetRestrictPings = function() return 0 end,
		IsPartyWalkIn = function() return false end,
	})
end

-- C_PvP
do
	mergeNS('C_PvP', {
		GetZonePVPInfo = function()
			if _G.GetZonePVPInfo then return _G.GetZonePVPInfo() end
			return 'normal', false, nil
		end,
		IsArena = function() return _G.IsActiveBattlefieldArena and _G.IsActiveBattlefieldArena() and true or false end,
		IsBattleground = function()
			local _, instType = _G.IsInInstance and _G.IsInInstance()
			return instType == 'pvp'
		end,
		IsInBrawl = function() return false end,
		IsRatedBattleground = function() return false end,
		IsWarModeActive = function() return false end,
		IsWarModeDesired = function() return false end,
		GetHonorRewardInfo = function() return nil end,
		GetArenaCrowdControlInfo = function() return nil end,
		RequestCrowdControlSpell = function() end,
		GetMatchPVPStatColumns = function() return {} end,
	})
end

-- C_Map
do
	mergeNS('C_Map', {
		GetBestMapForUnit = function(unit)
			if unit == 'player' and _G.GetCurrentMapAreaID then
				return _G.GetCurrentMapAreaID()
			end
			return nil
		end,
		GetPlayerMapPosition = function(mapID, unit)
			if _G.GetPlayerMapPosition then
				local x, y = _G.GetPlayerMapPosition(unit or 'player')
				if x and y and (x > 0 or y > 0) then
					return _G.CreateVector2D(x, y)
				end
			end
			return nil
		end,
		GetMapInfo = function(mapID)
			local name = (_G.GetRealZoneText and _G.GetRealZoneText()) or (_G.GetZoneText and _G.GetZoneText()) or ''
			return { mapID = mapID or 0, name = name, mapType = 3, parentMapID = 0 }
		end,
		GetAreaInfo = function() return _G.GetSubZoneText and _G.GetSubZoneText() or '' end,
		GetWorldPosFromMapPos = function() return 0, _G.CreateVector2D(0, 0) end,
		GetFallbackWorldMapID = function() return 0 end,
		GetMapChildrenInfo = function() return {} end,
	})
end

-- C_EncodingUtil (pure Lua 5.1 Base64 + safe fallbacks)
do
	local b64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
	local function encodeBase64(data)
		if type(data) ~= 'string' then return '' end
		return ((gsub(data, '.', function(x)
			local r, byte = '', strbyte(x)
			for i = 8, 1, -1 do r = r .. (byte % 2^i - byte % 2^(i - 1) > 0 and '1' or '0') end
			return r
		end) .. '0000'):gsub('%d%d%d?%d?%d?%d?', function(x)
			if #x < 6 then return '' end
			local c = 0
			for i = 1, 6 do c = c + (strsub(x, i, i) == '1' and 2^(6 - i) or 0) end
			return strsub(b64, c + 1, c + 1)
		end) .. ({ '', '==', '=' })[#data % 3 + 1])
	end
	local function decodeBase64(data)
		if type(data) ~= 'string' then return '' end
		data = gsub(data, '[^' .. b64 .. '=]', '')
		return (gsub(gsub(data, '.', function(x)
			if x == '=' then return '' end
			local r, f = '', (strfind(b64, x, 1, true) or 1) - 1
			for i = 6, 1, -1 do r = r .. (f % 2^i - f % 2^(i - 1) > 0 and '1' or '0') end
			return r
		end), '%d%d%d?%d?%d?%d?%d?%d?', function(x)
			if #x ~= 8 then return '' end
			local c = 0
			for i = 1, 8 do c = c + (strsub(x, i, i) == '1' and 2^(8 - i) or 0) end
			return strchar(c)
		end))
	end
	mergeNS('C_EncodingUtil', {
		EncodeBase64 = encodeBase64,
		DecodeBase64 = decodeBase64,
		CompressString = function(s) return s end,
		DecompressString = function(s) return s end,
		SerializeCBOR = function() return nil end,
		DeserializeCBOR = function() return nil end,
		SerializeJSON = function() return '{}' end,
		DeserializeJSON = function() return {} end,
	})
end

-- C_PaperDollInfo, C_GuildInfo, C_Texture, C_StringUtil, C_ColorUtil, C_PetInfo, C_DateAndTime, C_MerchantFrame
do
	mergeNS('C_PaperDollInfo', {
		GetInventorySlotInfo = function(slotName)
			if _G.GetInventorySlotInfo then return _G.GetInventorySlotInfo(slotName) end
		end,
		GetTemporaryEnchantmentInfo = function()
			if _G.GetWeaponEnchantInfo then return _G.GetWeaponEnchantInfo() end
		end,
		GetMinItemLevel = function() return 0 end,
	})
end

do
	mergeNS('C_GuildInfo', {
		GetMOTD = function() return _G.GetGuildRosterMOTD and _G.GetGuildRosterMOTD() or '' end,
		GuildRoster = function() if _G.GuildRoster then _G.GuildRoster() end end,
		CanEditOfficerNote = function() return _G.CanEditOfficerNote and _G.CanEditOfficerNote() and true or false end,
		GetGuildRankOrder = function() return 0 end,
	})
end

do
	mergeNS('C_Texture', {
		GetAtlasInfo = function(atlasName)
			local info = Compat.GetAtlasTextureInfo and Compat.GetAtlasTextureInfo(atlasName)
			if info then
				return {
					file = info.file,
					filename = info.file,
					width = info.width or 16,
					height = info.height or 16,
					leftTexCoord = info.left or 0,
					rightTexCoord = info.right or 1,
					topTexCoord = info.top or 0,
					bottomTexCoord = info.bottom or 1,
				}
			end
			return nil
		end,
		GetTitleIconTexture = function(_, _, cb) if type(cb) == 'function' then cb(false, nil) end end,
	})
end

do
	mergeNS('C_StringUtil', {
		WrapString = function(text, prefix, suffix)
			return tostring(prefix or '') .. tostring(text or '') .. tostring(suffix or '')
		end,
		TruncateWhenZero = function(val)
			local n = tonumber(val) or 0
			return n == 0 and '' or tostring(n)
		end,
		CreateNumericRuleFormatter = function()
			return {
				Format = function(_, v) return _G.AbbreviateNumbers(v) end,
				SetBreakpoints = function() end,
			}
		end,
	})
end

do
	mergeNS('C_ColorUtil', {
		GenerateTextColorCode = function(color)
			if type(color) == 'table' and color.GenerateHexColor then
				return color:GenerateHexColor()
			end
			return 'ffffffff'
		end,
	})
end

do
	mergeNS('C_PetInfo', {
		GetPetHappiness = function()
			if _G.GetPetHappiness then return _G.GetPetHappiness() end
		end,
		GetPetLoyalty = function()
			if _G.GetPetLoyalty then return _G.GetPetLoyalty() end
		end,
		GetPetFoodTypes = function()
			if _G.GetPetFoodTypes then return _G.GetPetFoodTypes() end
		end,
	})
end

do
	mergeNS('C_DateAndTime', {
		GetSecondsUntilDailyReset = function() return _G.GetQuestResetTime and _G.GetQuestResetTime() or 0 end,
		GetSecondsUntilWeeklyReset = function() return 0 end,
		GetCurrentCalendarTime = function()
			local wd, m, d, y = _G.CalendarGetDate and _G.CalendarGetDate()
			local h, mn = _G.GetGameTime and _G.GetGameTime()
			return { weekday = wd or 1, month = m or 1, monthDay = d or 1, year = y or 2010, hour = h or 0, minute = mn or 0 }
		end,
	})
end

do
	mergeNS('C_MerchantFrame', {
		IsSellAllJunkEnabled = function() return true end,
		SellAllJunkItems = function()
			if not _G.UseContainerItem or not _G.GetContainerNumSlots then return end
			for bag = 0, 4 do
				local slots = _G.GetContainerNumSlots(bag) or 0
				for slot = 1, slots do
					local link = _G.GetContainerItemLink and _G.GetContainerItemLink(bag, slot)
					if link then
						local _, _, quality, _, _, _, _, _, _, _, price = _G.GetItemInfo(link)
						if quality == 0 and price and price > 0 then
							_G.UseContainerItem(bag, slot)
						end
					end
				end
			end
		end,
	})
end

do
	mergeNS('C_ItemSocketInfo', {
		GetSocketTypes = function(index)
			return _G.GetSocketTypes and _G.GetSocketTypes(index)
		end,
	})
end

-------------------------------------------------------------------------------
-- 5. Safe No-Op Stubs for Retail-Only C_* Namespaces (absent in 3.3.5a)
-------------------------------------------------------------------------------
local function stubNS(name, overrides)
	return mergeNS(name, overrides, true)
end

stubNS('C_GameRules', {
	IsGameRuleActive = function() return false end,
	IsHardcoreActive = function() return false end,
	IsSDHDToggleEnabled = function() return false end,
})
stubNS('C_Seasons', {
	GetActiveSeason = function() return nil end,
	HasActiveSeason = function() return false end,
})
stubNS('C_BattleNet', {
	GetFriendNumGameAccounts = function() return 0 end,
	GetFriendAccountInfo = function() return nil end,
	GetFriendGameAccountInfo = function() return nil end,
	GetAccountInfoByID = function() return nil end,
	GetGameAccountInfoByID = function() return nil end,
	SendGameData = function() return false end,
})
stubNS('C_Bank', {
	CloseBankFrame = function() if _G.CloseBankFrame then _G.CloseBankFrame() end end,
	FetchDepositedMoney = function() return 0 end,
	FetchPurchasedBankTabData = function() return {} end,
	FetchNumPurchasedBankTabs = function() return 0 end,
	CanPurchaseBankTab = function() return false end,
	CanViewBank = function() return false end,
	AutoDepositItemsIntoBank = function() end,
})
stubNS('C_ChallengeMode', {
	IsChallengeModeActive = function() return false end,
	GetActiveChallengeMapID = function() return nil end,
	GetActiveKeystoneInfo = function() return 0, {}, false end,
	GetDungeonScoreRarityColor = function() return _G.CreateColor(1, 1, 1, 1) end,
})
stubNS('C_NamePlate', {
	GetNamePlateForUnit = function() return nil end,
	GetNamePlates = function() return {} end,
	SetNamePlateSize = function() end,
})
stubNS('C_NamePlateManager', { SetNamePlateHitTestInsets = function() end })
stubNS('C_LootHistory', { GetNumItems = function() return 0 end, GetSortedInfoForDrop = function() return nil end })
stubNS('C_CurveUtil', {
	CreateColorCurve = function()
		return {
			SetType = function() end,
			AddPoint = function() end,
			ClearPoints = function() end,
			Evaluate = function() return _G.CreateColor(1, 1, 1, 1) end,
		}
	end,
	CreateCurve = function()
		return { SetType = function() end, AddPoint = function() end, ClearPoints = function() end, Evaluate = function(_, v) return v or 0 end }
	end,
})
stubNS('C_DurationUtil', {
	CreateDuration = function()
		return { SetTimeFromStart = function() end, SetTimeFromEnd = function() end, Reset = function() end, GetRemainingDuration = function() return 0 end }
	end,
})
stubNS('C_PlayerInfo', {
	GetGlidingInfo = function() return false, false, 0 end,
	GetPlayerMythicPlusRatingSummary = function() return nil end,
})
stubNS('C_Housing', { IsHousingServiceEnabled = function() return false end })
stubNS('C_HouseEditor', { IsHouseEditorActive = function() return false end })
stubNS('C_PetBattles', { IsInBattle = function() return false end })
stubNS('C_MajorFactions', { GetMajorFactionData = function() return nil end, HasMaximumRenown = function() return false end })
stubNS('C_TooltipInfo', { GetUnit = function() return nil end, GetHyperlink = function() return nil end, GetInventoryItem = function() return nil end })
stubNS('C_MountJournal', { GetMountIDs = function() return {} end })
stubNS('C_PetJournal', { GetPetTeamAverageLevel = function() return 0 end })
stubNS('C_LFGList', { GetAvailableRoles = function() return true, true, true end })
stubNS('C_TransmogCollection', { PlayerHasTransmogItemModifiedAppearance = function() return false end })
stubNS('C_TransmogOutfitInfo', { IsLockedOutfit = function() return false end, IsEquippedGearOutfitLocked = function() return false end })
stubNS('C_Secrets', { ShouldUnitIdentityBeSecret = function() return false end, CanCompareUnitTokens = function() return true end })
stubNS('C_Club', { GetSubscribedClubs = function() return {} end })
stubNS('C_ClubFinder', { GetPlayerClubApplicationStatus = function() return 0 end })
stubNS('C_WowTokenPublic', { GetCurrentMarketPrice = function() return nil end, UpdateMarketPrice = function() end })
stubNS('C_GossipInfo', { GetFriendshipReputation = function() return nil end })
stubNS('C_VoiceChat', { GetMemberName = function() return nil end, SetPortraitTexture = function() end })
stubNS('C_SocialQueue', { GetGroupMembers = function() return {} end, GetGroupQueues = function() return {} end })
stubNS('C_NewItems', { IsNewItem = function() return false end, RemoveNewItem = function() end, ClearAll = function() end })
stubNS('C_MythicPlus', { IsMythicPlusActive = function() return false end, GetCurrentAffixes = function() return {} end })
stubNS('C_UIFileAsset', { IsKnownFile = function() return true end })
stubNS('C_SpellActivationOverlay', { IsSpellOverlayed = function() return false end })
stubNS('C_LevelLink', { IsActionLocked = function() return false end })
stubNS('C_ToyBox', { GetToyInfo = function() return nil end })
stubNS('C_Engraving', { IsEngravingEnabled = function() return false end })
-- Note: Do NOT stub C_InputInterfaceStyle; StaticPopups.lua uses its truthiness to select ElvUIStaticPopupModernTemplate!
stubNS('C_RestrictedActions', { GetAddOnRestrictionState = function() return 0 end })
stubNS('C_CreatureInfo', {
	GetClassInfo = function(classID)
		local list = {
			[1] = { className = 'Warrior', classFile = 'WARRIOR', classID = 1 },
			[2] = { className = 'Paladin', classFile = 'PALADIN', classID = 2 },
			[3] = { className = 'Hunter', classFile = 'HUNTER', classID = 3 },
			[4] = { className = 'Rogue', classFile = 'ROGUE', classID = 4 },
			[5] = { className = 'Priest', classFile = 'PRIEST', classID = 5 },
			[6] = { className = 'Death Knight', classFile = 'DEATHKNIGHT', classID = 6 },
			[7] = { className = 'Shaman', classFile = 'SHAMAN', classID = 7 },
			[8] = { className = 'Mage', classFile = 'MAGE', classID = 8 },
			[9] = { className = 'Warlock', classFile = 'WARLOCK', classID = 9 },
			[11] = { className = 'Druid', classFile = 'DRUID', classID = 11 },
		}
		return list[classID]
	end,
})
stubNS('C_StorePublic', { IsEnabled = function() return false end })
stubNS('C_ClassTalents', { GetActiveConfigID = function() return nil end })
stubNS('C_AssistedCombat', { GetNextCastSpell = function() return nil end })
stubNS('C_PlayerInteractionManager', { IsReplacingUnit = function() return false end })
stubNS('C_RecentAllies', { IsRecentAllyByGUID = function() return false end })
stubNS('C_Garrison', { GetTalentInfo = function() return nil end })
stubNS('C_CombatText', { GetCurrentEventInfo = function() return nil end })
stubNS('C_ChatBubbles', { GetAllChatBubbles = function() return {} end })
stubNS('C_TradeSkillUI', { GetItemReagentQualityInfo = function() return nil end })
stubNS('C_TalkingHead', { SetConversationsDeferred = function() end })
stubNS('C_Heirloom', { PlayerHasHeirloom = function() return false end })
stubNS('C_SocialUI', { IsSystemEnabled = function() return false end })
stubNS('C_QuestInfoSystem', { GetQuestRewardSpells = function() return {} end })

-- Realm relationship constants and API (added post-3.3.5a)
_G.LE_REALM_RELATION_SAME = _G.LE_REALM_RELATION_SAME or 1
_G.LE_REALM_RELATION_COALESCED = _G.LE_REALM_RELATION_COALESCED or 2
_G.LE_REALM_RELATION_VIRTUAL = _G.LE_REALM_RELATION_VIRTUAL or 3
_G.FOREIGN_SERVER_LABEL = _G.FOREIGN_SERVER_LABEL or ' (*)'
_G.INTERACTIVE_SERVER_LABEL = _G.INTERACTIVE_SERVER_LABEL or ' (#)'
if not _G.UnitRealmRelationship then
	function _G.UnitRealmRelationship()
		return _G.LE_REALM_RELATION_SAME
	end
end

-- RegisterAttributeDriver / UnregisterAttributeDriver (added in 4.0; map state-* to 3.3.5a RegisterStateDriver)
if not _G.RegisterAttributeDriver then
	function _G.RegisterAttributeDriver(frame, attribute, values)
		if not frame or type(attribute) ~= 'string' then return end
		if strsub(attribute, 1, 6) == 'state-' and _G.RegisterStateDriver then
			return _G.RegisterStateDriver(frame, strsub(attribute, 7), values)
		end
	end
end
if not _G.UnregisterAttributeDriver then
	function _G.UnregisterAttributeDriver(frame, attribute)
		if not frame or type(attribute) ~= 'string' then return end
		if strsub(attribute, 1, 6) == 'state-' and _G.UnregisterStateDriver then
			return _G.UnregisterStateDriver(frame, strsub(attribute, 7))
		end
	end
end

-- IsPlayerMoving (added in 4.0; derive from 3.3.5a GetUnitSpeed)
if not _G.IsPlayerMoving then
	function _G.IsPlayerMoving()
		return (_G.GetUnitSpeed and _G.GetUnitSpeed('player') or 0) > 0
	end
end

-- GetAverageItemLevel (added in 4.0; compute equipped average iLvl across Wrath slots)
if not _G.GetAverageItemLevel then
	function _G.GetAverageItemLevel()
		local GetInventoryItemLink = _G.GetInventoryItemLink
		local GetItemInfo = _G.GetItemInfo
		if not GetInventoryItemLink or not GetItemInfo then return 0, 0, 0 end

		local total, slots = 0, 0
		local mainHand2H = false
		for slot = 1, 18 do
			if slot ~= 4 then -- skip shirt
				local link = GetInventoryItemLink('player', slot)
				if link then
					local _, _, _, iLvl, _, _, _, _, equipLoc = GetItemInfo(link)
					if iLvl and iLvl > 0 then
						total = total + iLvl
						slots = slots + 1
						if slot == 16 and equipLoc == 'INVTYPE_2HWEAPON' then
							mainHand2H = true
						end
					end
				end
			end
		end
		if mainHand2H and not GetInventoryItemLink('player', 17) then
			local link16 = GetInventoryItemLink('player', 16)
			if link16 then
				local _, _, _, iLvl = GetItemInfo(link16)
				if iLvl and iLvl > 0 then
					total = total + iLvl
					slots = slots + 1
				end
			end
		end
		local avg = slots > 0 and (total / slots) or 0
		return avg, avg, avg
	end
end

-- CooldownFrame_Set / CooldownFrame_Clear (renamed from CooldownFrame_SetTimer in 7.0)
if not _G.CooldownFrame_Clear then
	function _G.CooldownFrame_Clear(self)
		if not self then return end
		if self.Clear then
			self:Clear()
		else
			self:Hide()
		end
	end
end

if not _G.CooldownFrame_Set then
	function _G.CooldownFrame_Set(self, start, duration, enable, forceShowDrawEdge, modRate)
		if not self then return end
		local en = (enable == true and 1) or (enable == false and 0) or tonumber(enable) or 0
		if en > 0 and start and duration and start > 0 and duration > 0 then
			if self.SetDrawEdge and forceShowDrawEdge ~= nil then
				self:SetDrawEdge(forceShowDrawEdge and true or false)
			end
			if _G.CooldownFrame_SetTimer then
				_G.CooldownFrame_SetTimer(self, start, duration, en)
			else
				self:SetCooldown(start, duration)
				self:Show()
			end
		else
			_G.CooldownFrame_Clear(self)
		end
	end
end
