local E, L, V, P, G = unpack(ElvUI)
local S = E:GetModule('Skins')

local _G = _G
local next = next
local unpack = unpack
local hooksecurefunc = hooksecurefunc

local NORMAL_FONT_COLOR = NORMAL_FONT_COLOR
local QuestSessionCommand = Enum.QuestSessionCommand
local SessionCommand_ButtonAtlases = QuestSessionCommand and { -- only read by the Mainline quest session skin
	[QuestSessionCommand.Start] = 'QuestSharing-DialogIcon',
	[QuestSessionCommand.Stop] = 'QuestSharing-Stop-DialogIcon'
}

local data = S:AddCallback('WorldMapFrame', nil, nil, 'worldmap')

function data:QuestMapHide() -- The original script here would taint the Quest Objective Tracker Button, so swapping to our own ~Simpy
	local QuestModelScene = _G.QuestModelScene
	if self:GetParent() == QuestModelScene:GetParent() then -- variant of QuestFrame_HideQuestPortrait
		QuestModelScene:SetParent(nil)
		QuestModelScene:Hide()
	end
end

local function UpdateExecuteCommandAtlases(frame, command)
	frame.ExecuteSessionCommand:SetNormalTexture(E.ClearTexture)
	frame.ExecuteSessionCommand:SetPushedTexture(E.ClearTexture)
	frame.ExecuteSessionCommand:SetDisabledTexture(E.ClearTexture)

	local atlas = SessionCommand_ButtonAtlases[command]
	if atlas then
		frame.ExecuteSessionCommand.normalIcon:SetAtlas(atlas)
	end
end

local function NotifyDialogShow(_, dialog)
	if dialog.IsSkinned then return end

	dialog:StripTextures()
	dialog:SetTemplate('Transparent')

	S:HandleButton(dialog.ButtonContainer.Confirm)
	S:HandleButton(dialog.ButtonContainer.Decline)

	local minimize = dialog.MinimizeButton
	if minimize then
		minimize:StripTextures()
		minimize:Size(16)

		minimize.tex = minimize:CreateTexture(nil, 'OVERLAY')
		minimize.tex:SetTexture(E.Media.Textures.MinusButton)
		minimize.tex:SetInside()

		minimize:SetHighlightTexture(130837, 'ADD') -- Interface\Buttons\UI-PlusButton-Hilight
	end

	dialog.IsSkinned = true
end

local function QuestLogHeader_CheckHighlightTitle(header, isMouseOver)
	if isMouseOver == nil then
		isMouseOver = header:IsMouseMotionFocus()
	end

	if not isMouseOver then
		local title = header:GetTitleRegion()
		title:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
	end
end

local function QuestLogQuests()
	local r, g, b = unpack(E.media.rgbvaluecolor)

	for button in _G.QuestScrollFrame.headerFramePool:EnumerateActive() do
		if not button.IsSkinned then
			button:StripTextures()
			button:CreateBackdrop()
			button:GetHighlightTexture():SetColorTexture(r, g, b, .25)
			button.ButtonText:FontTemplate(nil, 16)

			hooksecurefunc(button, 'CheckHighlightTitle', QuestLogHeader_CheckHighlightTitle)

			QuestLogHeader_CheckHighlightTitle(button)

			button.IsSkinned = true
		end
	end

	for button in _G.QuestScrollFrame.titleFramePool:EnumerateActive() do
		if not button.IsSkinned then
			button.Checkbox:StripTextures(true)
			button.Checkbox:CreateBackdrop()
			button.IsSkinned = true
		end
	end

	for header in _G.QuestScrollFrame.campaignHeaderFramePool:EnumerateActive() do
		if not header.IsSkinned then
			header.Text:FontTemplate(nil, 16)
			header.Progress:FontTemplate(nil, 12)
			header.IsSkinned = true
		end
	end

	for header in _G.QuestScrollFrame.campaignHeaderMinimalFramePool:EnumerateActive() do
		if not header.IsSkinned then
			header:StripTextures()
			header.Background:CreateBackdrop()
			header.Highlight:SetColorTexture(r, g, b, 0.75)
			hooksecurefunc(header, 'CheckHighlightTitle', QuestLogHeader_CheckHighlightTitle)
			header.IsSkinned = true
		end

		QuestLogHeader_CheckHighlightTitle(header) -- UpdateTitle sets it gray again on every update
	end
end

local EventsFrameHookedElements = {}
local function EventsFrameHighlightTexture(element)
	local rr, gg, bb = unpack(E.media.rgbvaluecolor)
	element:SetTexture(E.Media.Textures.White8x8)
	element:SetVertexColor(rr, gg, bb)
	element:SetAlpha(0.2)
end

local function EventsFrameBackgroundNormal(element, texture)
	if texture ~= E.Media.Textures.NormTex then
		local r, g, b = unpack(E.media.backdropcolor)
		element:SetTexture(E.Media.Textures.NormTex)
		element:SetVertexColor(r, g, b)
		element:SetAlpha(0.5)

		local parent = element:GetParent()
		if parent and parent.Highlight then
			EventsFrameHighlightTexture(parent.Highlight)
		end
	end
end

