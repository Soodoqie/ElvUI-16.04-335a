-- Compat335_Core.lua: Core constants, Enums, Mixins, ColorMixin, C_Timer, Math/Table/String utilities
-- Backport compatibility layer for ElvUI v16.04 -> WoW 3.3.5a (build 12340, Lua 5.1, WoW-Prime)

local _G = _G
local type, pairs, ipairs, next, select = type, pairs, ipairs, next, select
local tonumber, tostring, rawget, rawset = tonumber, tostring, rawget, rawset
local setmetatable, getmetatable, pcall, unpack = setmetatable, getmetatable, pcall, unpack
local floor, ceil, min, max, abs = math.floor, math.ceil, math.min, math.max, math.abs
local format, gsub, gmatch, strfind, strmatch, strsub, strlen, strlower, strupper =
	string.format, string.gsub, string.gmatch, string.find, string.match, string.sub, string.len, string.lower, string.upper
local tinsert, tremove, tconcat, wipe = table.insert, table.remove, table.concat, wipe

local Compat = _G.ElvUI_Compat335 or {}
_G.ElvUI_Compat335 = Compat
Compat.VERSION = '16.04-335a'
Compat.IS_335A = true

-------------------------------------------------------------------------------
-- 0. Lua 5.1 xpcall Vararg Polyfill (CRITICAL: WoW 3.3.5a xpcall drops extra args!)
-------------------------------------------------------------------------------
do
	local origXpcall = _G.xpcall
	if type(origXpcall) == 'function' then
		local testOk, testRes = origXpcall(function(x) return x == 42 end, function() end, 42)
		if not (testOk and testRes == true) then
			_G.xpcall = function(fn, errh, ...)
				local n = select('#', ...)
				if n == 0 then
					return origXpcall(fn, errh)
				end
				local args = { ... }
				return origXpcall(function()
					return fn(unpack(args, 1, n))
				end, errh)
			end
		end
	end
end

-- Safe hooksecurefunc guard: avoids crashing when a Retail/Wrath-Classic Blizzard function is absent in 3.3.5a;
-- tail-calls native C++ hooksecurefunc directly when the target exists (zero taint on real hooks).
do
	local origHookSecureFunc = _G.hooksecurefunc
	if type(origHookSecureFunc) == 'function' then
		_G.hooksecurefunc = function(arg1, arg2, arg3)
			if type(arg1) == 'string' then
				if type(_G[arg1]) ~= 'function' then return end
				return origHookSecureFunc(arg1, arg2)
			elseif type(arg1) == 'table' then
				if type(arg2) ~= 'string' or type(arg1[arg2]) ~= 'function' then return end
				return origHookSecureFunc(arg1, arg2, arg3)
			end
		end
	end
end

-------------------------------------------------------------------------------
-- 1. Project / Flavor Constants (activate ElvUI 16.04 Wrath branch cleanly)
-------------------------------------------------------------------------------
_G.WOW_PROJECT_MAINLINE = _G.WOW_PROJECT_MAINLINE or 1
_G.WOW_PROJECT_CLASSIC = _G.WOW_PROJECT_CLASSIC or 2
_G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC = _G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC or 5
_G.WOW_PROJECT_WRATH_CLASSIC = _G.WOW_PROJECT_WRATH_CLASSIC or 11
_G.WOW_PROJECT_CATACLYSM_CLASSIC = _G.WOW_PROJECT_CATACLYSM_CLASSIC or 14
_G.WOW_PROJECT_MISTS_CLASSIC = _G.WOW_PROJECT_MISTS_CLASSIC or 19
_G.WOW_PROJECT_CAMELOT = _G.WOW_PROJECT_CAMELOT or 99
_G.WOW_PROJECT_ID = _G.WOW_PROJECT_WRATH_CLASSIC

_G.LE_EXPANSION_CLASSIC = _G.LE_EXPANSION_CLASSIC or 0
_G.LE_EXPANSION_BURNING_CRUSADE = _G.LE_EXPANSION_BURNING_CRUSADE or 1
_G.LE_EXPANSION_WRATH_OF_THE_LICH_KING = _G.LE_EXPANSION_WRATH_OF_THE_LICH_KING or 2
_G.LE_EXPANSION_CATACLYSM = _G.LE_EXPANSION_CATACLYSM or 3
_G.LE_EXPANSION_MISTS_OF_PANDARIA = _G.LE_EXPANSION_MISTS_OF_PANDARIA or 4
_G.LE_EXPANSION_LEVEL_CURRENT = _G.LE_EXPANSION_WRATH_OF_THE_LICH_KING

if not _G.ClassicExpansionAtLeast then
	function _G.ClassicExpansionAtLeast(expansionLevel)
		return (_G.LE_EXPANSION_LEVEL_CURRENT or 2) >= (expansionLevel or 0)
	end
end
if not _G.ClassicExpansionAtMost then
	function _G.ClassicExpansionAtMost(expansionLevel)
		return (_G.LE_EXPANSION_LEVEL_CURRENT or 2) <= (expansionLevel or 0)
	end
end
if not _G.securecallfunction then
	_G.securecallfunction = _G.securecall or function(fn, ...)
		if type(fn) == 'function' then
			local ok, a, b, c, d, e = pcall(fn, ...)
			if ok then return a, b, c, d, e end
		end
	end
end
if not _G.CurveConstants then
	_G.CurveConstants = { ZeroToOne = 0, ScaleTo100 = 1 }
end
if not _G.Constants then
	_G.Constants = {
		ChatFrameConstants = { MaxChatChannels = 10 },
		CurrencyConsts = { CLASSIC_HONOR_CURRENCY_ID = 1901 },
		MacroConsts = { MAX_ACCOUNT_MACROS = 36, MAX_CHARACTER_MACROS = 18 },
	}
	setmetatable(_G.Constants, {
		__index = function(self, k)
			local t = {}
			rawset(self, k, t)
			return t
		end,
	})
end
if not _G.BASE_MOVEMENT_SPEED then _G.BASE_MOVEMENT_SPEED = 7 end
if not _G.SHOW_PVP_LEVEL then _G.SHOW_PVP_LEVEL = 10 end
if not _G.ITEM_LEVEL_ALT then _G.ITEM_LEVEL_ALT = 'Item Level %d (%d)' end
if not _G.ENCHANTED_TOOLTIP_LINE then _G.ENCHANTED_TOOLTIP_LINE = 'Enchanted: %s' end
if not _G.BNET_CLIENT_WOW then _G.BNET_CLIENT_WOW = 'WoW' end
if not _G.CHARACTER_FRIEND then _G.CHARACTER_FRIEND = 'Character' end
if not _G.BATTLENET_OPTIONS_LABEL then _G.BATTLENET_OPTIONS_LABEL = 'Battle.net' end
if not _G.FRIENDS_LIST_ONLINE then _G.FRIENDS_LIST_ONLINE = 'Online' end
if not _G.BAG_FILTER_EQUIPMENT then _G.BAG_FILTER_EQUIPMENT = 'Equipment' end
if not _G.BAG_FILTER_CONSUMABLES then _G.BAG_FILTER_CONSUMABLES = 'Consumables' end
if not _G.BAG_FILTER_TRADE_GOODS then _G.BAG_FILTER_TRADE_GOODS = 'Trade Goods' end
if not _G.BAG_FILTER_JUNK then _G.BAG_FILTER_JUNK = 'Junk' end
if not _G.BAG_FILTER_QUEST_ITEMS then _G.BAG_FILTER_QUEST_ITEMS = 'Quest' end
if not _G.PLAYER_DIFFICULTY1 then _G.PLAYER_DIFFICULTY1 = 'Normal' end
if not _G.PLAYER_DIFFICULTY2 then _G.PLAYER_DIFFICULTY2 = 'Heroic' end
if not _G.PLAYER_DIFFICULTY3 then _G.PLAYER_DIFFICULTY3 = 'Raid Finder' end
if not _G.PLAYER_DIFFICULTY6 then _G.PLAYER_DIFFICULTY6 = 'Mythic' end
if not _G.WEEKLY then _G.WEEKLY = 'Weekly' end
if not _G.DAILY then _G.DAILY = 'Daily' end
if not _G.NOT_APPLICABLE then _G.NOT_APPLICABLE = 'N/A' end
if not _G.RESET then _G.RESET = 'Reset' end
if not _G.LinkTypes then
	_G.LinkTypes = {
		Player = 'player',
		BNPlayer = 'BNplayer',
		DiscordUser = 'discord',
		Item = 'item',
		Spell = 'spell',
		Quest = 'quest',
	}
