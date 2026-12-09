local E, L, V, P, G = unpack(ElvUI)
local M = E:GetModule('WorldMap')

local _G = _G
local abs = abs
local next = next
local strfind = strfind

local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc
local IsPlayerMoving = IsPlayerMoving
local SetUIPanelAttribute = SetUIPanelAttribute
local PlayerMovementFrameFader = PlayerMovementFrameFader

local GetCVar = C_CVar.GetCVar

local NOT_APPLICABLE = NOT_APPLICABLE or 'N/A'
local MOUSE_LABEL = _G.MOUSE_LABEL:gsub('|[TA].-|[ta]','')

local CoordsHolder
local INVERTED_POINTS = {
	TOPLEFT = 'BOTTOMLEFT',
	TOPRIGHT = 'BOTTOMRIGHT',
	BOTTOMLEFT = 'TOPLEFT',
	BOTTOMRIGHT = 'TOPRIGHT',
	TOP = 'BOTTOM',
	BOTTOM = 'TOP',
}

-- this will be updated later
local smallerMapScale = 0.8
local worldMapStrata = E.Modern and 'MEDIUM' or 'HIGH'

local function SyncWorldMapDropDown(list)
	if not list then return end
	if E.global and E.global.general and E.global.general.smallerWorldMap then
		local uiScale = _G.UIParent and _G.UIParent.GetScale and _G.UIParent:GetScale()
		if uiScale and list.GetScale and list.SetScale and list:GetScale() ~= uiScale then
			list:SetScale(uiScale)
		end
	end
	if _G.WorldMapFrame and _G.WorldMapFrame:IsShown() then
		if list.SetFrameStrata then
			list:SetFrameStrata('FULLSCREEN_DIALOG')
		end
		local mapLevel = (_G.WorldMapFrame.GetFrameLevel and _G.WorldMapFrame:GetFrameLevel()) or 0
		if list.GetFrameLevel and list.SetFrameLevel then
			local listLevel = list:GetFrameLevel() or 0
			if listLevel <= mapLevel + 5 then
				listLevel = mapLevel + 20
				list:SetFrameLevel(listLevel)
			end
			local listName = list.GetName and list:GetName()
			if listName then
				local bd1 = _G[listName..'Backdrop']
				local bd2 = _G[listName..'MenuBackdrop']
				if bd1 and bd1.SetFrameLevel then bd1:SetFrameLevel(listLevel) end
				if bd2 and bd2.SetFrameLevel then bd2:SetFrameLevel(listLevel) end
				local numBtns = list.numButtons or _G.UIDROPDOWNMENU_MAXBUTTONS or 32
				for i = 1, numBtns do
					local btn = _G[listName..'Button'..i]
					if btn then
						if btn.SetFrameLevel and (btn:GetFrameLevel() or 0) <= listLevel then
							btn:SetFrameLevel(listLevel + 2)
						end
						if btn.EnableMouse then
							btn:EnableMouse(true)
						end
					end
				end
			end
		end
	end
end

local function BlobFrameHide()
	M.blobWasVisible = nil
end

local function BlobFrameShow()
	M.blobWasVisible = true
end

function M:PLAYER_REGEN_ENABLED()
	local blob = _G.WorldMapBlobFrame
	local detail = _G.WorldMapDetailFrame
	local WorldMapFrame = _G.WorldMapFrame
	if not (blob and detail and WorldMapFrame) then return end

	blob.SetFrameLevel = nil
	blob.SetScale = nil
	blob.Hide = nil
	blob.Show = nil

	local frameLevel = (detail:GetFrameLevel() or 1) + 1
	blob:SetParent(WorldMapFrame)
	blob:ClearAllPoints()
	blob:SetPoint('TOPLEFT', detail)
	local settings = _G.WORLDMAP_SETTINGS
	blob:SetScale(self.blobNewScale or (settings and settings.size) or 1)
	blob:SetFrameLevel(frameLevel)
	blob:SetFrameLevel(frameLevel)

	if self.blobWasVisible then
		blob:Show()
	end

	if settings and settings.selectedQuest and blob.DrawQuestBlob then
		blob:DrawQuestBlob(settings.selectedQuest.questId, false)
	end

	if self.blobWasVisible then
		if _G.WorldMapBlobFrame_CalculateHitTranslations then
			_G.WorldMapBlobFrame_CalculateHitTranslations()
		end
		if settings and settings.selectedQuest and not settings.selectedQuest.completed and blob.DrawQuestBlob then
			blob:DrawQuestBlob(settings.selectedQuest.questId, true)
		end
	end
