local E, L, V, P, G = unpack(ElvUI)
local PQ = E:NewModule('PrimeQoL', 'AceEvent-3.0', 'AceHook-3.0', 'AceTimer-3.0')

local _G = _G
local format, strfind, strlower, tonumber = string.format, string.find, string.lower, tonumber
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local GetNumPartyMembers = GetNumPartyMembers
local GetNumRaidMembers = GetNumRaidMembers
local SetRaidTarget = SetRaidTarget
local DoReadyCheck = DoReadyCheck

--------------------------------------------------------------------
-- 1. Floating Raid Markers Bar (/rmbar auto | always | hide)
--------------------------------------------------------------------
local rmBar

local function UpdateRaidMarkerVisibility()
	if not rmBar then return end
	local mode = E.db.general.primeRaidMarkers or 'auto'
	if mode == 'always' then
		rmBar:Show()
	elseif mode == 'hide' then
		rmBar:Hide()
	else
		local inGroup = (GetNumRaidMembers and GetNumRaidMembers() > 0) or (GetNumPartyMembers and GetNumPartyMembers() > 0)
		if inGroup then
			rmBar:Show()
		else
			rmBar:Hide()
		end
	end
end

function PQ:CreateRaidMarkersBar()
	if rmBar then return end

	local btnSize = 20
	local spacing = 3
	local totalButtons = 10 -- 8 markers + clear + readycheck
	local bar = CreateFrame('Frame', 'ElvUI_RaidMarkersBar', E.UIParent)
	bar:Size(totalButtons * btnSize + (totalButtons + 1) * spacing, btnSize + spacing * 2)
	bar:Point('TOP', E.UIParent, 'TOP', 0, -4)
	bar:SetTemplate('Transparent')
	bar:SetFrameStrata('LOW')

	-- Order: Skull(8), Cross(7), Square(6), Moon(5), Triangle(4), Diamond(3), Circle(2), Star(1), Clear(0), ReadyCheck
	local order = { 8, 7, 6, 5, 4, 3, 2, 1, 0 }
	for idx, mark in ipairs(order) do
		local btn = CreateFrame('Button', 'ElvUI_RaidMarkerBtn'..idx, bar)
		btn:Size(btnSize, btnSize)
		btn:Point('LEFT', bar, 'LEFT', spacing + (idx - 1) * (btnSize + spacing), 0)
		btn:SetTemplate('Default')
		btn:StyleButton()

		local tex = btn:CreateTexture(nil, 'ARTWORK')
		tex:SetInside(btn, 2, 2)
		if mark > 0 then
			tex:SetTexture([[Interface\TargetingFrame\UI-RaidTargetingIcons]])
			if _G.SetRaidTargetIconTexture then
				_G.SetRaidTargetIconTexture(tex, mark)
			end
		else
			tex:SetTexture(E.Media.Textures.Close)
			tex:SetVertexColor(0.9, 0.25, 0.25)
		end

		btn:SetScript('OnClick', function()
			if _G.UnitExists and _G.UnitExists('target') and SetRaidTarget then
				SetRaidTarget('target', mark)
			end
		end)
	end

	-- Ready Check button
	local rcBtn = CreateFrame('Button', 'ElvUI_RaidMarkerReadyCheck', bar)
	rcBtn:Size(btnSize, btnSize)
	rcBtn:Point('LEFT', bar, 'LEFT', spacing + 9 * (btnSize + spacing), 0)
	rcBtn:SetTemplate('Default')
	rcBtn:StyleButton()
	local rcTex = rcBtn:CreateTexture(nil, 'ARTWORK')
	rcTex:SetInside(rcBtn, 2, 2)
	rcTex:SetTexture([[Interface\RAIDFRAME\ReadyCheck-Ready]])
	rcBtn:SetScript('OnClick', function()
		if DoReadyCheck then DoReadyCheck() end
	end)

	E:CreateMover(bar, 'ElvUI_RaidMarkersMover', 'Панель рейд-меток', nil, nil, nil, 'ALL,GENERAL')
	rmBar = bar
	PQ.raidMarkersBar = bar
	UpdateRaidMarkerVisibility()
end

function PQ:ToggleRaidMarkersCommand(msg)
	local arg = strlower(msg or '')
	if arg == 'show' or arg == 'always' or arg == 'on' then
		E.db.general.primeRaidMarkers = 'always'
	elseif arg == 'hide' or arg == 'off' then
		E.db.general.primeRaidMarkers = 'hide'
	elseif arg == 'auto' then
		E.db.general.primeRaidMarkers = 'auto'
	else
		local cur = E.db.general.primeRaidMarkers or 'auto'
		E.db.general.primeRaidMarkers = (cur == 'auto' and 'always') or (cur == 'always' and 'hide') or 'auto'
	end
	UpdateRaidMarkerVisibility()
	E:Print('Панель рейд-меток: |cff1784d1'..tostring(E.db.general.primeRaidMarkers)..'|r (/rmbar auto | always | hide)')
end

--------------------------------------------------------------------
-- 2. Take All Mail ("Взять всё") on InboxFrame
--------------------------------------------------------------------
local takingMail = false
local takeAllBtn

local function StopTakeAllMail()
	takingMail = false
	if takeAllBtn then takeAllBtn:Enable() end
end