end
if not _G.SLASH_TARGET_MARKER1 then _G.SLASH_TARGET_MARKER1 = '/tm' end
if not _G.SLASH_TARGET_MARKER4 then _G.SLASH_TARGET_MARKER4 = '/tm' end
if not _G.SLASH_WORLD_MARKER1 then _G.SLASH_WORLD_MARKER1 = '/wm' end
if not _G.SLASH_CLEAR_WORLD_MARKER1 then _G.SLASH_CLEAR_WORLD_MARKER1 = '/cwm' end
if not _G.RemoveExtraSpaces then
	function _G.RemoveExtraSpaces(s)
		if type(s) ~= 'string' then return s end
		return (gsub(s, '  +', ' '))
	end
end
if not _G.RemoveNewlines then
	function _G.RemoveNewlines(s)
		if type(s) ~= 'string' then return s end
		return (gsub(s, '[\r\n]+', ''))
	end
end
if not _G.BetterDate then
	local dateFunc = _G.date
	function _G.BetterDate(formatString, timeVal)
		return dateFunc and dateFunc(formatString, timeVal) or ''
	end
end
if not _G.IsCombatLog then
	function _G.IsCombatLog(frame)
		return frame == _G.ChatFrame2
	end
end
if not _G.IsBuiltinChatWindow then
	function _G.IsBuiltinChatWindow(frame)
		return frame and frame.GetID and (frame:GetID() == 1 or frame:GetID() == 2) or false
	end
end
if not _G.FlashClientIcon then
	function _G.FlashClientIcon() end
end
if not _G.BNGetNumFriends then
	function _G.BNGetNumFriends() return 0, 0, 0, 0 end
end
if not _G.BNGetNumFriendInvites then
	function _G.BNGetNumFriendInvites() return 0 end
end
if not _G.GMChatFrame_IsGM then
	function _G.GMChatFrame_IsGM() return false end
end
if not _G.ToggleQuickJoinPanel then
	function _G.ToggleQuickJoinPanel() end
end
if not _G.STANDARD_TOTEM_PRIORITIES then
	_G.STANDARD_TOTEM_PRIORITIES = { 1, 2, 3, 4 }
end
if not _G.RaiseFrameLevel then
	function _G.RaiseFrameLevel(frame)
		if frame and frame.GetFrameLevel and frame.SetFrameLevel then
			frame:SetFrameLevel((frame:GetFrameLevel() or 0) + 1)
		end
	end
end
if not _G.LowerFrameLevel then
	function _G.LowerFrameLevel(frame)
		if frame and frame.GetFrameLevel and frame.SetFrameLevel then
			frame:SetFrameLevel(max(0, (frame:GetFrameLevel() or 1) - 1))
		end
	end
end
if not _G.GetTexCoordsByGrid then
	function _G.GetTexCoordsByGrid(xOffset, yOffset, textureWidth, textureHeight, gridWidth, gridHeight)
		local widthPerGrid = gridWidth / textureWidth
		local heightPerGrid = gridHeight / textureHeight
		return (xOffset - 1) * widthPerGrid, xOffset * widthPerGrid, (yOffset - 1) * heightPerGrid, yOffset * heightPerGrid
	end
end
if not _G.GetMaxLevelForExpansionLevel then
	local EXP_MAX = { [0] = 60, [1] = 70, [2] = 80, [3] = 85, [4] = 90 }
	function _G.GetMaxLevelForExpansionLevel(exp)
		return EXP_MAX[exp or 2] or 80
	end
end
if not _G.GetMaxPlayerLevel then
	function _G.GetMaxPlayerLevel() return 80 end
end
if not _G.GetMaxLevelForPlayerExpansion then
	function _G.GetMaxLevelForPlayerExpansion() return 80 end
end
if not _G.CommunitiesUtil then
	_G.CommunitiesUtil = {
		SortMembers = function(members) return members end,
		DoesAnyCommunityHaveUnreadMessages = function() return false end,
		GetOnlineMembers = function() return {} end,
		GetMemberRGB = function() return 1, 1, 1 end,
	}
end

_G.LE_PARTY_CATEGORY_HOME = _G.LE_PARTY_CATEGORY_HOME or 1
_G.LE_PARTY_CATEGORY_INSTANCE = _G.LE_PARTY_CATEGORY_INSTANCE or 2

_G.LE_ITEM_CLASS_CONSUMABLE = _G.LE_ITEM_CLASS_CONSUMABLE or 0
_G.LE_ITEM_CLASS_CONTAINER = _G.LE_ITEM_CLASS_CONTAINER or 1
_G.LE_ITEM_CLASS_WEAPON = _G.LE_ITEM_CLASS_WEAPON or 2
_G.LE_ITEM_CLASS_GEM = _G.LE_ITEM_CLASS_GEM or 3
_G.LE_ITEM_CLASS_ARMOR = _G.LE_ITEM_CLASS_ARMOR or 4
_G.LE_ITEM_CLASS_REAGENT = _G.LE_ITEM_CLASS_REAGENT or 5
_G.LE_ITEM_CLASS_PROJECTILE = _G.LE_ITEM_CLASS_PROJECTILE or 6
_G.LE_ITEM_CLASS_TRADEGOODS = _G.LE_ITEM_CLASS_TRADEGOODS or 7
_G.LE_ITEM_CLASS_RECIPE = _G.LE_ITEM_CLASS_RECIPE or 9
_G.LE_ITEM_CLASS_QUIVER = _G.LE_ITEM_CLASS_QUIVER or 11
_G.LE_ITEM_CLASS_QUESTITEM = _G.LE_ITEM_CLASS_QUESTITEM or 12
_G.LE_ITEM_CLASS_KEY = _G.LE_ITEM_CLASS_KEY or 13
_G.LE_ITEM_CLASS_MISCELLANEOUS = _G.LE_ITEM_CLASS_MISCELLANEOUS or 15
_G.LE_ITEM_CLASS_GLYPH = _G.LE_ITEM_CLASS_GLYPH or 16