end

function M:PLAYER_REGEN_DISABLED()
	local blob = _G.WorldMapBlobFrame
	local WorldMapFrame = _G.WorldMapFrame
	if not (blob and WorldMapFrame) then return end

	self.blobWasVisible = WorldMapFrame:IsShown() and blob:IsShown()
	blob:SetParent(nil)
	blob:ClearAllPoints()
	blob:SetPoint('TOP', _G.UIParent, 'BOTTOM')
	blob:Hide()
	blob.Hide = BlobFrameHide
	blob.Show = BlobFrameShow
	blob.SetFrameLevel = E.noop
	blob.SetScale = E.noop
	self.blobNewScale = nil
end

function M:ToggleMapFramerate()
	local WorldMapFrame = _G.WorldMapFrame
	local settings = _G.WORLDMAP_SETTINGS
	if not WorldMapFrame then return end
	if not settings or settings.size == _G.WORLDMAP_FULLMAP_SIZE or settings.size == _G.WORLDMAP_QUESTLIST_SIZE then
		WorldMapFrame:SetAttribute('UIPanelLayout-area', 'center')
		WorldMapFrame:SetAttribute('UIPanelLayout-allowOtherPanels', true)
		WorldMapFrame:SetScale(1)
	end
end

-- Blizzards maximize rebuilds the canvas after our resize, calling map methods from this hook taints SetPassThroughButtons
function M:SetLargeWorldMap()
	local WorldMapFrame = _G.WorldMapFrame
	WorldMapFrame:SetParent(E.UIParent)
	WorldMapFrame:SetFrameStrata(worldMapStrata)
	WorldMapFrame:SetScale(1)
end

function M:SetSmallWorldMap()
	local WorldMapFrame = _G.WorldMapFrame
	if _G.ElvUI_Compat335 then
		WorldMapFrame:SetFrameStrata(worldMapStrata)
		WorldMapFrame:SetScale(1)
		if _G.WorldMapTooltip then
			_G.WorldMapTooltip:OffsetFrameLevel(100, _G.WorldMapDetailFrame or WorldMapFrame)
		end
		return
	end

	WorldMapFrame:SetParent(E.UIParent)
	WorldMapFrame:SetFrameStrata(worldMapStrata)

	if not E.Modern then
		WorldMapFrame:EnableMouse(false)
		WorldMapFrame:EnableKeyboard(false)
		WorldMapFrame:SetScale(smallerMapScale)

		if _G.WorldMapTooltip then
			_G.WorldMapTooltip:OffsetFrameLevel(100, WorldMapFrame.ScrollContainer or _G.WorldMapDetailFrame or WorldMapFrame)
		end
	elseif not WorldMapFrame:IsMaximized() then
		WorldMapFrame:ClearAllPoints()
		WorldMapFrame:Point('TOPLEFT', E.UIParent, 'TOPLEFT', 16, -94)
	end
end

function M:UpdateMaximizedSize()
	local WorldMapFrame = _G.WorldMapFrame
	local width, height = WorldMapFrame:GetSize()
	local magicNumber = (1 - smallerMapScale) * 100
	WorldMapFrame:Size((width * smallerMapScale) - (magicNumber + 2), (height * smallerMapScale) - 2)