local EventsFrameFunctions = {
	function(element) -- 1: OngoingHeader
		if not element.Background.backdrop then
			element.Background:StripTextures()
			element.Background:CreateBackdrop('Transparent')
		end

		element.Label:SetTextColor(1, 1, 1)
	end,

	function(element) -- 2: OngoingEvent
		if not EventsFrameHookedElements[element] then
			hooksecurefunc(element.Background, 'SetAtlas', EventsFrameBackgroundNormal)
			EventsFrameHookedElements[element] = element.Background
		end
	end,

	function(element) -- 3: ScheduledHeader
		if not element.Background.backdrop then
			element.Background:StripTextures()
			element.Background:CreateBackdrop('Transparent')
		end

		element.Label:SetTextColor(1, 1, 1)
	end,

	function(element) -- 4: ScheduledEvent
		if element.Highlight then
			EventsFrameHighlightTexture(element.Highlight)
		end
	end
}

local function EventsFrameCallback(_, frame, elementData)
	if not elementData.data then return end

	local func = EventsFrameFunctions[elementData.data.entryType]
	if func then
		func(frame)
	end
end

local function PositionQuestTab(tab, _, _, _, x, y)
	local X, Y = 1, 0
	if x ~= X or y ~= Y then
		tab:ClearAllPoints()
		tab:SetPoint('TOPLEFT', _G.QuestMapFrame, 'TOPRIGHT', X, Y)
	end
end

local function PositionTabIcons(icon, point, anchor)
	if anchor and point ~= 'CENTER' then
		icon:SetPoint('CENTER')
	end
end