_G.LE_ITEM_QUALITY_POOR = 0
_G.LE_ITEM_QUALITY_COMMON = 1
_G.LE_ITEM_QUALITY_UNCOMMON = 2
_G.LE_ITEM_QUALITY_RARE = 3
_G.LE_ITEM_QUALITY_EPIC = 4
_G.LE_ITEM_QUALITY_LEGENDARY = 5
_G.LE_ITEM_QUALITY_ARTIFACT = 6
_G.LE_ITEM_QUALITY_HEIRLOOM = 7

_G.BACKPACK_CONTAINER = _G.BACKPACK_CONTAINER or 0
_G.BANK_CONTAINER = _G.BANK_CONTAINER or -1
_G.KEYRING_CONTAINER = _G.KEYRING_CONTAINER or -2
_G.REAGENTBANK_CONTAINER = _G.REAGENTBANK_CONTAINER or -3
_G.NUM_BAG_SLOTS = _G.NUM_BAG_SLOTS or 4
_G.NUM_BANKBAGSLOTS = _G.NUM_BANKBAGSLOTS or 7
_G.NUM_BANKGENERIC_SLOTS = _G.NUM_BANKGENERIC_SLOTS or 28
_G.MAX_CLASSES = _G.MAX_CLASSES or 10
_G.MAX_COMBO_POINTS = _G.MAX_COMBO_POINTS or 5

if not _G.CLASS_SORT_ORDER then
	_G.CLASS_SORT_ORDER = {
		'WARRIOR', 'DEATHKNIGHT', 'PALADIN', 'PRIEST', 'SHAMAN',
		'DRUID', 'ROGUE', 'MAGE', 'WARLOCK', 'HUNTER',
	}
end

if not _G.BAG_ITEM_QUALITY_COLORS then
	local q = {}
	local src = _G.ITEM_QUALITY_COLORS
	if src then
		for i = 0, 7 do
			if src[i] then
				q[i] = { r = src[i].r, g = src[i].g, b = src[i].b }
			end
		end
	end
	q[0] = q[0] or { r = 0.62, g = 0.62, b = 0.62 }
	q[1] = q[1] or { r = 1.00, g = 1.00, b = 1.00 }
	q[2] = q[2] or { r = 0.12, g = 1.00, b = 0.00 }
	q[3] = q[3] or { r = 0.00, g = 0.44, b = 0.87 }
	q[4] = q[4] or { r = 0.64, g = 0.21, b = 0.93 }
	q[5] = q[5] or { r = 1.00, g = 0.50, b = 0.00 }
	q[6] = q[6] or { r = 0.90, g = 0.80, b = 0.50 }
	q[7] = q[7] or { r = 0.90, g = 0.80, b = 0.50 }
	_G.BAG_ITEM_QUALITY_COLORS = q
end