end

function M:SynchronizeDisplayState()
	local WorldMapFrame = _G.WorldMapFrame
	if WorldMapFrame:IsMaximized() then
		WorldMapFrame:ClearAllPoints()
		WorldMapFrame:Point('CENTER', E.UIParent)
	end
end

local inRestrictedArea = false
function M:UpdateRestrictedArea()
	if E.MapInfo.x and E.MapInfo.y then
		inRestrictedArea = false
	else
		inRestrictedArea = true
		CoordsHolder.playerCoords:SetFormattedText('%s:   %s', L["Player"], NOT_APPLICABLE)
	end
end

function M:UpdateCoords(OnShow)
	local WorldMapFrame = _G.WorldMapFrame
	if not WorldMapFrame:IsShown() then return end

	local sc = WorldMapFrame.ScrollContainer
	if sc and sc.IsMouseOver and sc.GetNormalizedCursorPosition then
		if sc:IsMouseOver() then
			local x, y = sc:GetNormalizedCursorPosition()
			if x and y and x >= 0 and y >= 0 then
				CoordsHolder.mouseCoords:SetFormattedText('%s:   %.2f, %.2f', MOUSE_LABEL, x * 100, y * 100)
			else
				CoordsHolder.mouseCoords:SetText('')
			end
		else
			CoordsHolder.mouseCoords:SetText('')
		end
	elseif _G.WorldMapDetailFrame and _G.WorldMapDetailFrame:IsMouseOver() then
		local detail = _G.WorldMapDetailFrame
		local scale = detail:GetEffectiveScale()
		local left, top = detail:GetLeft(), detail:GetTop()
		local width, height = detail:GetWidth(), detail:GetHeight()
		if scale and scale > 0 and left and top and width and width > 0 and height and height > 0 then
			local cx, cy = _G.GetCursorPosition()
			local x = (cx / scale - left) / width
			local y = (top - cy / scale) / height
			if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
				CoordsHolder.mouseCoords:SetFormattedText('%s:   %.2f, %.2f', MOUSE_LABEL, x * 100, y * 100)
			else
				CoordsHolder.mouseCoords:SetText('')
			end
		else
			CoordsHolder.mouseCoords:SetText('')
		end
	else
		CoordsHolder.mouseCoords:SetText('')
	end

	if not inRestrictedArea and (OnShow or E.MapInfo.coordsWatching) then
		if E.MapInfo.x and E.MapInfo.y then
			CoordsHolder.playerCoords:SetFormattedText('%s:   %.2f, %.2f', L["Player"], (E.MapInfo.xText or 0), (E.MapInfo.yText or 0))
		else
			CoordsHolder.playerCoords:SetFormattedText('%s:   %s', L["Player"], NOT_APPLICABLE)
		end
	end
end

function M:PositionCoords()
	local db = E.global.general.WorldMapCoordinates
	local position = db.position
	local xOffset = db.xOffset
	local yOffset = db.yOffset

	local x, y = 5, 5
	if strfind(position, 'RIGHT') then x = -5 end
	if strfind(position, 'TOP') then y = -5 end

	if not CoordsHolder then
		M:CreateCoordsHolder()
	end

	local mapAnchor = _G.WorldMapFrame.ScrollContainer or _G.WorldMapDetailFrame or _G.WorldMapFrame
	CoordsHolder.playerCoords:ClearAllPoints()
	CoordsHolder.playerCoords:Point(position, mapAnchor, position, x + xOffset, y + yOffset)
	CoordsHolder.mouseCoords:ClearAllPoints()
	CoordsHolder.mouseCoords:Point(position, CoordsHolder.playerCoords, INVERTED_POINTS[position], 0, y)
end

function M:GetCursorPosition()
	local s = _G.WorldMapFrame:GetScale()
	local sc = _G.WorldMapFrame.ScrollContainer
	local x, y = self.hooks[sc].GetCursorPosition(sc)

	return x / s, y / s
