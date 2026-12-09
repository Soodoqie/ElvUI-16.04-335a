local E, L, V, P, G = unpack(ElvUI)
local AB = E:GetModule('ActionBars')

local _G = _G
local next = next
local wipe = wipe
local gsub = gsub
local unpack = unpack
local tinsert = tinsert
local CreateFrame = CreateFrame
local RegisterStateDriver = RegisterStateDriver
local InCombatLockdown = InCombatLockdown
local hooksecurefunc = hooksecurefunc

local GetAtlasInfo = C_Texture.GetAtlasInfo

AB.MICRO_CLASSIC = {}
AB.MICRO_BUTTONS = {
	'CharacterMicroButton',
	'SpellbookMicroButton',
	'ProfessionMicroButton',
	'TalentMicroButton',
	'ScribeMicroButton',
	not E.Forever and 'PlayerSpellsMicroButton' or nil,
	not E.Forever and 'AchievementMicroButton' or nil,
	'LegacyMicroButton',
	'QuestLogMicroButton',
	'GuildMicroButton',
	'SocialsMicroButton',
	'LFDMicroButton',
	'LFGMicroButton',
	not E.Forever and 'EJMicroButton' or nil,
	'CollectionsMicroButton',
	'MainMenuMicroButton',
	'HelpMicroButton',
	'StoreMicroButton',
	not E.Forever and 'HousingMicroButton' or nil,
	'WorldMapMicroButton',
	'PVPMicroButton' -- no offset required
}

do
	local meep = 12.125
	AB.MICRO_OFFSETS = {
		CharacterMicroButton	= 0.07 / meep,
		SpellbookMicroButton	= 1.05 / meep,
		ProfessionMicroButton	= 1.05 / meep,
		TalentMicroButton		= 2.04 / meep,
		PlayerSpellsMicroButton = 2.04 / meep,
		AchievementMicroButton	= 3.03 / meep,
		LegacyMicroButton		= 3.03 / meep, -- Forever, use achievement icon
		QuestLogMicroButton		= 4.02 / meep,
		GuildMicroButton		= 5.01 / meep, -- Retail
		SocialsMicroButton		= 5.01 / meep, -- Classic, use Guild button
		LFDMicroButton			= 6.00 / meep, -- Retail
		LFGMicroButton			= 6.00 / meep, -- Classic
		EJMicroButton			= 7.00 / meep,
		CollectionsMicroButton	= 8.00 / meep,
		MainMenuMicroButton		= (E.Classic and 10 or 9) / meep, -- flip these
		HelpMicroButton			= (E.Classic and 9 or 10) / meep, -- on classic
		StoreMicroButton		= 10.0 / meep,
		HousingMicroButton		= 11.0 / meep
	}
end

local microBar = CreateFrame('Frame', 'ElvUI_MicroBar', E.UIParent)
microBar:SetSize(100, 100)

function AB:GetMicroCoords(name, icons, character)
	local l, r, t, b = 0.17, 0.87, 0.5, 0.908

	if name == 'PVPMicroButton' or (character and name == 'CharacterMicroButton') then
		l, r, t, b = 0, 1, 0, 1
	elseif E.Forever and name == 'ProfessionMicroButton' then
		local atlas = not icons and GetAtlasInfo('UI-HUD-MicroMenu-Professions-Up')
		if atlas then -- trim off ~13%, tons of empty space around the actual icon
			local x, y = (atlas.rightTexCoord - atlas.leftTexCoord) * 0.125, (atlas.bottomTexCoord - atlas.topTexCoord) * 0.125
			l, r, t, b = atlas.leftTexCoord + x, atlas.rightTexCoord - x, atlas.topTexCoord + y, atlas.bottomTexCoord - y
		else
			l, r, t, b = 0.15, 0.85, 0.08, 0.92
		end
	elseif E.Modern or icons then
		local offset = AB.MICRO_OFFSETS[name]
		if offset then
			l, r = offset, offset + 0.065
			t, b = icons and 0.41 or 0.038, icons and 0.72 or 0.35
		end
	end

	return l, r, t, b
end