-------------------------------------------------------------------------------
-- 2. Enum Tables (complete set used by ElvUI 16.04 Wrath branch)
-------------------------------------------------------------------------------
do
	local Enum = _G.Enum or {}
	_G.Enum = Enum

	local function ensure(name, tbl)
		if not Enum[name] then
			Enum[name] = tbl
		else
			for k, v in pairs(tbl) do
				if Enum[name][k] == nil then
					Enum[name][k] = v
				end
			end
		end
	end

	ensure('ItemQuality', {
		Poor = 0, Common = 1, Standard = 1, Uncommon = 2, Good = 2,
		Rare = 3, Epic = 4, Legendary = 5, Artifact = 6, Heirloom = 7, WoWToken = 8,
	})
	ensure('BagIndex', {
		Keyring = -2, Bank = -1, Backpack = 0,
		Bag_1 = 1, Bag_2 = 2, Bag_3 = 3, Bag_4 = 4, ReagentBag = 5,
		BankBag_1 = 5, BankBag_2 = 6, BankBag_3 = 7, BankBag_4 = 8,
		BankBag_5 = 9, BankBag_6 = 10, BankBag_7 = 11,
	})
	ensure('BagSlotFlags', {
		DisableAutoSort = 1, ClassEquipment = 2, ClassConsumables = 4,
		ClassProfessionGoods = 8, ClassJunk = 16, ClassQuestItems = 32,
		ExcludeJunkSell = 64, ClassReagents = 128,
		PriorityEquipment = 2, PriorityConsumables = 4,
		PriorityTradeGoods = 8, PriorityJunk = 16, PriorityQuestItems = 32,
	})
	ensure('BankType', { Character = 0, Guild = 1, Account = 2 })
	ensure('BindingSet', { Default = 0, Account = 1, Character = 2 })
	ensure('PowerType', {
		HealthCost = -2, None = -1, Mana = 0, Rage = 1, Focus = 2, Energy = 3,
		ComboPoints = 4, Runes = 5, RunicPower = 6, SoulShards = 7, LunarPower = 8,
		HolyPower = 9, Alternate = 10, Maelstrom = 11, Chi = 12, Insanity = 13,
		BurningEmbers = 14, DemonicFury = 15, ArcaneCharges = 16, Fury = 17,
		Pain = 18, Essence = 19, ShadowOrbs = 28,
	})
	ensure('ItemClass', {
		Consumable = 0, Container = 1, Weapon = 2, Gem = 3, Armor = 4,
		Reagent = 5, Projectile = 6, Tradegoods = 7, ItemEnhancement = 8,
		Recipe = 9, CurrencyTokenObsolete = 10, Quiver = 11, Questitem = 12,
		Key = 13, PermanentObsolete = 14, Miscellaneous = 15, Glyph = 16,
	})
	ensure('ItemBind', {
		None = 0, OnAcquire = 1, OnEquip = 2, OnUse = 3, Quest = 4,
		Unused1 = 5, Unused2 = 6, ToWoWAccount = 7, ToBnetAccount = 8,
		ToBnetAccountUntilEquipped = 9,
	})
	ensure('GameRule', {
		HardcoreRuleset = 1, PvPRuleset = 2, RPRuleset = 3,
	})
	ensure('InputDeviceInterfaceType', { MouseAndKeyboard = 0, Gamepad = 1 })
	ensure('SpellBookSpellBank', { Player = 0, Pet = 1 })
	ensure('AddOnEnableState', { None = 0, Some = 1, All = 2 })
	ensure('AddOnRestrictionType', { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4 })
	ensure('ChatChannelRuleset', { None = 0, Mentor = 1, ChromieTime = 2, BCTime = 3 })
	ensure('ClubType', { BattleNet = 0, Character = 1, Guild = 2, Other = 3 })
	ensure('CompressionMethod', { Deflate = 0, Zlib = 1, Gzip = 2 })
	ensure('CompressionLevel', { Default = 0, OptimizeForSpeed = 1, OptimizeForSize = 2 })
	ensure('DispelType', { None = 0, Magic = 1, Curse = 2, Disease = 3, Poison = 4, Enrage = 9, Bleed = 11 })
	ensure('CustomAuraButtonDispelTypeTextureStyle', { None = 0, Standard = 1, Minimal = 2 })
	ensure('DiscordDisplayNameType', { None = 0 })
	ensure('FontStringScaleAnimationMode', { Default = 0, Scale = 1 })
	ensure('HousingItemToastType', { Decor = 0 })
	ensure('LuaCurveType', { Linear = 0, Step = 1, Cosine = 2, Cubic = 3 })
	ensure('NamePlateType', { Friendly = 0, Enemy = 1, Self = 2 })
	ensure('NumericRuleFormatRounding', { Nearest = 0, Down = 1, Up = 2 })
	ensure('PhaseReason', { Phasing = 0, Sharding = 1, WarMode = 2, ChromieTime = 3 })
	ensure('PlayerClubRequestStatus', { None = 0, Pending = 1, AutoApproved = 2, Declined = 3, Approved = 4, Duplicate = 5, Joined = 6, JoinedAnother = 7, Canceled = 8 })
	ensure('PlayerInteractionType', {
		None = 0, TradePartner = 1, Item = 2, Gossip = 3, QuestGiver = 4,
		Merchant = 5, TaxiNode = 6, Trainer = 7, Banker = 8, BankerAll = 9,
		GuildBanker = 10, PetitionVendor = 11, TabardVendor = 12,
		TalentMaster = 13, StableMaster = 14, MailInfo = 17, Auctioneer = 21,
		BarberChair = 23,
	})
	ensure('PlayerMentorshipStatus', { None = 0, Newcomer = 1, Mentor = 2 })
	ensure('QuestSessionCommand', { None = 0, Start = 1, Stop = 2, SessionActiveNoCommand = 3 })
	ensure('RestrictPingsTo', { None = 0, Lead = 1, Assist = 2, TankHealer = 3 })
	ensure('SelectionType', {
		Hostile = 0, Unfriendly = 1, Neutral = 2, Friendly = 3, PlayerSimple = 4,
		PlayerExtended = 5, Party = 6, PartyPvP = 7, Friend = 8, Dead = 9,
		PartyPvPInBattleground = 10, RecentAlly = 11,
	})
	ensure('SendAddonMessageResult', {
		Success = 0, InvalidPrefix = 1, InvalidMessage = 2, AddonMessageThrottle = 3,
		InvalidChatType = 4, NotInGroup = 5, TargetRequired = 6, InvalidChannel = 7,
		ChannelThrottle = 8, GeneralError = 9, NotInGuild = 10, AddOnMessageLockdown = 11,
	})
	ensure('StatusBarInterpolation', { Immediate = 0, ExponentialEaseOut = 1 })
	ensure('StatusBarTimerDirection', { ElapsedTime = 0, RemainingTime = 1 })
	ensure('TitleIconVersion', { Small = 0, Medium = 1, Large = 2 })
	ensure('TooltipDataLineType', { None = 0, Blank = 1, UnitName = 2, GemSocket = 3, AzeriteEssenceSlot = 4, AzeriteEssencePower = 5, LearnableSpell = 6, UnitThreat = 7, QuestObjective = 8, QuestTitle = 9, QuestPlayer = 10, NestedBlock = 11, ItemBinding = 12, RestrictedRaceClass = 13, RestrictedFaction = 14, RestrictedSkill = 15, RestrictedPvPMedal = 16, RestrictedReputation = 17, RestrictedSpellKnown = 18, RestrictedLevel = 19, EquipSlot = 20, ItemName = 21, Separator = 22, ToyName = 23, ToyText = 24, ToyEffect = 25, ToyDuration = 26, RestrictedArena = 27, RestrictedBg = 28, UsageRequirement = 29, UsageRequirementError = 30, SellPrice = 31 })
	ensure('TooltipDataType', { Item = 0, Spell = 1, Unit = 2, Corpse = 3, Object = 4, Currency = 5, BattlePet = 6, UnitAura = 7, AzeriteEssence = 8, CompanionPet = 9, Mount = 10, PetAction = 11, Achievement = 12, EnhancedConduit = 13, EquipmentSet = 14, InstanceLock = 15, PvPBrawl = 16, RecipeRankInfo = 17, Totem = 18, Toy = 19, CorruptionCleanser = 20, MinimapMouseover = 21, Flyout = 22, Quest = 23, QuestPartyProgress = 24, Macro = 25, Debug = 26 })
	ensure('UIMapType', { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5, Orphan = 6 })
	ensure('UIWidgetVisualizationType', { IconAndText = 0, CaptureBar = 1, StatusBar = 2, DoubleStatusBar = 3, IconTextAndBackground = 4, DoubleIconAndText = 5, StackedResourceTracker = 6, IconTextAndCurrencies = 7, TextWithState = 8, HorizontalCurrencies = 9, BulletTextList = 10, ScenarioHeaderCurrenciesAndBackground = 11, TextureAndText = 12, SpellDisplay = 13, DoubleStateIconRow = 14, TextureAndTextRow = 15, ZoneControl = 16, CaptureZone = 17, TextureWithAnimation = 18, DiscreteProgressSteps = 19, ScenarioHeaderTimer = 20, TextColumnRow = 21, Spacer = 22, UnitPowerBar = 23, FillUpFrames = 24, TextWithSubtext = 25, WorldLootObject = 26, ItemDisplay = 27 })
	ensure('UnitDamageAbsorbClampMode', { MaximumHealth = 0, MissingHealth = 1 })
	ensure('UnitHealAbsorbClampMode', { CurrentHealth = 0, MaximumHealth = 1 })
	ensure('UnitHealAbsorbMode', { Total = 0, Current = 1 })
	ensure('UnitIncomingHealClampMode', { MaximumHealth = 0, MissingHealth = 1 })
	ensure('CalendarStatus', { Invited = 0, Available = 1, Declined = 2, Confirmed = 3, Out = 4, Standby = 5, Signedup = 6, NotSignedup = 7, Tentative = 8 })
	ensure('LootMethod', { Freeforall = 0, Roundrobin = 1, Masterlooter = 2, Group = 3, Needbeforegreed = 4, Personal = 5 })

	-- Safe fallback metatable so unknown Enum.X never nil-indexes
	if not getmetatable(Enum) then
		setmetatable(Enum, {
			__index = function(self, k)
				local t = {}
				rawset(self, k, t)
				return t
			end,
		})
	end
end