end

function M:MapShouldFade()
	-- normally we would check GetCVarBool('mapFade') here instead of the setting
	return E.global.general.fadeMapWhenMoving and not _G.WorldMapFrame:IsMouseOver()
end

function M:MapFadeOnUpdate(elapsed)
	self.elapsed = (self.elapsed or 0) + elapsed
	if self.elapsed > 0.1 then
		self.elapsed = 0

		local object = self.FadeObject
		local settings = object and object.FadeSettings
		if not settings then return end

		local fadeOut = IsPlayerMoving() and (not settings.fadePredicate or settings.fadePredicate())
		local endAlpha = (fadeOut and (settings.minAlpha or 0.5)) or settings.maxAlpha or 1
		local startAlpha = _G.WorldMapFrame:GetAlpha()

		if abs(endAlpha - startAlpha) < 0.001 then return end -- dont restart the fade ten times a second while the map is open

		object.timeToFade = settings.durationSec or 0.5
		object.startAlpha = startAlpha
		object.endAlpha = endAlpha
		object.diffAlpha = endAlpha - startAlpha

		if object.fadeTimer then
			object.fadeTimer = nil
		end

		E:UIFrameFade(_G.WorldMapFrame, object)
	end
end

local fadeFrame
function M:StopMapFromFading()
	if fadeFrame then
		fadeFrame:Hide()
	end
end

function M:UpdateMapMaxOpacity() -- currently only executes on Wrath
	local settings = fadeFrame and fadeFrame.FadeObject and fadeFrame.FadeObject.FadeSettings
	if not settings then return end

	local opacity = not _G.WorldMapFrame.isMaximized and GetCVar('worldMapOpacity')
	settings.maxAlpha = opacity and (0.5 + (1.0 - opacity) * 0.50) or 1
end

function M:EnableMapFading(frame)
	if not fadeFrame then
		fadeFrame = CreateFrame('FRAME')
		fadeFrame:SetScript('OnUpdate', M.MapFadeOnUpdate)
		frame:HookScript('OnHide', M.StopMapFromFading)

		fadeFrame.FadeObject = {}
		fadeFrame.FadeObject.FadeSettings = {}

		if _G.WorldMapFrame_SaveOpacity then -- currently only Wrath
			hooksecurefunc('WorldMapFrame_SaveOpacity', M.UpdateMapMaxOpacity)
			hooksecurefunc(_G.WorldMapFrame, 'OnFrameSizeChanged', M.UpdateMapMaxOpacity)
		end
	end

	local settings = fadeFrame.FadeObject.FadeSettings
	settings.fadePredicate = M.MapShouldFade
	settings.durationSec = E.global.general.fadeMapDuration
	settings.minAlpha = E.global.general.mapAlphaWhenMoving
	settings.maxAlpha = 1

	fadeFrame:Show()
end

function M:UpdateMapFade(minAlpha, maxAlpha, durationSec, fadePredicate) -- self is frame
	if self:IsShown() and (self == _G.WorldMapFrame and fadePredicate ~= M.MapShouldFade) then
		-- blizzard spams code in OnUpdate and doesnt finish their functions, so we shut their fader down :L
		PlayerMovementFrameFader.RemoveFrame(self)

		-- replacement function which is complete :3
		if E.global.general.fadeMapWhenMoving then
			M:EnableMapFading(self)
		end

		-- we can't use the blizzard function because `durationSec` was never finished being implimented?
		-- PlayerMovementFrameFader.AddDeferredFrame(self, E.global.general.mapAlphaWhenMoving, 1, E.global.general.fadeMapDuration, M.MapShouldFade)
	end
end

function M:WorldMap_FirstShow()
	local frame = _G.WorldMapFrame
	if E.global.general.smallerWorldMap then
		if E.Modern and frame:IsMaximized() then
			M:SetLargeWorldMap()
		else
			M:SetSmallWorldMap()
		end
	end

	M:Unhook(frame, 'OnShow') -- only need the first