if _G.ElvUI_Compat335 then
	local floor = math.floor
	local match = string.match
	local pcall = pcall
	local UnregisterStateDriver = UnregisterStateDriver

	local MICRO_BUTTONS_335 = {
		'CharacterMicroButton',
		'SpellbookMicroButton',
		'TalentMicroButton',
		'AchievementMicroButton',
		'QuestLogMicroButton',
		'SocialsMicroButton',
		'GuildMicroButton',
		'PVPMicroButton',
		'LFDMicroButton',
		'EncounterJournalMicroButton',
		'ArtifactMicroButton',
		'PearkMicroButton',
		'StoreMicroButton',
		'TransmogrifyMicroButton',
		'MainMenuMicroButton',
		'HelpMicroButton',
	}
	AB.MICRO_BUTTONS_335 = MICRO_BUTTONS_335

	local OPTIONAL_MICRO_335 = {
		SocialsMicroButton = true,
		ArtifactMicroButton = true,
		PearkMicroButton = true,
	}

	local function MicroUsable335(name, btn)
		if not btn then return false end
		if not OPTIONAL_MICRO_335[name] then return true end
		return btn._elv_taken or (btn.IsShown and btn:IsShown())
	end

	local function OnEnter335(button)
		if AB.db and AB.db.microbar and AB.db.microbar.mouseover then
			E:UIFrameFadeIn(microBar, 0.2, microBar:GetAlpha(), AB.db.microbar.alpha)
		end
		if button and button ~= microBar then
			local target = button.backdrop or button
			if target.SetBackdropBorderColor then
				target:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
			end
			if E.private.actionbar.enable and AB.BindUpdate then
				AB:BindUpdate(button, 'MICRO')
			end
		end
	end

	local function OnLeave335(button)
		if AB.db and AB.db.microbar and AB.db.microbar.mouseover then
			E:UIFrameFadeOut(microBar, 0.2, microBar:GetAlpha(), 0)
		end
		if button and button ~= microBar then
			local target = button.backdrop or button
			if target.SetBackdropBorderColor then
				target:SetBackdropBorderColor(unpack(E.media.bordercolor))
			end
		end
	end

	local function ApplyMicroTex335(tex, button)
		if not tex then return end
		tex:ClearAllPoints()
		tex:SetInside(button.backdrop or button)
		tex:SetTexCoord(0.17, 0.87, 0.5, 0.908)
		if tex.SetDrawLayer then tex:SetDrawLayer('ARTWORK', 1) end
		tex:SetAlpha(1)
		tex:Show()
	end

	local function FixCharacterPortrait335()
		local btn = _G.CharacterMicroButton
		if not btn then return end

		local norm = btn.GetNormalTexture and btn:GetNormalTexture()
		if norm then
			norm:SetTexture([[Interface\Buttons\UI-MicroButton-Character-Up]])
			ApplyMicroTex335(norm, btn)
		end

		local pushed = btn.GetPushedTexture and btn:GetPushedTexture()
		if pushed then
			pushed:SetTexture([[Interface\Buttons\UI-MicroButton-Character-Down]])
			ApplyMicroTex335(pushed, btn)
		end

		local portrait = _G.MicroButtonPortrait
		if portrait then
			portrait:SetParent(btn)
			if _G.SetPortraitTexture then
				pcall(_G.SetPortraitTexture, portrait, 'player')
			end
			portrait:ClearAllPoints()
			portrait:SetInside(btn.backdrop or btn)
			if portrait.SetDrawLayer then portrait:SetDrawLayer('OVERLAY', 7) end
			portrait:SetTexCoord(0.2, 0.8, 0.0666, 0.9)
			portrait:SetAlpha(1)
			portrait:Show()
		end
	end

	local function FixPVPButton335()
		local btn = _G.PVPMicroButton
		if not btn then return end

		local norm = btn.GetNormalTexture and btn:GetNormalTexture()
		if norm then
			norm:SetTexture([[Interface\Buttons\UI-MicroButton-PVP-Up]])
			ApplyMicroTex335(norm, btn)
		end

		local pushed = btn.GetPushedTexture and btn:GetPushedTexture()
		if pushed then
			pushed:SetTexture([[Interface\Buttons\UI-MicroButton-PVP-Down]])
			ApplyMicroTex335(pushed, btn)
		end

		if btn:GetParent() ~= microBar then
			btn:SetParent(microBar)
		end
		if btn:GetAlpha() < 1 then
			btn:SetAlpha(1)
		end
	end

	local function FixGuildButton335()
		local btn = _G.GuildMicroButton
		if not btn then return end

		if _G.GuildMicroButtonTabard then
			_G.GuildMicroButtonTabard:Hide()
		end

		ApplyMicroTex335(btn.GetNormalTexture and btn:GetNormalTexture(), btn)
		ApplyMicroTex335(btn.GetPushedTexture and btn:GetPushedTexture(), btn)
	end

	local function FixMainMenu335()
		local btn = _G.MainMenuMicroButton
		if not btn then return end

		local norm = btn.GetNormalTexture and btn:GetNormalTexture()
		if norm then
			norm:SetTexture([[Interface\Buttons\UI-MicroButton-MainMenu-Up]])
			ApplyMicroTex335(norm, btn)
		end

		local pushed = btn.GetPushedTexture and btn:GetPushedTexture()
		if pushed then
			pushed:SetTexture([[Interface\Buttons\UI-MicroButton-MainMenu-Down]])
			ApplyMicroTex335(pushed, btn)
		end

		local disabled = btn.GetDisabledTexture and btn:GetDisabledTexture()
		if disabled then
			disabled:SetTexture([[Interface\Buttons\UI-MicroButton-MainMenu-Disabled]])
			ApplyMicroTex335(disabled, btn)
		end

		local perf = _G.MainMenuBarPerformanceBar or btn.PerformanceIndicator or btn.MainMenuBarPerformanceBar
		if perf then
			perf:SetAlpha(0)
			if perf.Hide then perf:Hide() end
		end
	end

	local function FixSpecialMicroButtons335()
		FixCharacterPortrait335()
		FixPVPButton335()
		FixGuildButton335()
		FixMainMenu335()
	end

	function AB:HandleMicroButton(button, name)
		if not button then return end

		if not button.backdrop then
			local f = CreateFrame('Frame', nil, button)
			if f.EnableMouse then f:EnableMouse(false) end
			f:SetFrameLevel(math.max((button:GetFrameLevel() or 1) - 1, 0))
			f:SetTemplate('Default', true)
			f:SetOutside(button)
			button.backdrop = f
		end

		button:SetParent(microBar)
		button:SetFrameLevel((microBar:GetFrameLevel() or 1) + 3)
		if button.EnableMouse then button:EnableMouse(true) end
		if button.SetHitRectInsets then button:SetHitRectInsets(0, 0, 0, 0) end

		local hl = button.GetHighlightTexture and button:GetHighlightTexture()
		if hl then
			if hl.Kill then
				hl:Kill()
			else
				hl:SetTexture(nil)
			end
		end

		if not button._elv_hooked then
			button._elv_hooked = true
			button:HookScript('OnEnter', OnEnter335)
			button:HookScript('OnLeave', OnLeave335)
		end

		ApplyMicroTex335(button.GetNormalTexture and button:GetNormalTexture(), button)
		ApplyMicroTex335(button.GetPushedTexture and button:GetPushedTexture(), button)
		ApplyMicroTex335(button.GetDisabledTexture and button:GetDisabledTexture(), button)

		if button == _G.CharacterMicroButton then
			FixCharacterPortrait335()
		elseif button == _G.PVPMicroButton then
			FixPVPButton335()
		elseif button == _G.GuildMicroButton then
			FixGuildButton335()
		elseif button == _G.MainMenuMicroButton then
			FixMainMenu335()
		end
	end

	local function CaptureAllMicroButtons335()
		for i = 1, #MICRO_BUTTONS_335 do
			local name = MICRO_BUTTONS_335[i]
			local btn = _G[name]
			if btn and btn.SetParent then
				if not btn.backdrop then
					pcall(AB.HandleMicroButton, AB, btn, name)
				end
				if btn:GetParent() ~= microBar then
					btn:SetParent(microBar)
				end
				if MicroUsable335(name, btn) then
					btn._elv_taken = true
				end
			end
		end
	end

	function AB:UpdateMicroBarVisibility()
		if InCombatLockdown() then
			AB.NeedsUpdateMicroBarVisibility = true
			AB:RegisterEvent('PLAYER_REGEN_ENABLED')
			return
		end
		if not microBar or not microBar.visibility or not AB.db or not AB.db.microbar then return end

		local db = AB.db.microbar
		local visibility = db.visibility or 'show'
		if match(visibility, '[\n\r]') then
			visibility = gsub(visibility, '[\n\r]', '')
			db.visibility = visibility
		end

		CaptureAllMicroButtons335()

		if not db.enabled then
			if UnregisterStateDriver then
				UnregisterStateDriver(microBar.visibility, 'visibility')
			end
			microBar.visibility:Hide()
			microBar:Hide()
			if microBar.backdrop then microBar.backdrop:Hide() end
			return
		end

		if microBar.backdrop then
			microBar.backdrop:SetShown(db.backdrop)
		end

		local cleanVis = AB:SanitizeStateCondition(visibility)
		if not cleanVis or cleanVis == '' or cleanVis == 'show' then
			if UnregisterStateDriver then
				UnregisterStateDriver(microBar.visibility, 'visibility')
			end
			microBar.visibility:Show()
			microBar:Show()
		else
			RegisterStateDriver(microBar.visibility, 'visibility', cleanVis)
		end
	end

	local updatingMicro335 = false
	function AB:UpdateMicroButtons()
		if updatingMicro335 or not microBar or not AB.db or not AB.db.microbar then return end
		updatingMicro335 = true

		local db = AB.db.microbar
		microBar.db = db

		CaptureAllMicroButtons335()

		local numRows = 1
		local index = 0
		local usedButtons = {}
		local offset = E:Scale(E.PixelMode and 1 or 3)
		local spacing = E:Scale(offset + (db.buttonSpacing or 2))
		local buttonsPerRow = db.buttonsPerRow or 12
		local width = db.buttonSize or 20
		local height = (db.keepSizeRatio and floor(width * 1.4)) or db.buttonHeight or floor(width * 1.4)

		for i = 1, #MICRO_BUTTONS_335 do
			local name = MICRO_BUTTONS_335[i]
			local button = _G[name]
			if button then
				button:SetParent(microBar)
				if not OPTIONAL_MICRO_335[name] or button._elv_taken then
					index = index + 1
					usedButtons[index] = button

					button:SetFrameLevel((microBar:GetFrameLevel() or 1) + 3)
					if button.EnableMouse then button:EnableMouse(true) end
					if button.SetHitRectInsets then button:SetHitRectInsets(0, 0, 0, 0) end

					if button.backdrop then
						button.backdrop:SetParent(button)
						if button.backdrop.EnableMouse then button.backdrop:EnableMouse(false) end
						button.backdrop:SetFrameLevel(math.max((button:GetFrameLevel() or 1) - 1, 0))
						button.backdrop:ClearAllPoints()
						button.backdrop:SetOutside(button)
					end

					button:Size(width, height)
					button:ClearAllPoints()

					if index == 1 then
						button:Point('TOPLEFT', microBar, 'TOPLEFT', offset, -offset)
					elseif (index - 1) % buttonsPerRow == 0 then
						local lastCol = usedButtons[index - buttonsPerRow]
						if lastCol then
							button:Point('TOP', lastCol, 'BOTTOM', 0, -spacing)
						else
							button:Point('TOPLEFT', microBar, 'TOPLEFT', offset, -offset)
						end
						numRows = numRows + 1
					else
						local prevBtn = usedButtons[index - 1]
						if prevBtn then
							button:Point('LEFT', prevBtn, 'RIGHT', spacing, 0)
						else
							button:Point('TOPLEFT', microBar, 'TOPLEFT', offset, -offset)
						end
					end

					ApplyMicroTex335(button.GetNormalTexture and button:GetNormalTexture(), button)
					ApplyMicroTex335(button.GetPushedTexture and button:GetPushedTexture(), button)
					ApplyMicroTex335(button.GetDisabledTexture and button:GetDisabledTexture(), button)
					button:Show()
				else
					button:Hide()
				end
			end
		end

		FixSpecialMicroButtons335()
		db.buttons = index

		if db.mouseover and not microBar:IsMouseOver() then
			microBar:SetAlpha(0)
		else
			microBar:SetAlpha(db.alpha or 1)
		end

		if index == 0 then
			microBar:Size(1, 1)
		else
			local buttonsInRow = (index > buttonsPerRow) and buttonsPerRow or index
			AB.MicroWidth = (((width + spacing) * buttonsInRow) - spacing) + (offset * 2)
			AB.MicroHeight = (((height + spacing) * numRows) - spacing) + (offset * 2)
			microBar:Size(AB.MicroWidth, AB.MicroHeight)
		end

		if microBar.backdrop then
			microBar.backdrop:ClearAllPoints()
			microBar.backdrop:SetAllPoints(microBar)
			microBar.backdrop:SetShown(db.enabled and db.backdrop)
		end

		if microBar.mover then
			if db.enabled then
				E:EnableMover(microBar.mover.name or microBar.mover:GetName())
			else
				E:DisableMover(microBar.mover.name or microBar.mover:GetName())
			end
		end

		updatingMicro335 = false
		AB:UpdateMicroBarVisibility()
	end

	AB.UpdateMicroPositionDimensions = AB.UpdateMicroButtons
	AB.UpdateMicroButtonsParent = AB.UpdateMicroButtons
	AB.UpdateMicroBarTextures = AB.UpdateMicroButtons

	function AB:UpdateMicroButtonTexture(name)
		local btn = _G[name]
		if not btn then return end
		ApplyMicroTex335(btn.GetNormalTexture and btn:GetNormalTexture(), btn)
		ApplyMicroTex335(btn.GetPushedTexture and btn:GetPushedTexture(), btn)
		ApplyMicroTex335(btn.GetDisabledTexture and btn:GetDisabledTexture(), btn)
		FixSpecialMicroButtons335()
	end

	function AB:SetupMicroBar()
		microBar:CreateBackdrop(AB.db.transparent and 'Transparent', nil, nil, nil, nil, nil, nil, nil, 0)
		microBar:Point('TOPLEFT', E.UIParent, 'TOPLEFT', 4, -48)
		microBar:SetFrameStrata('LOW')
		microBar:SetFrameLevel(1)
		microBar:EnableMouse(true)
		microBar:SetScript('OnEnter', OnEnter335)
		microBar:SetScript('OnLeave', OnLeave335)

		microBar.visibility = CreateFrame('Frame', nil, E.UIParent, 'SecureHandlerStateTemplate')
		microBar.visibility:SetScript('OnShow', function() microBar:Show() end)
		microBar.visibility:SetScript('OnHide', function() microBar:Hide() end)

		CaptureAllMicroButtons335()
		FixSpecialMicroButtons335()

		if _G.MainMenuMicroButton_SetNormal then
			pcall(hooksecurefunc, 'MainMenuMicroButton_SetNormal', FixMainMenu335)
		end
		if _G.MainMenuMicroButton_SetPushed then
			pcall(hooksecurefunc, 'MainMenuMicroButton_SetPushed', FixMainMenu335)
		end
		if _G.VehicleMenuBar_MoveMicroButtons then
			pcall(hooksecurefunc, 'VehicleMenuBar_MoveMicroButtons', function() AB:UpdateMicroButtons() end)
		end
		if _G.UpdateMicroButtons then
			pcall(hooksecurefunc, 'UpdateMicroButtons', function() AB:UpdateMicroButtons() end)
		end
		if _G.MoveMicroButtons then
			pcall(hooksecurefunc, 'MoveMicroButtons', function() AB:UpdateMicroButtons() end)
		end
		if _G.UIParent_ManageFramePositions then
			pcall(hooksecurefunc, 'UIParent_ManageFramePositions', function() AB:UpdateMicroButtons() end)
		end

		-- Always-alive event & escape watchdog on E.UIParent so Blizzard/WoW-Prime cannot
		-- leak micro buttons back onto the bottom of the screen even when microbar is disabled.
		local watcher335 = CreateFrame('Frame', nil, E.UIParent)
		watcher335:RegisterEvent('PLAYER_ENTERING_WORLD')
		watcher335:RegisterEvent('UNIT_ENTERED_VEHICLE')
		watcher335:RegisterEvent('UNIT_EXITED_VEHICLE')
		watcher335:RegisterEvent('UPDATE_BONUS_ACTIONBAR')
		watcher335:RegisterEvent('PLAYER_CONTROL_GAINED')
		watcher335:RegisterEvent('PLAYER_CONTROL_LOST')
		watcher335:RegisterEvent('UNIT_PORTRAIT_UPDATE')
		watcher335:RegisterEvent('PORTRAITS_UPDATED')
		watcher335:SetScript('OnEvent', function(_, event, unit)
			if (event == 'UNIT_ENTERED_VEHICLE' or event == 'UNIT_EXITED_VEHICLE' or event == 'UNIT_PORTRAIT_UPDATE') and unit ~= 'player' then
				return
			end
			AB:UpdateMicroButtons()
		end)

		local elapsed335 = 0
		watcher335:SetScript('OnUpdate', function(_, elapsed)
			elapsed335 = elapsed335 + elapsed
			if elapsed335 < 0.5 then return end
			elapsed335 = 0

			local escaped = false
			for i = 1, #MICRO_BUTTONS_335 do
				local btn = _G[MICRO_BUTTONS_335[i]]
				if btn and btn.GetParent and btn:GetParent() ~= microBar then
					escaped = true
					break
				end
			end

			if escaped then
				AB:UpdateMicroButtons()
			elseif AB.db and AB.db.microbar and AB.db.microbar.enabled then
				FixSpecialMicroButtons335()
			end
		end)

		E:CreateMover(microBar, 'MicrobarMover', L["Micro Bar"], nil, nil, nil, 'ALL,ACTIONBARS', nil, 'actionbar,microbar')
		AB:UpdateMicroButtons()
	end

	return