-------------------------------------------------------------------------------
-- 3. SOUNDKIT (mapped directly to native WoW 3.3.5a string sound names!)
-------------------------------------------------------------------------------
if not _G.SOUNDKIT then
	_G.SOUNDKIT = {
		IG_MAINMENU_OPEN = 'igMainMenuOpen',
		IG_MAINMENU_CLOSE = 'igMainMenuClose',
		IG_MAINMENU_OPTION = 'igMainMenuOption',
		IG_MAINMENU_OPTION_CHECKBOX_ON = 'igMainMenuOptionCheckBoxOn',
		IG_MAINMENU_OPTION_CHECKBOX_OFF = 'igMainMenuOptionCheckBoxOff',
		IG_MAINMENU_OPTION_FAER_TAB = 'igMainMenuOptionFaerTab',
		IG_MAINMENU_CONTINUE = 'igMainMenuContinue',
		IG_MAINMENU_QUIT = 'igMainMenuQuit',
		IG_CHARACTER_INFO_OPEN = 'igCharacterInfoOpen',
		IG_CHARACTER_INFO_CLOSE = 'igCharacterInfoClose',
		IG_CHARACTER_INFO_TAB = 'igCharacterInfoTab',
		IG_SPELLBOOK_OPEN = 'igSpellBookOpen',
		IG_SPELLBOOK_CLOSE = 'igSpellBookClose',
		IG_ABILITY_OPEN = 'igAbilityOpen',
		IG_ABILITY_CLOSE = 'igAbilityClose',
		IG_ABILITY_PAGE_TURN = 'igAbiliityPageTurn',
		IG_BACKPACK_OPEN = 'igBackPackOpen',
		IG_BACKPACK_CLOSE = 'igBackPackClose',
		IG_BACKPACK_COIN_SELECT = 'igBackPackCoinSelect',
		IG_BACKPACK_COIN_OK = 'igBackPackCoinOK',
		IG_BACKPACK_COIN_CANCEL = 'igBackPackCoinCancel',
		IG_QUEST_LIST_OPEN = 'igQuestListOpen',
		IG_QUEST_LIST_CLOSE = 'igQuestListClose',
		IG_QUEST_LIST_SELECT = 'igQuestListSelect',
		IG_QUEST_LIST_COMPLETE = 'igQuestListComplete',
		IG_QUEST_LOG_OPEN = 'igQuestLogOpen',
		IG_QUEST_LOG_CLOSE = 'igQuestLogClose',
		IG_QUEST_LOG_ABANDON_QUEST = 'igQuestLogAbandonQuest',
		IG_MINIMAP_OPEN = 'igMiniMapOpen',
		IG_MINIMAP_CLOSE = 'igMiniMapClose',
		IG_MINIMAP_ZOOM_IN = 'igMiniMapZoomIn',
		IG_MINIMAP_ZOOM_OUT = 'igMiniMapZoomOut',
		IG_CHAT_EMOTE_BUTTON = 'igChatEmoteButton',
		IG_CHAT_SCROLL_UP = 'igChatScrollUp',
		IG_CHAT_SCROLL_DOWN = 'igChatScrollDown',
		IG_CHAT_BOTTOM = 'igChatBottom',
		U_CHAT_SCROLL_BUTTON = 'UChatScrollButton',
		TELL_MESSAGE = 'TellMessage',
		MAP_PING = 'MapPing',
		RAID_WARNING = 'RaidWarning',
		READY_CHECK = 'ReadyCheck',
		ALARM_CLOCK_WARNING_1 = 'AlarmClockWarning1',
		ALARM_CLOCK_WARNING_2 = 'AlarmClockWarning2',
		ALARM_CLOCK_WARNING_3 = 'AlarmClockWarning3',
		LOOT_WINDOW_COIN_SOUND = 'LootWindowCoinSound',
		MONEY_FRAME_OPEN = 'MoneyFrameOpen',
		MONEY_FRAME_CLOSE = 'MoneyFrameClose',
		PUT_DOWN_GEMS = 'PutDownGems',
		PICK_UP_GEMS = 'PickUpGems',
		GS_TITLE_OPTION_OK = 'gsTitleOptionOK',
		GS_TITLE_OPTION_EXIT = 'gsTitleOptionExit',
		ACHIEVEMENT_MENU_OPEN = 'AchievementMenuOpen',
		ACHIEVEMENT_MENU_CLOSE = 'AchievementMenuClose',
		UI_RAID_BOSS_WHISPER_WARNING = 'RaidBossWarningSound',
		UI_BNET_TOAST = 'TellMessage',
		LFG_REWARDS = 'ReadyCheck',
	}
	setmetatable(_G.SOUNDKIT, {
		__index = function() return 'igMainMenuOptionCheckBoxOn' end,
	})
end

-- Wrap PlaySound safely so numeric soundKitIDs never throw a Lua error on 3.3.5a
do
	local origPlaySound = _G.PlaySound
	if type(origPlaySound) == 'function' and not Compat._playSoundWrapped then
		Compat._playSoundWrapped = true
		_G.PlaySound = function(sound, ...)
			if type(sound) == 'string' and sound ~= '' then
				return origPlaySound(sound, ...)
			end
		end
	end
end

-------------------------------------------------------------------------------
-- 4. Midnight 12.0 Secret-Value Guard Shims (always non-secret in 3.3.5a)
-------------------------------------------------------------------------------
if not _G.issecretvalue then
	function _G.issecretvalue() return false end
end
if not _G.issecrettable then
	function _G.issecrettable() return false end
end
if not _G.canaccessvalue then
	function _G.canaccessvalue() return true end
end
if not _G.canaccessallvalues then
	function _G.canaccessallvalues() return true end
end
if not _G.scrub then
	function _G.scrub(...) return ... end
end
if not _G.scrubsecretvalues then
	function _G.scrubsecretvalues(...) return ... end
end

-------------------------------------------------------------------------------
-- 5. Mixin, ColorMixin, BackdropTemplateMixin, Vector2D
-------------------------------------------------------------------------------
if not _G.Mixin then
	function _G.Mixin(object, ...)
		for i = 1, select('#', ...) do
			local mixin = select(i, ...)
			if type(mixin) == 'table' then
				for k, v in pairs(mixin) do
					object[k] = v
				end
			end
		end
		return object
	end
end

if not _G.CreateFromMixins then
	function _G.CreateFromMixins(...)
		return _G.Mixin({}, ...)
	end
end

if not _G.CreateAndInitFromMixin then
	function _G.CreateAndInitFromMixin(mixin, ...)
		local object = _G.CreateFromMixins(mixin)
		if object.Init then
			object:Init(...)
		end
		return object
	end
end

if not _G.ColorMixin then
	local ColorMixin = {}
	function ColorMixin:OnLoad(r, g, b, a)
		self:SetRGBA(r, g, b, a)
	end
	function ColorMixin:IsEqualTo(otherColor)
		return otherColor and self.r == otherColor.r and self.g == otherColor.g and self.b == otherColor.b and self.a == otherColor.a
	end
	function ColorMixin:IsRGBEqualTo(otherColor)
		return otherColor and self.r == otherColor.r and self.g == otherColor.g and self.b == otherColor.b
	end
	function ColorMixin:GetRGB()
		return self.r, self.g, self.b
	end
	function ColorMixin:GetRGBAsBytes()
		return floor((self.r or 0) * 255 + 0.5), floor((self.g or 0) * 255 + 0.5), floor((self.b or 0) * 255 + 0.5)
	end
	function ColorMixin:GetRGBA()
		return self.r, self.g, self.b, self.a or 1
	end
	function ColorMixin:GetRGBAAsBytes()
		return floor((self.r or 0) * 255 + 0.5), floor((self.g or 0) * 255 + 0.5), floor((self.b or 0) * 255 + 0.5), floor((self.a or 1) * 255 + 0.5)
	end
	function ColorMixin:SetRGBA(r, g, b, a)
		self.r = r or 0
		self.g = g or 0
		self.b = b or 0
		self.a = a ~= nil and a or 1
	end
	function ColorMixin:SetRGB(r, g, b)
		self:SetRGBA(r, g, b, nil)
	end
	function ColorMixin:GenerateHexColor()
		return format('ff%02x%02x%02x', self:GetRGBAsBytes())
	end
	function ColorMixin:GenerateHexColorNoAlpha()
		return format('%02x%02x%02x', self:GetRGBAsBytes())
	end
	function ColorMixin:GenerateHexColorMarkup()
		return '|c' .. self:GenerateHexColor()
	end
	function ColorMixin:WrapTextInColorCode(text)
		return '|c' .. self:GenerateHexColor() .. tostring(text or '') .. '|r'
	end
	_G.ColorMixin = ColorMixin