local function SkinMainline()
	local WorldMapFrame = _G.WorldMapFrame
	WorldMapFrame:StripTextures()
	WorldMapFrame.ScrollContainer:SetTemplate()
	WorldMapFrame:CreateBackdrop('Transparent')
	WorldMapFrame.backdrop:Point('TOPLEFT', WorldMapFrame, 'TOPLEFT', -8, 0)
	WorldMapFrame.backdrop:Point('BOTTOMRIGHT', WorldMapFrame, 'BOTTOMRIGHT', 6, -8)

	local MapNavBar = WorldMapFrame.NavBar
	MapNavBar:StripTextures()
	MapNavBar.overlay:StripTextures()
	MapNavBar:Point('TOPLEFT', 1, -40)

	S.HandleNavBarButtons(MapNavBar)

	local HomeButton = MapNavBar.homeButton
	S:HandleButton(HomeButton)
	HomeButton.text:FontTemplate()

	local OverflowButton = MapNavBar.overflowButton
	S:HandleButton(OverflowButton)

	for _, tex in next, { OverflowButton:GetNormalTexture(), OverflowButton:GetPushedTexture() } do
		S:SetupArrow(tex, 'left')

		tex:SetTexCoord(0, 1, 0, 1)
		tex:ClearAllPoints()
		tex:Point('CENTER')
		tex:Size(14)
	end

	-- Quest Frames
	local QuestMapFrame = _G.QuestMapFrame
	QuestMapFrame.VerticalSeparator:Hide()
	QuestMapFrame:SetScript('OnHide', data.QuestMapHide)

	local QuestsFrame = QuestMapFrame.QuestsFrame
	local DetailsFrame = QuestMapFrame.DetailsFrame
	local RewardsContainer = DetailsFrame.RewardsFrameContainer

	S:HandleButton(DetailsFrame.AbandonButton, true)
	DetailsFrame.ShareButton:StripTextures() -- strip the Blizz Art around from it
	S:HandleButton(DetailsFrame.ShareButton, true)
	S:HandleButton(DetailsFrame.TrackButton, true)

	DetailsFrame.BorderFrame:SetAlpha(0)
	DetailsFrame.AbandonButton:SetFrameLevel(5)
	DetailsFrame.ShareButton:SetFrameLevel(5)
	DetailsFrame.TrackButton:SetFrameLevel(5)
	DetailsFrame.TrackButton:Width(95)

	local BackFrame = DetailsFrame.BackFrame
	BackFrame:StripTextures()
	BackFrame.BackButton:SetFrameLevel(5)
	S:HandleButton(BackFrame.BackButton, true)

	local DetailsBg = DetailsFrame.Bg
	DetailsBg:ClearAllPoints()
	DetailsBg:Point('TOPLEFT', 0, -41)
	DetailsBg:Point('BOTTOMRIGHT', RewardsContainer)

	if E.private.skins.parchmentRemoverEnable then
		DetailsFrame:StripTextures(true)

		DetailsFrame:CreateBackdrop('Transparent')
		DetailsFrame.backdrop:SetAllPoints(DetailsBg)

		RewardsContainer:SetTemplate('Transparent')
		RewardsContainer.RewardsFrame:StripTextures()
		DetailsFrame.SealMaterialBG:SetAlpha(0)
	else
		DetailsFrame.SealMaterialBG:SetAllPoints(DetailsBg)
	end

	local CampaignOverview = QuestsFrame.CampaignOverview
	S:HandleTrimScrollBar(CampaignOverview.ScrollFrame.ScrollBar)
	CampaignOverview.BorderFrame:SetAlpha(0)

	if E.private.skins.parchmentRemoverEnable then
		CampaignOverview:StripTextures()
		CampaignOverview:SetTemplate('Transparent')
	end

	local QuestScrollFrame = _G.QuestScrollFrame
	QuestScrollFrame:SetTemplate('Transparent')

	QuestScrollFrame.Edge:SetAlpha(0)
	QuestScrollFrame.BorderFrame:SetAlpha(0)
	QuestScrollFrame.Contents.Separator:SetAlpha(0)

	QuestScrollFrame.Background:SetDrawLayer('BACKGROUND', -1)
	QuestScrollFrame.Background:SetVertexColor(1, 0.5, 0)
	QuestScrollFrame.Background:SetAlpha(0.9)

	if E.private.skins.parchmentRemoverEnable then
		QuestScrollFrame.Background:SetAlpha(0)
	else
		QuestScrollFrame.Center:Hide()
	end

	local StoryHeader = QuestScrollFrame.Contents.StoryHeader
	StoryHeader.Background:SetAlpha(0.7)
	StoryHeader.Divider:Hide()
	StoryHeader.HighlightTexture:SetAllPoints(StoryHeader.Background)
	StoryHeader.HighlightTexture:SetAlpha(0)

	S:HandleEditBox(QuestScrollFrame.SearchBox)
	S:HandleTrimScrollBar(QuestScrollFrame.ScrollBar)
	S:HandleTrimScrollBar(_G.QuestMapDetailsScrollFrame.ScrollBar)

	local QuestLogCount = _G.QuestLogCount
	if QuestLogCount then
		QuestLogCount:StripTextures()
		QuestLogCount:SetTemplate('Transparent')
	end

	S:HandleNextPrevButton(WorldMapFrame.SidePanelToggle.CloseButton, 'left')
	S:HandleNextPrevButton(WorldMapFrame.SidePanelToggle.OpenButton, 'right')

	local MapBorderFrame = WorldMapFrame.BorderFrame
	MapBorderFrame:StripTextures()
	MapBorderFrame:SetFrameStrata(WorldMapFrame:GetFrameStrata())
	MapBorderFrame.NineSlice:Hide()

	S:HandleCloseButton(MapBorderFrame.CloseButton)
	S:HandleMaxMinFrame(MapBorderFrame.MaximizeMinimizeFrame)

	if E.global.general.disableTutorialButtons then
		MapBorderFrame.Tutorial:Kill()
	end

	do -- Overlay frames
		local dropdown, tracking, pin = unpack(WorldMapFrame.overlayFrames)
		S:HandleDropDownBox(dropdown) -- NavBar handled in ElvUI/modules/skins/misc

		if E.Forever then
			tracking, pin = WorldMapFrame.WorldMapTrackingOptionsButton, WorldMapFrame.WorldMapTrackingPinButton

			-- Forever tracking button is an arrow dropdown next to the NavBar
			if tracking then
				S:HandleNextPrevButton(tracking, 'down', nil, true)
				tracking:SetTemplate()
				tracking:ClearAllPoints()
				tracking:Point('LEFT', MapNavBar, 'RIGHT', 10, 0)
				tracking.Icon:SetAlpha(0) -- OnMouseDown and OnMouseUp set the atlas again

				local ResetButton = tracking.ResetButton
				S:HandleCloseButton(ResetButton)
				ResetButton:ClearAllPoints()
				ResetButton:Point('CENTER', tracking, 'TOPRIGHT', 0, 0)
			end
		else
			tracking:StripTextures()
			tracking.Icon:SetTexture(136460) -- Interface\Minimap\Tracking/None
			tracking:SetHighlightTexture(136460, 'ADD')

			local TrackingHighlight = tracking:GetHighlightTexture()
			TrackingHighlight:SetAllPoints(tracking.Icon)
		end

		if pin then
			pin:StripTextures()
			pin.Icon:SetAtlas('Waypoint-MapPin-Untracked')
			pin.ActiveTexture:SetAtlas('Waypoint-MapPin-Tracked')
			pin.ActiveTexture:SetAllPoints(pin.Icon)
			pin:SetHighlightTexture(3500068, 'ADD') -- Interface\Waypoint\WaypoinMapPinUI

			local PinHighlight = pin:GetHighlightTexture()
			PinHighlight:SetAllPoints(pin.Icon)
			PinHighlight:SetTexCoord(0.3203125, 0.5546875, 0.015625, 0.484375)
		end
	end

	-- 8.2.5 Party Sync | Credits Aurora/Shestak
	QuestMapFrame.QuestSessionManagement:StripTextures()

	local ExecuteSessionCommand = QuestMapFrame.QuestSessionManagement.ExecuteSessionCommand
	ExecuteSessionCommand:SetTemplate()
	ExecuteSessionCommand:StyleButton()

	local ExecuteSessionIcon = ExecuteSessionCommand:CreateTexture(nil, 'ARTWORK')
	ExecuteSessionIcon:Point('TOPLEFT', 0, 0)
	ExecuteSessionIcon:Point('BOTTOMRIGHT', 0, 0)
	ExecuteSessionCommand.normalIcon = ExecuteSessionIcon

	hooksecurefunc(QuestMapFrame.QuestSessionManagement, 'UpdateExecuteCommandAtlases', UpdateExecuteCommandAtlases)
	hooksecurefunc(_G.QuestSessionManager, 'NotifyDialogShow', NotifyDialogShow)
	hooksecurefunc('QuestLogQuests_Update', QuestLogQuests)

	local MapLegend = QuestMapFrame.MapLegend
	MapLegend.TitleText:FontTemplate(nil, 16)

	local MapLegendScroll = MapLegend.ScrollFrame
	MapLegend.BorderFrame:SetAlpha(0)
	MapLegendScroll.Background:SetDrawLayer('BACKGROUND', -1)
	MapLegendScroll.Background:SetVertexColor(0, 0.5, 1)
	MapLegendScroll.Background:SetAlpha(0.9)

	if E.private.skins.parchmentRemoverEnable then
		MapLegendScroll:StripTextures()
		MapLegendScroll:SetTemplate('Transparent')
	else
		MapLegendScroll:SetTemplate()
		MapLegendScroll.Center:Hide()
	end

	S:HandleTrimScrollBar(MapLegendScroll.ScrollBar)

	for i, tab in next, {
		QuestMapFrame.QuestsTab,
		QuestMapFrame.EventsTab,
		QuestMapFrame.MapLegendTab
	} do
		tab:CreateBackdrop()
		tab:Size(30, 40)

		if i == 1 then
			tab:ClearAllPoints()
			tab:SetPoint('TOPLEFT', QuestMapFrame, 'TOPRIGHT', 11, 24)

			hooksecurefunc(tab, 'SetPoint', PositionQuestTab)
		end

		tab.Icon:ClearAllPoints()
		tab.Icon:SetPoint('CENTER')

		hooksecurefunc(tab.Icon, 'SetPoint', PositionTabIcons)

		tab.Background:SetAlpha(0)
		tab.TabGlow:SetAlpha(0)

		tab.SelectedTexture:SetDrawLayer('ARTWORK')
		tab.SelectedTexture:SetColorTexture(1, 0.82, 0, 0.3)
		tab.SelectedTexture:SetAllPoints()

		tab.HighlightTexture:SetColorTexture(1, 1, 1, 0.3)
		tab.HighlightTexture:SetAllPoints()
	end

	local EventsFrame = QuestMapFrame.EventsFrame
	EventsFrame.TitleText:FontTemplate(nil, 16)

	local EventsFrameScrollBox = EventsFrame.ScrollBox
	EventsFrame.BorderFrame:SetAlpha(0)
	EventsFrameScrollBox.Background:SetDrawLayer('BACKGROUND', -1)
	EventsFrameScrollBox.Background:SetVertexColor(1, 0, 1)
	EventsFrameScrollBox.Background:SetAlpha(0.9)

	if E.private.skins.parchmentRemoverEnable then
		EventsFrameScrollBox:StripTextures()
		EventsFrameScrollBox:SetTemplate('Transparent')
	else
		EventsFrameScrollBox:SetTemplate()
		EventsFrameScrollBox.Center:Hide()
	end

	for _, region in next, { EventsFrame:GetRegions() } do
		if region:IsObjectType('Texture') then
			region:Hide() -- some weird yellow box ?

			break
		end
	end

	S:HandleTrimScrollBar(EventsFrame.ScrollBar)

	-- Blizz new function for AddOns to access items on a ScrollBox. See Interface\AddOns\Blizzard_SharedXML\Shared\Scroll\ScrollUtil.lua
	_G.ScrollUtil.AddAcquiredFrameCallback(EventsFrameScrollBox, EventsFrameCallback, EventsFrame, true)