end

local function OnLeaveBar()
	return AB.db.microbar.mouseover and E:UIFrameFadeOut(microBar, 0.2, microBar:GetAlpha(), 0)
end

local watcher = 0
local function OnUpdate(self, elapsed)
	if watcher > 0.1 then
		if not self:IsMouseOver() then
			self.isMouseOver = nil
			self:SetScript('OnUpdate', nil)
			OnLeaveBar()
		end
		watcher = 0
	else
		watcher = watcher + elapsed
	end
end

local function OnEnter(button)
	if AB.db.microbar.mouseover and not microBar.isMouseOver then
		microBar.isMouseOver = true
		microBar:SetScript('OnUpdate', OnUpdate)
		E:UIFrameFadeIn(microBar, 0.2, microBar:GetAlpha(), AB.db.microbar.alpha)
	end

	if button:IsEnabled() then
		button:SetBackdropBorderColor(unpack(E.media.rgbvaluecolor))
	end

	-- when we skin it the normal isn't baked into the highlight texture so readd it
	local normal = button.GetNormalTexture and button:GetNormalTexture()
	if normal then
		normal:SetAlpha(1)
	end

	-- bag keybind support from actionbar module
	if E.private.actionbar.enable then
		AB:BindUpdate(button, 'MICRO')
	end