end

-- Ensure Blizzard 3.3.5a plain color tables expose ColorMixin methods (WrapTextInColorCode, GetRGB, etc.)
do
	local cm = _G.ColorMixin
	local function ensureColorMixin(tbl)
		if type(tbl) == 'table' and tbl.r and not tbl.WrapTextInColorCode then
			for k, v in pairs(cm) do
				if tbl[k] == nil then tbl[k] = v end
			end
		end
	end
	if _G.RAID_CLASS_COLORS then
		for _, c in pairs(_G.RAID_CLASS_COLORS) do ensureColorMixin(c) end
	end
	if _G.ITEM_QUALITY_COLORS then
		for _, c in pairs(_G.ITEM_QUALITY_COLORS) do ensureColorMixin(c) end
	end
	for _, key in ipairs({
		'NORMAL_FONT_COLOR', 'HIGHLIGHT_FONT_COLOR', 'RED_FONT_COLOR', 'GREEN_FONT_COLOR',
		'GRAY_FONT_COLOR', 'YELLOW_FONT_COLOR', 'ORANGE_FONT_COLOR', 'WHITE_FONT_COLOR',
		'PASSIVE_SPELL_FONT_COLOR', 'BATTLENET_FONT_COLOR',
	}) do
		ensureColorMixin(_G[key])
	end
end

if not _G.CreateColor then
	function _G.CreateColor(r, g, b, a)
		local color = _G.CreateFromMixins(_G.ColorMixin)
		color:OnLoad(r, g, b, a)
		return color
	end
end

if not _G.CreateColorFromHexString then
	function _G.CreateColorFromHexString(hexColor)
		if type(hexColor) == 'string' and #hexColor == 8 then
			local a = tonumber(strsub(hexColor, 1, 2), 16) / 255
			local r = tonumber(strsub(hexColor, 3, 4), 16) / 255
			local g = tonumber(strsub(hexColor, 5, 6), 16) / 255
			local b = tonumber(strsub(hexColor, 7, 8), 16) / 255
			return _G.CreateColor(r, g, b, a)
		elseif type(hexColor) == 'string' and #hexColor == 6 then
			local r = tonumber(strsub(hexColor, 1, 2), 16) / 255
			local g = tonumber(strsub(hexColor, 3, 4), 16) / 255
			local b = tonumber(strsub(hexColor, 5, 6), 16) / 255
			return _G.CreateColor(r, g, b, 1)
		end
		return _G.CreateColor(1, 1, 1, 1)
	end
end

if not _G.BackdropTemplateMixin then
	local BackdropTemplateMixin = {}
	function BackdropTemplateMixin:OnBackdropLoaded()
		if self.backdropInfo and self.SetBackdrop then
			self:SetBackdrop(self.backdropInfo)
		end
	end
	function BackdropTemplateMixin:OnBackdropSizeChanged() end
	function BackdropTemplateMixin:HasBackdropInfo(backdropInfo)
		return self.backdropInfo == backdropInfo
	end
	function BackdropTemplateMixin:ApplyBackdrop()
		if self.backdropInfo and self.SetBackdrop then
			self:SetBackdrop(self.backdropInfo)
		end
	end
	function BackdropTemplateMixin:ClearBackdrop()
		self.backdropInfo = nil
		if self.SetBackdrop then
			self:SetBackdrop(nil)
		end
	end
	function BackdropTemplateMixin:GetEdgeSize()
		return (self.backdropInfo and self.backdropInfo.edgeSize) or 0
	end
	function BackdropTemplateMixin:SetBorderBlendMode() end
	_G.BackdropTemplateMixin = BackdropTemplateMixin
end

if not _G.Vector2DMixin then
	local Vector2DMixin = {}
	function Vector2DMixin:OnLoad(x, y) self.x, self.y = x or 0, y or 0 end
	function Vector2DMixin:GetXY() return self.x or 0, self.y or 0 end
	function Vector2DMixin:SetXY(x, y) self.x, self.y = x or 0, y or 0 end
	_G.Vector2DMixin = Vector2DMixin
	_G.CreateVector2D = function(x, y)
		local v = _G.CreateFromMixins(Vector2DMixin)
		v:OnLoad(x, y)
		return v
	end
end

if not _G.ItemLocationMixin then
	local ItemLocationMixin = {}
	function ItemLocationMixin:Clear()
		self.bagID = nil
		self.slotIndex = nil
		self.equipmentSlotIndex = nil
	end
	function ItemLocationMixin:SetBagAndSlot(bagID, slotIndex)
		self:Clear()
		self.bagID = bagID
		self.slotIndex = slotIndex
	end
	function ItemLocationMixin:GetBagAndSlot()
		return self.bagID, self.slotIndex
	end
	function ItemLocationMixin:SetEquipmentSlot(equipmentSlotIndex)
		self:Clear()
		self.equipmentSlotIndex = equipmentSlotIndex
	end
	function ItemLocationMixin:GetEquipmentSlot()
		return self.equipmentSlotIndex
	end
	function ItemLocationMixin:IsEquipmentSlot()
		return self.equipmentSlotIndex ~= nil
	end
	function ItemLocationMixin:IsBagAndSlot()
		return self.bagID ~= nil and self.slotIndex ~= nil
	end
	function ItemLocationMixin:HasAnyLocation()
		return self:IsEquipmentSlot() or self:IsBagAndSlot()
	end
	function ItemLocationMixin:IsValid()
		return self:HasAnyLocation()
	end
	function ItemLocationMixin:IsEqualTo(other)
		if not other then return false end
		return self.bagID == other.bagID and self.slotIndex == other.slotIndex and self.equipmentSlotIndex == other.equipmentSlotIndex
	end
	_G.ItemLocationMixin = ItemLocationMixin
	_G.ItemLocation = {
		CreateEmpty = function()
			return _G.CreateFromMixins(ItemLocationMixin)
		end,
		CreateFromBagAndSlot = function(_, bagID, slotIndex)
			local loc = _G.CreateFromMixins(ItemLocationMixin)
			loc:SetBagAndSlot(bagID, slotIndex)
			return loc
		end,
		CreateFromEquipmentSlot = function(_, equipmentSlotIndex)
			local loc = _G.CreateFromMixins(ItemLocationMixin)
			loc:SetEquipmentSlot(equipmentSlotIndex)
			return loc
		end,
	}
end

-------------------------------------------------------------------------------
-- 6. Math, Table, String & Formatting Utilities
-------------------------------------------------------------------------------
if not _G.Round then
	function _G.Round(value)
		if value < 0 then
			return ceil(value - 0.5)
		end
		return floor(value + 0.5)
	end
end

if not _G.Clamp then
	function _G.Clamp(value, minVal, maxVal)
		if value > maxVal then return maxVal
		elseif value < minVal then return minVal
		end
		return value
	end
end

if not _G.Saturate then
	function _G.Saturate(value)
		return _G.Clamp(value, 0, 1)
	end
end

if not _G.Lerp then
	function _G.Lerp(startValue, endValue, amount)
		return (1 - amount) * startValue + amount * endValue
	end