end

function M:WorldMap_OnShow()
	if not E.Modern and E.global.general.fadeMapWhenMoving then
		M:EnableMapFading(_G.WorldMapFrame)
	end

	if CoordsHolder and not M.CoordsTimer then
		M:UpdateCoords(true)
		M.CoordsTimer = M:ScheduleRepeatingTimer('UpdateCoords', 0.1)
	end
end

function M:WorldMap_OnHide()
	if M.CoordsTimer then
		M:CancelTimer(M.CoordsTimer)
		M.CoordsTimer = nil
	end
end

function M:CreateCoordsHolder()
	if not CoordsHolder then
		CoordsHolder = CreateFrame('Frame', 'ElvUI_CoordsHolder', _G.WorldMapFrame)
		CoordsHolder:SetFrameStrata(not E.Modern and not E.global.general.smallerWorldMap and 'FULLSCREEN' or 'MEDIUM')
		CoordsHolder:SetFrameLevel(10)
	end

	if not CoordsHolder.playerCoords then
		CoordsHolder.playerCoords = CoordsHolder:CreateFontString(nil, 'OVERLAY')
		CoordsHolder.playerCoords:SetTextColor(1, 1 ,0)
		CoordsHolder.playerCoords:SetFontObject('NumberFontNormal')
		CoordsHolder.playerCoords:SetText(L["Player"]..':   0, 0')
	end

	if not CoordsHolder.mouseCoords then
		CoordsHolder.mouseCoords = CoordsHolder:CreateFontString(nil, 'OVERLAY')
		CoordsHolder.mouseCoords:SetTextColor(1, 1 ,0)
		CoordsHolder.mouseCoords:SetFontObject('NumberFontNormal')
		CoordsHolder.mouseCoords:SetText(MOUSE_LABEL..':   0, 0')
	end
end