end

local function OnLeave(button)
	if button:IsEnabled() then
		button:SetBackdropBorderColor(unpack(E.media.bordercolor))
	end
end

function AB:HandleMicroCoords(button, name)
	local l, r, t, b = AB:GetMicroCoords(name, AB.db.microbar.useIcons, not E.Modern)

	local normal = button.GetNormalTexture and button:GetNormalTexture()
	if normal then
		normal:SetTexCoord(l, r, t, b)

		local pushed = button.GetPushedTexture and button:GetPushedTexture()
		pushed:SetTexCoord(l, r, t, b)
	end

	if button.FlashBorder then
		button.FlashBorder:SetTexCoord(l, r, t, b)
	end

	local disabled = button.GetDisabledTexture and button:GetDisabledTexture()
	if disabled then
		disabled:SetTexCoord(l, r, t, b)
	end
end

function AB:HandleMicroTextures(button, name)
	local highlight = button.GetHighlightTexture and button:GetHighlightTexture()
	if highlight then
		highlight:SetColorTexture(1, 1, 1, 0.2)
	end

	local normal = button.GetNormalTexture and button:GetNormalTexture()
	if not normal then -- no pushed yet either, probably character
		local pushed = button.GetPushedTexture and button:GetPushedTexture()
		if not pushed then
			button:SetPushedTexture(E.Media.Textures.White8x8)

			pushed = button.GetPushedTexture and button:GetPushedTexture()
			pushed:SetDrawLayer('OVERLAY', 1)
			pushed:SetAlpha(0.2)
			pushed:SetInside()
		end

		local color = E.media.rgbvaluecolor
		if color then
			pushed:SetVertexColor(color.r, color.g, color.b)
		end
	else
		local icons = AB.db.microbar.useIcons
		local character = not E.Modern and name == 'CharacterMicroButton' and E.Media.Textures.Black8x8
		local faction = name == 'PVPMicroButton' and ((E.myfaction == 'Horde' and E.Media.Textures.PVPHorde) or E.Media.Textures.PVPAlliance)
		local profession -- Forever, the book is used by Spellbook so take Blizzard's art
		if E.Forever and name == 'ProfessionMicroButton' then
			local atlas = not icons and GetAtlasInfo('UI-HUD-MicroMenu-Professions-Up')
			profession = atlas and atlas.file or [[Interface\ICONS\INV_SideTab_Professions_c60]]
		end

		local texture = faction or profession or (not character and AB.MICRO_OFFSETS[name] and E.Media.Textures.MicroBar)
		local stock = not E.Modern and not icons and AB.MICRO_CLASSIC[name] -- classic default icons from the game
		local pushed = button.GetPushedTexture and button:GetPushedTexture()
		if stock then
			normal:SetTexture(faction or stock.normal)
			pushed:SetTexture(character or faction or stock.pushed)
		elseif texture then
			normal:SetTexture(texture)
			pushed:SetTexture(character or texture)
		elseif character then
			normal:SetTexture()
			pushed:SetTexture(character)
		end

		if character then
			pushed:SetDrawLayer('OVERLAY', 1)
			pushed:SetBlendMode('ADD')
			pushed:SetAlpha(0.25)
		end

		normal:SetInside(button)
		pushed:SetInside(button)

		local color = E.media.rgbvaluecolor
		if color then
			pushed:SetVertexColor(color.r * 1.5, color.g * 1.5, color.b * 1.5)
		end

		local disabled = button.GetDisabledTexture and button:GetDisabledTexture()
		if disabled then
			if stock and stock.disabled then
				disabled:SetTexture(stock.disabled)
			else
				disabled:SetTexture(texture or nil)
			end

			disabled:SetDesaturated(true)
			disabled:SetInside(button)
		end

		if button.FlashBorder then
			button.FlashBorder:SetInside(button)

			if icons then
				button.FlashBorder:SetTexture(stock and (faction or stock.normal) or texture or character or nil)
			else
				button.FlashBorder:SetColorTexture(1, 1, 1, 0.2)
			end
		end
	end

	if button.PushedBackground then button.PushedBackground:SetTexture() end
	if button.PushedShadow then button.PushedShadow:SetTexture() end
	if button.FlashContent then button.FlashContent:SetTexture() end
	if button.Background then button.Background:SetTexture() end
	if button.Flash then button.Flash:SetTexture() end

	if button.PortraitMask then
		button.PortraitMask:Hide()
	end