end

if not _G.CopyTable then
	function _G.CopyTable(settings, shallow)
		local copy = {}
		for k, v in pairs(settings) do
			if type(v) == 'table' and not shallow then
				copy[k] = _G.CopyTable(v)
			else
				copy[k] = v
			end
		end
		return copy
	end
end

if not _G.tIndexOf then
	function _G.tIndexOf(tbl, item)
		for i, v in ipairs(tbl) do
			if v == item then return i end
		end
	end
end

if not _G.tContains then
	function _G.tContains(tbl, item)
		for _, v in pairs(tbl) do
			if v == item then return true end
		end
		return false
	end
end

if not _G.tDeleteItem then
	function _G.tDeleteItem(tbl, item)
		local index = 1
		while tbl[index] do
			if item == tbl[index] then
				tremove(tbl, index)
			else
				index = index + 1
			end
		end
	end
end

if not _G.tInvert then
	function _G.tInvert(tbl)
		local inverted = {}
		for k, v in pairs(tbl) do
			inverted[v] = k
		end
		return inverted
	end
end

if not _G.tAppendAll then
	function _G.tAppendAll(tbl, addedArray)
		for i = 1, #addedArray do
			tinsert(tbl, addedArray[i])
		end
	end
end

if not _G.MergeTable then
	function _G.MergeTable(destination, source)
		for k, v in pairs(source) do
			destination[k] = v
		end
	end
end

if not _G.strsplittable then
	local strsplit = _G.strsplit
	function _G.strsplittable(delimiter, str, pieces)
		if not str then return {} end
		if strsplit then
			return { strsplit(delimiter, str, pieces) }
		end
		local res = {}
		for part in gmatch(str, '[^' .. delimiter .. ']+') do
			tinsert(res, part)
		end
		return res
	end
end

if not _G.WrapTextInColorCode then
	function _G.WrapTextInColorCode(text, colorHexString)
		return format('|c%s%s|r', tostring(colorHexString or 'ffffffff'), tostring(text or ''))
	end
end

if not _G.CreateTextureMarkup then
	function _G.CreateTextureMarkup(file, fileWidth, fileHeight, width, height, left, right, top, bottom, xOffset, yOffset)
		return format('|T%s:%d:%d:%d:%d:%d:%d:%d:%d:%d:%d|t',
			tostring(file or ''), height or 0, width or 0, xOffset or 0, yOffset or 0,
			fileWidth or 0, fileHeight or 0,
			floor((left or 0) * (fileWidth or 0)), floor((right or 1) * (fileWidth or 0)),
			floor((top or 0) * (fileHeight or 0)), floor((bottom or 1) * (fileHeight or 0)))
	end
end

do
	local origCreateAtlasMarkup = _G.CreateAtlasMarkup
	function _G.CreateAtlasMarkup(atlasName, width, height, offsetX, offsetY)
		if type(origCreateAtlasMarkup) == 'function' then
			local ok, res = pcall(origCreateAtlasMarkup, atlasName, width, height, offsetX, offsetY)
			if ok and type(res) == 'string' then
				return res
			end
		end
		local info = Compat.GetAtlasTextureInfo and Compat.GetAtlasTextureInfo(atlasName)
		if info and info.file then
			return format('|T%s:%d:%d:%d:%d|t', info.file, height or 14, width or 14, offsetX or 0, offsetY or 0)
		end
		return ''
	end
end

if not _G.StripHyperlinks then
	function _G.StripHyperlinks(text)
		if type(text) ~= 'string' then return text end
		text = gsub(text, '|H.-|h(.-)|h', '%1')
		text = gsub(text, '|c%x%x%x%x%x%x%x%x', '')
		text = gsub(text, '|r', '')
		text = gsub(text, '|T.-|t', '')
		return text
	end
end

if not _G.BreakUpLargeNumbers then
	function _G.BreakUpLargeNumbers(value, natural)
		local num = tonumber(value)
		if not num then return tostring(value or '') end
		local neg = num < 0
		num = abs(num)
		local intPart, fracPart = strmatch(format(natural and '%s' or '%.0f', num), '^(%d+)(%.?%d*)$')
		if not intPart then return tostring(value) end
		local k
		while true do
			intPart, k = gsub(intPart, '^(%d+)(%d%d%d)', '%1,%2')
			if k == 0 then break end
		end
		return (neg and '-' or '') .. intPart .. (fracPart or '')
	end
end

if not _G.AbbreviateNumbers then
	function _G.AbbreviateNumbers(value)
		local num = tonumber(value) or 0
		local absVal = abs(num)
		if absVal >= 1e9 then
			return format('%.1fB', num / 1e9)
		elseif absVal >= 1e6 then
			return format('%.1fM', num / 1e6)
		elseif absVal >= 1e3 then
			return format('%.1fK', num / 1e3)
		end
		return tostring(floor(num + 0.5))
	end
end
_G.AbbreviateLargeNumbers = _G.AbbreviateLargeNumbers or _G.AbbreviateNumbers

if not _G.SecondsToClock then
	function _G.SecondsToClock(seconds, displayZeroHours)
		seconds = max(0, tonumber(seconds) or 0)
		local hours = floor(seconds / 3600)
		local minutes = floor((seconds % 3600) / 60)
		local secs = floor(seconds % 60)
		if hours > 0 or displayZeroHours then
			return format('%d:%02d:%02d', hours, minutes, secs)
		end
		return format('%d:%02d', minutes, secs)
	end
end

if not _G.GetServerTime then
	local timeFunc = _G.time
	function _G.GetServerTime()
		return timeFunc and timeFunc() or 0
	end
end

if not _G.GetNormalizedRealmName then
	local GetRealmName = _G.GetRealmName
	function _G.GetNormalizedRealmName()
		local realm = GetRealmName and GetRealmName() or ''
		return gsub(realm, '[%s%-]', '')
	end
end

-- Ambiguate: preserve spaces in WoW-Prime dual names (only strip '-Realm')
if not _G.Ambiguate then
	function _G.Ambiguate(fullName, context)
		if type(fullName) ~= 'string' then return fullName end
		if context == 'short' or context == 'none' or context == 'guild' or context == 'mail' then
			local dash = strfind(fullName, '-', 1, true)
			if dash then
				return strsub(fullName, 1, dash - 1)
			end
		end
		return fullName
	end
end