local function ProcessNextMail()
	if not takingMail or not _G.InboxFrame or not _G.InboxFrame:IsShown() then
		StopTakeAllMail()
		return
	end
	local numItems = _G.GetInboxNumItems and _G.GetInboxNumItems() or 0
	for i = numItems, 1, -1 do
		local _, _, _, _, money, cod, _, hasItem = _G.GetInboxHeaderInfo(i)
		if (cod or 0) == 0 then
			if money and money > 0 then
				_G.TakeInboxMoney(i)
				PQ:ScheduleTimer(ProcessNextMail, 0.25)
				return
			elseif hasItem and hasItem > 0 then
				_G.AutoLootMailItem(i)
				PQ:ScheduleTimer(ProcessNextMail, 0.25)
				return
			end
		end
	end
	StopTakeAllMail()
end

function PQ:SetupTakeAllMail()
	if takeAllBtn or not _G.InboxFrame then return end
	local S = E:GetModule('Skins')
	local btn = CreateFrame('Button', 'ElvUI_TakeAllMailButton', _G.InboxFrame, 'UIPanelButtonTemplate')
	btn:Size(105, 22)
	btn:Point('BOTTOM', _G.InboxFrame, 'BOTTOM', -10, 95)
	btn:SetText('Взять всё')
	if S and S.HandleButton then S:HandleButton(btn) end
	btn:SetScript('OnClick', function()
		if takingMail then return end
		takingMail = true
		btn:Disable()
		ProcessNextMail()
	end)
	_G.InboxFrame:HookScript('OnHide', StopTakeAllMail)
	takeAllBtn = btn
end

--------------------------------------------------------------------
-- 3. Train All Skills ("Изучить всё") on ClassTrainerFrame
--------------------------------------------------------------------
local trainAllBtn

function PQ:SetupTrainAllSkills()
	if trainAllBtn or not _G.ClassTrainerFrame then return end
	local S = E:GetModule('Skins')
	local btn = CreateFrame('Button', 'ElvUI_TrainAllButton', _G.ClassTrainerFrame, 'UIPanelButtonTemplate')
	btn:Size(105, 22)
	if _G.ClassTrainerTrainButton then
		btn:Point('RIGHT', _G.ClassTrainerTrainButton, 'LEFT', -4, 0)
	else
		btn:Point('BOTTOMRIGHT', _G.ClassTrainerFrame, 'BOTTOMRIGHT', -120, 80)
	end
	btn:SetText('Изучить всё')
	if S and S.HandleButton then S:HandleButton(btn) end
	btn:SetScript('OnClick', function()
		local num = _G.GetNumTrainerServices and _G.GetNumTrainerServices() or 0
		for i = 1, num do
			local _, _, serviceType = _G.GetTrainerServiceInfo(i)
			if serviceType == 'available' and _G.BuyTrainerService then
				_G.BuyTrainerService(i)
			end
		end
	end)
	trainAllBtn = btn
end

--------------------------------------------------------------------
-- 4. Tooltip Item & Spell Icons
--------------------------------------------------------------------
local function PrependTooltipIcon(tt, icon)
	if not tt or not icon then return end
	local name = tt.GetName and tt:GetName()
	local title = name and _G[name..'TextLeft1']
	if not title then return end
	local text = title:GetText()
	if text and not strfind(text, '|T', 1, true) then
		title:SetFormattedText('|T%s:16:16:0:0:64:64:5:59:5:59|t %s', icon, text)
	end
end

function PQ:SetupTooltipIcons()
	for _, tt in ipairs({ _G.GameTooltip, _G.ItemRefTooltip }) do
		if tt and tt.HookScript then
			tt:HookScript('OnTooltipSetItem', function(self)
				if not self.GetItem then return end
				local _, link = self:GetItem()
				if link and _G.GetItemIcon then
					PrependTooltipIcon(self, _G.GetItemIcon(link))
				end
			end)
			tt:HookScript('OnTooltipSetSpell', function(self)
				if not self.GetSpell then return end
				local spellName, _, spellID = self:GetSpell()
				local tex = (spellID and _G.GetSpellTexture and _G.GetSpellTexture(spellID))
					or (spellName and _G.GetSpellTexture and _G.GetSpellTexture(spellName))
				if tex then
					PrependTooltipIcon(self, tex)
				end
			end)
		end
	end
end

--------------------------------------------------------------------
-- Lifecycle
--------------------------------------------------------------------
function PQ:ADDON_LOADED(_, addonName)
	if addonName == 'Blizzard_TrainerUI' then
		PQ:SetupTrainAllSkills()
	end
end

function PQ:Initialize()
	if not _G.ElvUI_Compat335 then return end

	PQ:CreateRaidMarkersBar()
	PQ:SetupTakeAllMail()
	if _G.ClassTrainerFrame then
		PQ:SetupTrainAllSkills()
	end
	PQ:SetupTooltipIcons()

	PQ:RegisterEvent('PARTY_MEMBERS_CHANGED', UpdateRaidMarkerVisibility)
	PQ:RegisterEvent('RAID_ROSTER_UPDATE', UpdateRaidMarkerVisibility)
	PQ:RegisterEvent('PLAYER_ENTERING_WORLD', UpdateRaidMarkerVisibility)
	PQ:RegisterEvent('ADDON_LOADED')
	PQ.Initialized = true

	E:RegisterChatCommand('rmbar', function(msg) PQ:ToggleRaidMarkersCommand(msg) end)
	E:RegisterChatCommand('raidmarkers', function(msg) PQ:ToggleRaidMarkersCommand(msg) end)
end

E:RegisterModule(PQ:GetName())