end

local function SkinClassic()
	local WorldMapFrame = _G.WorldMapFrame
	if not WorldMapFrame then return end
	WorldMapFrame:StripTextures()

	if WorldMapFrame.BorderFrame then
		WorldMapFrame.BorderFrame:StripTextures()
		WorldMapFrame.BorderFrame:CreateBackdrop('Transparent')
		WorldMapFrame.BorderFrame.backdrop:Point('TOPLEFT', 0, -0.5)
	else
		WorldMapFrame:CreateBackdrop('Transparent')
	end

	if WorldMapFrame.MiniBorderFrame then
		WorldMapFrame.MiniBorderFrame:StripTextures()
		WorldMapFrame.MiniBorderFrame:CreateBackdrop('Transparent')
		WorldMapFrame.MiniBorderFrame.backdrop:Point('TOPLEFT', 6, -2)
	end

	if _G.WorldMapZoneMinimapDropdown then
		S:HandleDropDownBox(_G.WorldMapZoneMinimapDropdown, 160)
	elseif _G.WorldMapZoneMinimapDropDown then
		S:HandleDropDownBox(_G.WorldMapZoneMinimapDropDown, 160)
	end
	if _G.WorldMapContinentDropdown then
		S:HandleDropDownBox(_G.WorldMapContinentDropdown, 160)
		_G.WorldMapContinentDropdown:Point('TOPLEFT', WorldMapFrame, 'TOPLEFT', 330, -35)
		_G.WorldMapContinentDropdown:Height(26)
	elseif _G.WorldMapContinentDropDown then
		S:HandleDropDownBox(_G.WorldMapContinentDropDown, 160)
	end
	if _G.WorldMapZoneDropdown then
		S:HandleDropDownBox(_G.WorldMapZoneDropdown, 160)
		if _G.WorldMapContinentDropdown then
			_G.WorldMapZoneDropdown:Point('LEFT', _G.WorldMapContinentDropdown, 'RIGHT', 10, 0)
		end
		_G.WorldMapZoneDropdown:Height(26)
	elseif _G.WorldMapZoneDropDown then
		S:HandleDropDownBox(_G.WorldMapZoneDropDown, 160)
	end
	if WorldMapFrame.MaximizeMinimizeFrame then
		S:HandleMaxMinFrame(WorldMapFrame.MaximizeMinimizeFrame)
	end

	if _G.WorldMapZoneMinimapDropdown and _G.WorldMapContinentDropdown then
		_G.WorldMapZoneMinimapDropdown:Point('RIGHT', _G.WorldMapContinentDropdown, 'LEFT', -10, 0)
		_G.WorldMapZoneMinimapDropdown:Height(26)
	end

	if _G.WorldMapZoomOutButton then
		if _G.WorldMapZoneDropdown then
			_G.WorldMapZoomOutButton:Point('LEFT', _G.WorldMapZoneDropdown, 'RIGHT', 10, 1)
		end
		_G.WorldMapZoomOutButton:Height(23)
		_G.WorldMapZoomOutButton:Width(100)
		if WorldMapFrame.BlackoutFrame then
			_G.WorldMapZoomOutButton:OffsetFrameLevel(2, WorldMapFrame.BlackoutFrame)
		end
		S:HandleButton(_G.WorldMapZoomOutButton)
	end
	if _G.OpacityFrameSlider then S:HandleSliderFrame(_G.OpacityFrameSlider) end

	if E.Mists or E.Wrath then
		if WorldMapFrame.WorldMapLevelDropDown then S:HandleDropDownBox(WorldMapFrame.WorldMapLevelDropDown, 160) end
		if _G.WorldMapLevelDropDown then S:HandleDropDownBox(_G.WorldMapLevelDropDown, 160) end
		if _G.WorldMapTrackQuest then S:HandleCheckBox(_G.WorldMapTrackQuest) end
		if _G.QuestMapDetailsScrollFrameScrollBar then S:HandleScrollBar(_G.QuestMapDetailsScrollFrameScrollBar) end
		if _G.QuestScrollFrame and _G.QuestScrollFrame.ScrollBar then S:HandleTrimScrollBar(_G.QuestScrollFrame.ScrollBar) end
	end

	if E.Mists then
		if WorldMapFrame.WorldMapOptionsDropDown then S:HandleDropDownBox(WorldMapFrame.WorldMapOptionsDropDown, 160) end
	elseif E.Wrath then
		if _G.WorldMapQuestShowObjectives then S:HandleCheckBox(_G.WorldMapQuestShowObjectives) end
	end

	if E.OtherAddons.Questie and _G.Questie_Toggle then
		S:HandleButton(_G.Questie_Toggle)
	end

	if _G.WorldMapFrameCloseButton then
		S:HandleCloseButton(_G.WorldMapFrameCloseButton)
		_G.WorldMapFrameCloseButton:OffsetFrameLevel(2)
	end