-------------------------------------------------------------------------------
-- 7. C_Timer (zero-leak single OnUpdate dispatcher with real Cancel/Ticker)
-------------------------------------------------------------------------------
if not _G.C_Timer then
	local C_Timer = {}
	local active = {}
	local pool = {}
	local timerFrame = _G.CreateFrame('Frame', 'ElvUI_Compat335_TimerFrame')
	timerFrame:Hide()

	local TimerMT = {
		__index = {
			Cancel = function(self)
				self._cancelled = true
			end,
			IsCancelled = function(self)
				return self._cancelled == true
			end,
		},
	}

	local function acquireTimer(duration, callback, iterations)
		local t = tremove(pool) or setmetatable({}, TimerMT)
		t._duration = duration > 0 and duration or 0
		t._elapsed = 0
		t._callback = callback
		t._iterations = iterations
		t._cancelled = false
		return t
	end

	timerFrame:SetScript('OnUpdate', function(self, elapsed)
		local i = 1
		while i <= #active do
			local t = active[i]
			if t._cancelled then
				tremove(active, i)
				t._callback = nil
				tinsert(pool, t)
			else
				t._elapsed = t._elapsed + elapsed
				if t._elapsed >= t._duration then
					local cb = t._callback
					if t._iterations then
						t._iterations = t._iterations - 1
						if t._iterations <= 0 then
							t._cancelled = true
						else
							t._elapsed = t._elapsed - t._duration
						end
					else
						t._elapsed = t._elapsed - t._duration
					end
					if cb then
						local ok, err = pcall(cb, t)
						if not ok and _G.geterrorhandler then
							_G.geterrorhandler()(err)
						end
					end
					if t._cancelled then
						tremove(active, i)
						t._callback = nil
						tinsert(pool, t)
					else
						i = i + 1
					end
				else
					i = i + 1
				end
			end
		end
		if #active == 0 then
			self:Hide()
		end
	end)

	function C_Timer.After(duration, callback)
		if type(callback) ~= 'function' then return end
		local t = acquireTimer(tonumber(duration) or 0, callback, 1)
		tinsert(active, t)
		timerFrame:Show()
	end

	function C_Timer.NewTimer(duration, callback)
		local t = acquireTimer(tonumber(duration) or 0, callback, 1)
		tinsert(active, t)
		timerFrame:Show()
		return t
	end

	function C_Timer.NewTicker(duration, callback, iterations)
		local t = acquireTimer(tonumber(duration) or 0, callback, iterations)
		tinsert(active, t)
		timerFrame:Show()
		return t
	end

	_G.C_Timer = C_Timer
end

-------------------------------------------------------------------------------
-- 8. EventRegistry & Settings Bridge (3.3.5a InterfaceOptionsFrame)
-------------------------------------------------------------------------------
if not _G.EventRegistry then
	local EventRegistry = { _callbacks = {} }
	function EventRegistry:RegisterCallback(event, func, owner, ...)
		if not event or type(func) ~= 'function' then return end
		local list = self._callbacks[event]
		if not list then
			list = {}
			self._callbacks[event] = list
		end
		local key = owner or func
		list[key] = { func = func, owner = owner }
		return key
	end
	function EventRegistry:UnregisterCallback(event, owner)
		local list = self._callbacks[event]
		if list and owner then
			list[owner] = nil
		end
	end
	function EventRegistry:TriggerEvent(event, ...)
		local list = self._callbacks[event]
		if not list then return end
		for _, entry in pairs(list) do
			if entry.owner then
				pcall(entry.func, entry.owner, ...)
			else
				pcall(entry.func, ...)
			end
		end
	end
	function EventRegistry:RegisterFrameEventAndCallback(event, func, owner)
		return self:RegisterCallback(event, func, owner)
	end
	function EventRegistry:UnregisterFrameEventAndCallback(event, owner)
		return self:UnregisterCallback(event, owner)
	end
	_G.EventRegistry = EventRegistry
end

if not _G.Settings then
	local categories = {}
	local Settings = { _categories = categories }
	function Settings.RegisterCanvasLayoutCategory(frame, name)
		local cat = {
			ID = name,
			Name = name,
			frame = frame,
			GetID = function(self) return self.ID end,
			GetName = function(self) return self.Name end,
		}
		if frame then
			frame.name = frame.name or name
			if _G.InterfaceOptions_AddCategory then
				pcall(_G.InterfaceOptions_AddCategory, frame)
			end
		end
		categories[name] = cat
		return cat, cat
	end
	function Settings.RegisterCanvasLayoutSubcategory(parentCat, frame, name)
		local cat = {
			ID = name,
			Name = name,
			parent = parentCat and parentCat.Name or nil,
			frame = frame,
			GetID = function(self) return self.ID end,
			GetName = function(self) return self.Name end,
		}
		if frame then
			frame.name = frame.name or name
			frame.parent = cat.parent
			if _G.InterfaceOptions_AddCategory then
				pcall(_G.InterfaceOptions_AddCategory, frame)
			end
		end
		categories[name] = cat
		return cat, cat
	end
	function Settings.RegisterAddOnCategory(cat)
		if cat and cat.ID then
			categories[cat.ID] = cat
		end
	end
	function Settings.OpenToCategory(categoryID)
		local cat = categories[categoryID]
		if _G.InterfaceOptionsFrame_OpenToCategory then
			if cat and cat.frame then
				_G.InterfaceOptionsFrame_OpenToCategory(cat.frame)
				_G.InterfaceOptionsFrame_OpenToCategory(cat.frame)
			else
				_G.InterfaceOptionsFrame_OpenToCategory(categoryID)
			end
		end
	end
	function Settings.GetValue(name)
		return _G.GetCVar and _G.GetCVar(name)
	end
	function Settings.SetValue(name, val)
		if _G.SetCVar then
			_G.SetCVar(name, val)
		end
	end
	function Settings.GetSetting(name)
		return {
			GetValue = function() return Settings.GetValue(name) end,
			SetValue = function(_, v) Settings.SetValue(name, v) end,
		}
	end
	_G.Settings = Settings
end

if not _G.C_SettingsUtil then
	_G.C_SettingsUtil = {
		OpenSettingsPanel = function(catID)
			if _G.Settings and _G.Settings.OpenToCategory then
				_G.Settings.OpenToCategory(catID)
			end
		end,
	}
end

if not _G.ScrollUtil then
	_G.ScrollUtil = {
		InitScrollBoxListWithScrollBar = function() end,
		InitScrollBoxWithScrollBar = function() end,
		RegisterAlternateRowBehavior = function() end,
		AddManagedScrollBarVisibilityBehavior = function() end,
	}
end

if not _G.MenuUtil then
	_G.MenuUtil = {
		CreateContextMenu = function() end,
		CreateButton = function() end,
	}
end

if not _G.AuraUtil then
	local AuraUtil = {}
	function AuraUtil.ForEachAura(unit, filter, maxCount, func, usePackedAura)
		if not unit or not func then return end
		local index = 1
		local count = 0
		while true do
			if usePackedAura and _G.C_UnitAuras and _G.C_UnitAuras.GetAuraDataByIndex then
				local data = _G.C_UnitAuras.GetAuraDataByIndex(unit, index, filter)
				if not data then break end
				if func(data) then break end
			else
				local name, _, icon, stacks, debuffType, duration, expirationTime, source, isStealable, shouldConsolidate, spellId = _G.UnitAura(unit, index, filter)
				if not name then break end
				if func(name, icon, stacks, debuffType, duration, expirationTime, source, isStealable, shouldConsolidate, spellId) then break end
			end
			count = count + 1
			if maxCount and count >= maxCount then break end
			index = index + 1
		end
	end
	function AuraUtil.FindAuraByName(auraName, unit, filter)
		if not auraName or not unit then return end
		local index = 1
		while true do
			local name, _, icon, count, debuffType, duration, expirationTime, source, isStealable, shouldConsolidate, spellId = _G.UnitAura(unit, index, filter)
			if not name then break end
			if name == auraName then
				return name, icon, count, debuffType, duration, expirationTime, source, isStealable, shouldConsolidate, spellId
			end
			index = index + 1
		end
	end
	_G.AuraUtil = AuraUtil
end