end

function AB:HandleMicroButton(button, name)
	button:SetTemplate()
	button:HookScript('OnEnter', OnEnter)
	button:HookScript('OnLeave', OnLeave)
	button:SetHitRectInsets(0, 0, 0, 0)

	if not E.Modern then
		local pushed = button.GetPushedTexture and button:GetPushedTexture()
		local normal = button.GetNormalTexture and button:GetNormalTexture()
		local disabled = button.GetDisabledTexture and button:GetDisabledTexture()

		AB.MICRO_CLASSIC[name] = {
			pushed = pushed and pushed:GetTexture() or nil,
			normal = normal and normal:GetTexture() or nil,
			disabled = disabled and disabled:GetTexture() or nil
		}
	end

	AB:UpdateMicroButtonTexture(name)
end

function AB:UpdateMicroBarVisibility()
	if InCombatLockdown() then
		AB.NeedsUpdateMicroBarVisibility = true
		AB:RegisterEvent('PLAYER_REGEN_ENABLED')
		return
	end

	local visibility = AB:SanitizeStateCondition(gsub(AB.db.microbar.visibility, '[\n\r]', ''))
	RegisterStateDriver(microBar.visibility, 'visibility', (AB.db.microbar.enabled and visibility) or 'hide')
end

function AB:UpdateMicroButtonTexture(name)
	local button = _G[name]
	if not button then return end

	AB:HandleMicroTextures(button, name)
	AB:HandleMicroCoords(button, name)