end

local function Skin335()
	local WorldMapFrame = _G.WorldMapFrame
	if not WorldMapFrame then return end

	if (WorldMapFrame:GetFrameLevel() or 0) < 2 then
		WorldMapFrame:SetFrameLevel(2)
	end
	WorldMapFrame:DisableDrawLayer('BACKGROUND')
	WorldMapFrame:DisableDrawLayer('ARTWORK')
	WorldMapFrame:DisableDrawLayer('OVERLAY')
	WorldMapFrame:CreateBackdrop('Transparent')
	if _G.WorldMapFrameCloseButton then
		WorldMapFrame.backdrop:Point('TOPRIGHT', _G.WorldMapFrameCloseButton, -3, 0)
	end
	if _G.WorldMapTrackQuest then
		WorldMapFrame.backdrop:Point('BOTTOMRIGHT', _G.WorldMapTrackQuest, 0, -3)
	end
	if WorldMapFrame.SetClampRectInsets then
		WorldMapFrame:SetClampRectInsets(3, 0, 2, 1)
	end

	if _G.WorldMapFrameTitle then
		_G.WorldMapFrameTitle:SetDrawLayer('BORDER')
	end

	if _G.WorldMapTitleButton then
		_G.WorldMapTitleButton:Width(530)
		if _G.WorldMapFrameMiniBorderLeft then
			_G.WorldMapTitleButton:Point('TOPLEFT', _G.WorldMapFrameMiniBorderLeft, 'TOPLEFT', 4, 1)
		end
		_G.WorldMapTitleButton:Hide()
	end

	if _G.WorldMapDetailFrame then
		_G.WorldMapDetailFrame:CreateBackdrop()
		_G.WorldMapDetailFrame.backdrop:Point('TOPLEFT', -2, 2)
		_G.WorldMapDetailFrame.backdrop:Point('BOTTOMRIGHT', 2, -1)
	end

	if _G.WorldMapQuestDetailScrollFrame then
		_G.WorldMapQuestDetailScrollFrame:Width(348)
		if _G.WorldMapDetailFrame then
			_G.WorldMapQuestDetailScrollFrame:Point('BOTTOMLEFT', _G.WorldMapDetailFrame, 'BOTTOMLEFT', -25, -207)
		end
		_G.WorldMapQuestDetailScrollFrame:CreateBackdrop('Transparent')
		_G.WorldMapQuestDetailScrollFrame.backdrop:Point('TOPLEFT', 24, 2)
		_G.WorldMapQuestDetailScrollFrame.backdrop:Point('BOTTOMRIGHT', 23, -4)
		_G.WorldMapQuestDetailScrollFrame.backdrop:SetFrameLevel(_G.WorldMapQuestDetailScrollFrame:GetFrameLevel())
		_G.WorldMapQuestDetailScrollFrame:SetHitRectInsets(24, -23, 0, -2)
	end
	if _G.WorldMapQuestDetailScrollChildFrame then
		_G.WorldMapQuestDetailScrollChildFrame:SetScale(1)
	end
	if _G.WorldMapQuestDetailScrollFrameTrack then
		_G.WorldMapQuestDetailScrollFrameTrack:Kill()
	end

	if _G.WorldMapQuestRewardScrollFrame then
		_G.WorldMapQuestRewardScrollFrame:Width(340)
		if _G.WorldMapQuestDetailScrollFrame then
			_G.WorldMapQuestRewardScrollFrame:Point('LEFT', _G.WorldMapQuestDetailScrollFrame, 'RIGHT', 8, 0)
		end
		_G.WorldMapQuestRewardScrollFrame:CreateBackdrop('Transparent')
		_G.WorldMapQuestRewardScrollFrame.backdrop:Point('TOPLEFT', 20, 2)
		_G.WorldMapQuestRewardScrollFrame.backdrop:Point('BOTTOMRIGHT', 22, -4)
		_G.WorldMapQuestRewardScrollFrame.backdrop:SetFrameLevel(_G.WorldMapQuestRewardScrollFrame:GetFrameLevel())
		_G.WorldMapQuestRewardScrollFrame:SetHitRectInsets(20, -22, 0, -2)
	end
	if _G.WorldMapQuestRewardScrollChildFrame then
		_G.WorldMapQuestRewardScrollChildFrame:SetScale(1)
	end
	if _G.WorldMapQuestRewardScrollFrameTrack then
		_G.WorldMapQuestRewardScrollFrameTrack:SetTexture()
	end

	if _G.WorldMapQuestScrollFrame then
		if _G.WorldMapDetailFrame then
			_G.WorldMapQuestScrollFrame:Point('TOPLEFT', _G.WorldMapDetailFrame, 'TOPRIGHT', 6, -1)
		end
		_G.WorldMapQuestScrollFrame:CreateBackdrop('Transparent')
		_G.WorldMapQuestScrollFrame.backdrop:Point('TOPLEFT', 0, 2)
		_G.WorldMapQuestScrollFrame.backdrop:Point('BOTTOMRIGHT', 25, -1)
		_G.WorldMapQuestScrollFrame.backdrop:SetFrameLevel(_G.WorldMapQuestScrollFrame:GetFrameLevel())
	end

	if _G.WorldMapQuestSelectBar then
		_G.WorldMapQuestSelectBar:SetTexture(E.Media.Textures.Highlight)
		_G.WorldMapQuestSelectBar:SetAlpha(0.35)
	end
	if _G.WorldMapQuestHighlightBar then
		_G.WorldMapQuestHighlightBar:SetTexture(E.Media.Textures.Highlight)
		_G.WorldMapQuestHighlightBar:SetAlpha(0.35)
	end

	if _G.WorldMapQuestScrollFrameScrollBar then
		S:HandleScrollBar(_G.WorldMapQuestScrollFrameScrollBar)
		if _G.WorldMapQuestScrollFrame then
			_G.WorldMapQuestScrollFrameScrollBar:Point('TOPLEFT', _G.WorldMapQuestScrollFrame, 'TOPRIGHT', 5, -19)
			_G.WorldMapQuestScrollFrameScrollBar:Point('BOTTOMLEFT', _G.WorldMapQuestScrollFrame, 'BOTTOMRIGHT', 5, 20)
		end
	end
	if _G.WorldMapQuestDetailScrollFrameScrollBar then
		S:HandleScrollBar(_G.WorldMapQuestDetailScrollFrameScrollBar)
		if _G.WorldMapQuestDetailScrollFrame then
			_G.WorldMapQuestDetailScrollFrameScrollBar:Point('TOPLEFT', _G.WorldMapQuestDetailScrollFrame, 'TOPRIGHT', 3, -19)
			_G.WorldMapQuestDetailScrollFrameScrollBar:Point('BOTTOMLEFT', _G.WorldMapQuestDetailScrollFrame, 'BOTTOMRIGHT', 3, 17)
		end
	end
	if _G.WorldMapQuestRewardScrollFrameScrollBar then
		S:HandleScrollBar(_G.WorldMapQuestRewardScrollFrameScrollBar)
		if _G.WorldMapQuestRewardScrollFrame then
			_G.WorldMapQuestRewardScrollFrameScrollBar:Point('TOPLEFT', _G.WorldMapQuestRewardScrollFrame, 'TOPRIGHT', 2, -19)
			_G.WorldMapQuestRewardScrollFrameScrollBar:Point('BOTTOMLEFT', _G.WorldMapQuestRewardScrollFrame, 'BOTTOMRIGHT', 2, 17)
		end
	end

	if _G.WorldMapFrameCloseButton then
		S:HandleCloseButton(_G.WorldMapFrameCloseButton)
	end

	if _G.WorldMapFrameSizeDownButton then
		_G.WorldMapFrameSizeDownButton:ClearAllPoints()
		if _G.WorldMapFrameCloseButton then
			_G.WorldMapFrameSizeDownButton:Point('RIGHT', _G.WorldMapFrameCloseButton, 'LEFT', 4, 0)
		end
		_G.WorldMapFrameSizeDownButton.SetPoint = E.noop
		local hl = _G.WorldMapFrameSizeDownButton:GetHighlightTexture()
		if hl then hl:Kill() end
		S:HandleNextPrevButton(_G.WorldMapFrameSizeDownButton, 'down', nil, true)
		_G.WorldMapFrameSizeDownButton:Size(26)
	end

	if _G.WorldMapFrameSizeUpButton then
		local hl = _G.WorldMapFrameSizeUpButton:GetHighlightTexture()
		if hl then hl:Kill() end
		S:HandleNextPrevButton(_G.WorldMapFrameSizeUpButton, 'up', nil, true)
		_G.WorldMapFrameSizeUpButton:Size(26)
	end

	local function skinMapDropDown(dd)
		if not dd then return end
		S:HandleDropDownBox(dd)
		local ddName = dd.GetName and dd:GetName()
		local btn = ddName and _G[ddName..'Button']
		if btn then
			btn:SetFrameLevel((dd:GetFrameLevel() or 1) + 2)
			btn:EnableMouse(true)
		end
	end

	skinMapDropDown(_G.WorldMapLevelDropDown)
	skinMapDropDown(_G.WorldMapZoneMinimapDropDown)
	skinMapDropDown(_G.WorldMapContinentDropDown)
	skinMapDropDown(_G.WorldMapZoneDropDown)

	if _G.WorldMapLevelUpButton and _G.WorldMapLevelDropDown then
		_G.WorldMapLevelUpButton:Point('TOPLEFT', _G.WorldMapLevelDropDown, 'TOPRIGHT', -6, 4)
	end
	if _G.WorldMapLevelDownButton and _G.WorldMapLevelDropDown then
		_G.WorldMapLevelDownButton:Point('BOTTOMLEFT', _G.WorldMapLevelDropDown, 'BOTTOMRIGHT', -6, 0)
	end

	if _G.WorldMapZoomOutButton then
		S:HandleButton(_G.WorldMapZoomOutButton)
		if _G.WorldMapZoneDropDown then
			_G.WorldMapZoomOutButton:Point('LEFT', _G.WorldMapZoneDropDown, 'RIGHT', 0, 3)
		end
	end

	if _G.WorldMapTrackQuest then S:HandleCheckBox(_G.WorldMapTrackQuest) end
	if _G.WorldMapQuestShowObjectives then S:HandleCheckBox(_G.WorldMapQuestShowObjectives) end

	if _G.WorldMapFrameAreaLabel then
		_G.WorldMapFrameAreaLabel:FontTemplate(nil, 50, 'OUTLINE')
		_G.WorldMapFrameAreaLabel:SetShadowOffset(2, -2)
		_G.WorldMapFrameAreaLabel:SetTextColor(0.90, 0.8294, 0.6407)
	end
	if _G.WorldMapFrameAreaDescription then
		_G.WorldMapFrameAreaDescription:FontTemplate(nil, 40, 'OUTLINE')
		_G.WorldMapFrameAreaDescription:SetShadowOffset(2, -2)
	end
	if _G.WorldMapZoneInfo then
		_G.WorldMapZoneInfo:FontTemplate(nil, 27, 'OUTLINE')
		_G.WorldMapZoneInfo:SetShadowOffset(2, -2)
	end

	if _G.WorldMapLevelDropDown then
		_G.WorldMapLevelDropDown.SetPoint = E.noop
	end

	local setPoint = _G.UIParent and _G.UIParent.SetPoint
	local currentMapMode

	local function SmallSkin()
		local settings = _G.WORLDMAP_SETTINGS
		if settings and settings.advanced then
			if currentMapMode == 0 then return end
			currentMapMode = 0
			WorldMapFrame.backdrop:Point('TOPLEFT', 3, 2)
			if _G.WorldMapFrameCloseButton then
				WorldMapFrame.backdrop:Point('TOPRIGHT', _G.WorldMapFrameCloseButton, -3, 0)
			end
			if _G.WorldMapDetailFrame and _G.WorldMapDetailFrame.backdrop then
				_G.WorldMapDetailFrame.backdrop:Point('TOPLEFT', -2, 2)
				_G.WorldMapDetailFrame.backdrop:Point('BOTTOMRIGHT', 1, -1)
			end
			if setPoint and _G.WorldMapLevelDropDown and _G.WorldMapPositioningGuide then
				setPoint(_G.WorldMapLevelDropDown, 'TOPRIGHT', _G.WorldMapPositioningGuide, 'TOPRIGHT', -419, -24)
			end
		else
			if currentMapMode == 1 then return end
			currentMapMode = 1
			WorldMapFrame.backdrop:Point('TOPLEFT', 11, -12)
			if _G.WorldMapFrameCloseButton then
				WorldMapFrame.backdrop:Point('TOPRIGHT', _G.WorldMapFrameCloseButton, -1, 0)
			end
			if _G.WorldMapDetailFrame and _G.WorldMapDetailFrame.backdrop then
				_G.WorldMapDetailFrame.backdrop:Point('TOPLEFT', -2, 2)
				_G.WorldMapDetailFrame.backdrop:Point('BOTTOMRIGHT', 2, -1)
			end
			if setPoint and _G.WorldMapLevelDropDown and _G.WorldMapPositioningGuide then
				setPoint(_G.WorldMapLevelDropDown, 'TOPRIGHT', _G.WorldMapPositioningGuide, 'TOPRIGHT', -439, -38)
			end
		end
	end

	local function LargeSkin()
		if currentMapMode == 2 then return end
		currentMapMode = 2
		if _G.WorldMapDetailFrame then
			WorldMapFrame.backdrop:Point('TOPLEFT', _G.WorldMapDetailFrame, 'TOPLEFT', -8, 70)
		end
		if _G.WorldMapFrameCloseButton then
			WorldMapFrame.backdrop:Point('TOPRIGHT', _G.WorldMapFrameCloseButton, -3, 0)
		end
		if _G.WorldMapDetailFrame and _G.WorldMapDetailFrame.backdrop then
			_G.WorldMapDetailFrame.backdrop:Point('TOPLEFT', -1, 1)
			_G.WorldMapDetailFrame.backdrop:Point('BOTTOMRIGHT', 1, -1)
		end
		if setPoint and _G.WorldMapLevelDropDown and _G.WorldMapPositioningGuide then
			setPoint(_G.WorldMapLevelDropDown, 'TOPRIGHT', _G.WorldMapPositioningGuide, 'TOPRIGHT', -50, -35)
		end
	end

	local function QuestSkin()
		if currentMapMode == 3 then return end
		currentMapMode = 3
		if _G.WorldMapDetailFrame then
			WorldMapFrame.backdrop:Point('TOPLEFT', _G.WorldMapDetailFrame, 'TOPLEFT', -9, 70)
		end
		if _G.WorldMapFrameCloseButton then
			WorldMapFrame.backdrop:Point('TOPRIGHT', _G.WorldMapFrameCloseButton, -3, 0)
		end
		if _G.WorldMapDetailFrame and _G.WorldMapDetailFrame.backdrop then
			_G.WorldMapDetailFrame.backdrop:Point('TOPLEFT', -1, 1)
			_G.WorldMapDetailFrame.backdrop:Point('BOTTOMRIGHT', 1, -1)
		end
		if setPoint and _G.WorldMapLevelDropDown and _G.WorldMapPositioningGuide then
			setPoint(_G.WorldMapLevelDropDown, 'TOPRIGHT', _G.WorldMapPositioningGuide, 'TOPRIGHT', -50, -35)
		end
	end

	local function FixSkin()
		local settings = _G.WORLDMAP_SETTINGS
		if not settings then
			LargeSkin()
			return
		end
		if settings.size == _G.WORLDMAP_FULLMAP_SIZE then
			LargeSkin()
		elseif settings.size == _G.WORLDMAP_WINDOWED_SIZE then
			SmallSkin()
		elseif settings.size == _G.WORLDMAP_QUESTLIST_SIZE then
			QuestSkin()
		end
	end

	if not E.private.general.worldMap then
		WorldMapFrame:EnableMouse(false)
		WorldMapFrame.EnableMouse = E.noop
	end

	WorldMapFrame.backdrop:EnableMouse(true)

	FixSkin()

	if _G.WorldMapFrame_SetQuestMapView then hooksecurefunc('WorldMapFrame_SetQuestMapView', QuestSkin) end
	if _G.WorldMapFrame_SetFullMapView then hooksecurefunc('WorldMapFrame_SetFullMapView', LargeSkin) end
	if _G.WorldMapFrame_SetMiniMode then hooksecurefunc('WorldMapFrame_SetMiniMode', SmallSkin) end
	if _G.ToggleMapFramerate then hooksecurefunc('ToggleMapFramerate', FixSkin) end
	if _G.WorldMapFrame_ToggleAdvanced then hooksecurefunc('WorldMapFrame_ToggleAdvanced', FixSkin) end
end

function S:WorldMapFrame()
	if E.Modern then
		SkinMainline()
	elseif _G.ElvUI_Compat335 then
		Skin335()
	else
		SkinClassic()
	end
end