function M:Initialize()
	self.Initialized = true

	if not E.private.general.worldMap then return end

	local WorldMapFrame = _G.WorldMapFrame
	if E.global.general.WorldMapCoordinates.enable then
		M:PositionCoords()

		-- Blizzard WorldMapCoordsPanel: CursorCoords / PlayerCoords
		-- Remove them as long as our coords are enabled to avoid double coords
		local overlayFrames = E.Modern and WorldMapFrame.overlayFrames
		if overlayFrames then
			for _, frame in next, overlayFrames do
				if frame.PlayerCoords and frame.CursorCoords then
					frame:Kill()
					break
				end
			end
		end

		E:RegisterEventForObject('LOADING_SCREEN_DISABLED', E.MapInfo, M.UpdateRestrictedArea)
		E:RegisterEventForObject('ZONE_CHANGED_NEW_AREA', E.MapInfo, M.UpdateRestrictedArea)
		E:RegisterEventForObject('ZONE_CHANGED_INDOORS', E.MapInfo, M.UpdateRestrictedArea)
		E:RegisterEventForObject('ZONE_CHANGED', E.MapInfo, M.UpdateRestrictedArea)
	end

	if E.global.general.smallerWorldMap then
		smallerMapScale = E.global.general.smallerWorldMapScale

		if _G.ElvUI_Compat335 then
			if _G.BlackoutWorld then
				_G.BlackoutWorld:SetTexture(nil)
			end

			WorldMapFrame:EnableMouse(false)
			WorldMapFrame.EnableMouse = E.noop

			WorldMapFrame:SetParent(E.UIParent)
			WorldMapFrame.SetParent = E.noop

			WorldMapFrame:EnableKeyboard(false)
			WorldMapFrame.EnableKeyboard = E.noop

			if SetUIPanelAttribute then
				SetUIPanelAttribute(WorldMapFrame, 'area', 'center')
				SetUIPanelAttribute(WorldMapFrame, 'allowOtherPanels', true)
			end
			if WorldMapFrame.SetAttribute then
				WorldMapFrame:SetAttribute('UIPanelLayout-area', 'center')
				WorldMapFrame:SetAttribute('UIPanelLayout-allowOtherPanels', true)
			end
			WorldMapFrame:SetScale(1)

			if _G.ToggleMapFramerate then
				self:SecureHook('ToggleMapFramerate')
			end

			if _G.WorldMapDetailFrame then
				hooksecurefunc(_G.WorldMapDetailFrame, 'SetScale', function(_, scale)
					self.blobNewScale = scale
				end)
			end

			if _G.WorldMapBlobFrame then
				self:RegisterEvent('PLAYER_REGEN_ENABLED')
				self:RegisterEvent('PLAYER_REGEN_DISABLED')
			end

			if _G.WorldMapQuestPOI_OnLeave then
				self:RawHook('WorldMapQuestPOI_OnLeave', function()
					if _G.WorldMapPOIFrame then _G.WorldMapPOIFrame.allowBlobTooltip = true end
					if _G.WorldMapTooltip then _G.WorldMapTooltip:Hide() end
				end, true)
			end
		else
			if WorldMapFrame.BlackoutFrame then
				if WorldMapFrame.BlackoutFrame.Blackout then
					WorldMapFrame.BlackoutFrame.Blackout:SetTexture()
				end
				WorldMapFrame.BlackoutFrame:EnableMouse(false)
			end

			if E.Modern then
				self:SecureHook(WorldMapFrame, 'Maximize', 'SetLargeWorldMap')
				self:SecureHook(WorldMapFrame, 'Minimize', 'SetSmallWorldMap')
				self:SecureHook(WorldMapFrame, 'SynchronizeDisplayState')
				self:SecureHook(WorldMapFrame, 'UpdateMaximizedSize')
			elseif SetUIPanelAttribute then
				SetUIPanelAttribute(_G.WorldMapFrame, 'area', 'center')
				SetUIPanelAttribute(_G.WorldMapFrame, 'allowOtherPanels', true)
			end
		end
	end

	if _G.ElvUI_Compat335 then
		for i = 1, 2 do
			local ddList = _G['DropDownList'..i]
			if ddList and not ddList._elvWorldMapHooked then
				ddList:HookScript('OnShow', SyncWorldMapDropDown)
				ddList._elvWorldMapHooked = true
			end
		end
		if _G.ToggleDropDownMenu and not self._elvToggleDDHooked then
			self._elvToggleDDHooked = true
			hooksecurefunc('ToggleDropDownMenu', function(level)
				local ddList = _G['DropDownList'..(level or 1)]
				if ddList and ddList:IsShown() then
					SyncWorldMapDropDown(ddList)
				end
			end)
		end
	end

	WorldMapFrame:HookScript('OnShow', M.WorldMap_OnShow)
	WorldMapFrame:HookScript('OnHide', M.WorldMap_OnHide)
	self:SecureHookScript(WorldMapFrame, 'OnShow', M.WorldMap_FirstShow)

	if E.Modern then -- This lets us control the maps fading function
		hooksecurefunc(PlayerMovementFrameFader, 'AddDeferredFrame', M.UpdateMapFade)
	elseif WorldMapFrame.ScrollContainer and WorldMapFrame.ScrollContainer.GetCursorPosition then -- This is to keep cursor correct on non-retail smaller world map
		self:RawHook(WorldMapFrame.ScrollContainer, 'GetCursorPosition', 'GetCursorPosition', true)
	end

	-- Enable/Disable map fading when moving
	-- currently we dont need to touch this cvar because we have our own control for this currently
	-- see the comment in `M:UpdateMapFade` about `durationSec` for more information
	-- E:SetCVar('mapFade', E.global.general.fadeMapWhenMoving and 1 or 0)
end

E:RegisterModule(M:GetName())