end

function AB:UpdateMicroBarTextures()
	for _, name in next, AB.MICRO_BUTTONS do
		AB:UpdateMicroButtonTexture(name)
	end
end

do
	local unsorted = {}
	local sorted = {}
	local added = {}
	local sorting = {
		MainMenuMicroButton = E.Retail and 12 or 13,
		StoreMicroButton = E.Retail and 11 or 12,
		HousingMicroButton = E.Retail and 10 or 11,
		EJMicroButton = E.Retail and 9 or 10,
		CollectionsMicroButton = E.Retail and 8 or 9,
		PVPMicroButton = 7
	}

	function AB:ShownMicroButtons()
		wipe(unsorted)
		wipe(sorted)
		wipe(added)

		local microMenu = _G.MicroMenu
		local addedButtons = (microMenu and microMenu.RefreshButtons) and microMenu.addedButtons
		if addedButtons then
			for _, button in next, addedButtons do
				added[button] = true
			end
		end

		for _, name in next, AB.MICRO_BUTTONS do
			local button = _G[name]
			if button and button:IsShown() and (not addedButtons or added[button]) then
				local order = sorting[name]
				if order then
					tinsert(unsorted, order, name)
				else
					tinsert(unsorted, name)
				end
			end
		end

		for _, name in next, unsorted do
			tinsert(sorted, name)
		end

		return sorted
	end
end

do
	local commandKeys = {
		CharacterMicroButton = 'TOGGLECHARACTER0',
		SpellbookMicroButton = 'TOGGLESPELLBOOK',
		TalentMicroButton = 'TOGGLETALENTS',
		AchievementMicroButton = 'TOGGLEACHIEVEMENT',
		QuestLogMicroButton = 'TOGGLEQUESTLOG',
		GuildMicroButton = 'TOGGLEGUILDTAB',
		LFDMicroButton = 'TOGGLEGROUPFINDER',
		CollectionsMicroButton = 'TOGGLECOLLECTIONS',
		EJMicroButton = 'TOGGLEENCOUNTERJOURNAL',
		MainMenuMicroButton = 'TOGGLEGAMEMENU',
		StoreMicroButton = nil, -- special

		-- tbc specific
		SocialsMicroButton = 'TOGGLESOCIAL',
		WorldMapMicroButton = 'TOGGLEWORLDMAP',
		HelpMicroButton = nil, -- special
	}

	function AB:UpdateMicroButtons()
		local db = AB.db.microbar
		microBar.db = db

		microBar.backdrop:SetShown(db.backdrop)
		microBar.backdrop:ClearAllPoints()

		AB:MoverMagic(microBar)

		local btns = AB:ShownMicroButtons()
		db.buttons = #btns

		local buttonsPerRow = db.buttonsPerRow
		local backdropSpacing = db.backdropSpacing

		local _, horizontal, anchorUp, anchorLeft = AB:GetGrowth(db.point)
		local lastButton, anchorRowButton = microBar
		for i, name in next, btns do
			local button = _G[name]

			local columnIndex = i - buttonsPerRow
			local columnName = btns[columnIndex]
			local columnButton = _G[columnName]

			if not E.Modern then
				button.commandName = commandKeys[name] -- to support KB like retail
			end

			button.db = db

			if i == 1 or i == buttonsPerRow then
				anchorRowButton = button
			end

			button.handleBackdrop = true -- keep over HandleButton
			AB:HandleButton(microBar, button, i, lastButton, columnButton)

			lastButton = button
		end

		microBar:SetAlpha((db.mouseover and not microBar.isMouseOver and 0) or db.alpha)

		AB:HandleBackdropMultiplier(microBar, backdropSpacing, db.buttonSpacing, db.widthMult, db.heightMult, anchorUp, anchorLeft, horizontal, lastButton, anchorRowButton)
		AB:HandleBackdropMover(microBar, backdropSpacing)
		AB:HandleTicketButton()

		if microBar.mover then
			if db.enabled then
				E:EnableMover(microBar.mover.name)
			else
				E:DisableMover(microBar.mover.name)
			end
		end

		AB:UpdateMicroBarVisibility()
	end
end

function AB:HandleCharacterPortrait()
	self.Portrait:SetInside()
end

function AB:HasTicketButton()
	local microMenu = _G.MicroMenu
	if microMenu and microMenu.UpdateHelpTicketButtonAnchor then
		return microMenu
	end
end

function AB:HandleTicketButton()
	if AB:HasTicketButton() then
		AB:UpdateHelpTicketButtonAnchor()
	end
end

function AB:UpdateHelpTicketButtonAnchor()
	local ticket = _G.HelpOpenWebTicketButton
	if not ticket then return end

	local first = _G[AB.MICRO_BUTTONS[1]]
	if first then
		local db = AB.db.microbar
		local size = ((db.keepSizeRatio and db.buttonSize) or db.buttonHeight) or 20
		local height = (size * 0.5) + 7
		local _, y = first:GetCenter()
		local middle = E.screenHeight * 0.5

		ticket:ClearAllPoints()
		ticket:SetPoint('CENTER', first, 0, (y and y >= middle) and -height or height)
	end
end

function AB:MicroMenuRefreshButtons()
	for _, button in next, self.addedButtons do
		if button:GetParent() ~= microBar then
			button:SetParent(microBar)
		end
	end
end

function AB:MicroBar_PostDrag()
	AB:HandleTicketButton()
end

function AB:SetupMicroBar()
	microBar:CreateBackdrop(AB.db.transparent and 'Transparent', nil, nil, nil, nil, nil, nil, nil, 0)
	microBar:Point('TOPLEFT', E.UIParent, 'TOPLEFT', 4, -48)
	microBar:EnableMouse(false)

	microBar.visibility = CreateFrame('Frame', nil, E.UIParent, 'SecureHandlerStateTemplate')
	microBar.visibility:SetScript('OnShow', function() microBar:Show() end)
	microBar.visibility:SetScript('OnHide', function() microBar:Hide() end)

	for _, name in next, AB.MICRO_BUTTONS do
		local button = _G[name]
		if button then
			button:SetParent(microBar)
			AB:HandleMicroButton(button, name)

			if E.Modern or (name == 'MainMenuMicroButton' or name == 'GuildMicroButton') then
				hooksecurefunc(button, (E.Modern and 'SetHighlightAtlas') or (E.Classic and 'SetPushedTexture') or 'SetHighlightTexture', function()
					AB:UpdateMicroButtonTexture(name)
				end)

				if name == 'CharacterMicroButton' then
					hooksecurefunc(button, 'SetPushed', AB.HandleCharacterPortrait)
					hooksecurefunc(button, 'SetNormal', AB.HandleCharacterPortrait)
				end
			elseif name == 'TalentMicroButton' and (_G.TalentMicroButtonAlert and E.global.general.disableTutorialButtons) then
				_G.TalentMicroButtonAlert:Kill()
			end
		end
	end

	-- With this method we might don't taint anything. Instead of using :Kill()
	local PerformanceBar = _G.MainMenuMicroButton.PerformanceIndicator or _G.MainMenuMicroButton.MainMenuBarPerformanceBar or _G.MainMenuBarPerformanceBar
	if PerformanceBar then
		PerformanceBar:SetAlpha(0)
		PerformanceBar:SetScale(0.00001)
	end

	if _G.UpdateMicroButtons then
		AB:SecureHook('UpdateMicroButtons')
	end

	local microMenu = AB:HasTicketButton()
	if microMenu then
		if microMenu.BorderArt then
			microMenu.BorderArt:SetAlpha(0)
		end

		if microMenu.BackgroundArt then
			microMenu.BackgroundArt:SetAlpha(0)
		end

		hooksecurefunc(microMenu, 'UpdateHelpTicketButtonAnchor', AB.UpdateHelpTicketButtonAnchor)

		if microMenu.RefreshButtons then
			hooksecurefunc(microMenu, 'RefreshButtons', AB.MicroMenuRefreshButtons)
		end
	end

	if not E.Retail and _G.SetLookingForGroupUIAvailable then
		hooksecurefunc('SetLookingForGroupUIAvailable', AB.UpdateMicroButtons)
	end

	if _G.MicroButtonPortrait then
		_G.MicroButtonPortrait:SetInside(_G.CharacterMicroButton)
	end

	if _G.PVPMicroButtonTexture then
		_G.PVPMicroButtonTexture:SetAlpha(0)
	end

	E:CreateMover(microBar, 'MicrobarMover', L["Micro Bar"], nil, nil, AB.MicroBar_PostDrag, 'ALL,ACTIONBARS', nil, 'actionbar,microbar')
end
