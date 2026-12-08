local E, L, V, P, G = unpack(ElvUI)
local S = E:GetModule('Skins')
local TT = E:GetModule('Tooltip')

local _G = _G
local next = next
local hooksecurefunc = hooksecurefunc
local IsAddOnLoaded = C_AddOns.IsAddOnLoaded

local FrameTexs = {
	'TopLeft',
	'TopRight',
	'Top',
	'BottomLeft',
	'BottomRight',
	'Bottom',
	'Left',
	'Right',
	'TitleBG',
	'DialogBG',
}

-- ScriptErrorsFrame Skin
S:AddCallbackForAddon('Blizzard_ScriptErrorsFrame', nil, nil, nil, nil, nil, 'debug')

-- FrameStack, TableInspect Skins
if IsAddOnLoaded('Blizzard_DebugTools') then
	S:AddCallback('Blizzard_DebugTools', nil, nil, 'debug')
else
	S:AddCallbackForAddon('Blizzard_DebugTools', nil, nil, nil, nil, nil, 'debug')
end

local function SkinOnShow()
	local ScriptErrorsFrame = _G.ScriptErrorsFrame
	if not ScriptErrorsFrame then return end
	ScriptErrorsFrame:SetParent(E.UIParent)
	ScriptErrorsFrame:SetTemplate('Transparent')
	if _G.ScriptErrorsFrameClose then S:HandleCloseButton(_G.ScriptErrorsFrameClose) end

	local sf = ScriptErrorsFrame.ScrollFrame or _G.ScriptErrorsFrameScrollFrame
	if sf then
		sf:SetTemplate()
		local st = sf.Text or _G.ScriptErrorsFrameScrollFrameText
		if st and st.FontTemplate then st:FontTemplate(nil, 13) end
		sf:OffsetFrameLevel(2)
		if sf.ScrollBar then
			S:HandleTrimScrollBar(sf.ScrollBar)
			sf.ScrollBar:Point('TOPLEFT', sf, 'TOPRIGHT', 4, 2)
			sf.ScrollBar:Point('BOTTOMLEFT', sf, 'BOTTOMRIGHT', 4, 2)
		end
	end

	for _, name in next, FrameTexs do
		local tex = _G['ScriptErrorsFrame'..name]
		if tex and tex.SetTexture then tex:SetTexture() end
	end

	-- Our Buttons
	if ScriptErrorsFrame.firstButton then
		S:HandleButton(ScriptErrorsFrame.firstButton)
	end
	if ScriptErrorsFrame.lastButton then
		S:HandleButton(ScriptErrorsFrame.lastButton)
	end

	-- Default Buttons
	if ScriptErrorsFrame.Reload then S:HandleButton(ScriptErrorsFrame.Reload) end
	local closeBtn = E.Modern and ScriptErrorsFrame.CloseButton or ScriptErrorsFrame.Close
	if closeBtn then S:HandleButton(closeBtn) end
	if ScriptErrorsFrame.PreviousError then S:HandleNextPrevButton(ScriptErrorsFrame.PreviousError) end
	if ScriptErrorsFrame.NextError then S:HandleNextPrevButton(ScriptErrorsFrame.NextError) end

	S:Unhook(ScriptErrorsFrame, 'OnShow')
end

local function SkinTableAttributeDisplay(frame)
	if not frame or frame.IsSkinned then return end

	frame:StripTextures()
	frame:SetTemplate('Transparent')
	frame.ScrollFrameArt.NineSlice:SetTemplate('Transparent')
	frame.ScrollFrameArt.NineSlice:Point('TOPLEFT', -4, 0)
	frame.ScrollFrameArt.NineSlice:Point('BOTTOMRIGHT', -8, 0)

	local scrollBar = frame.LinesScrollFrame.ScrollBar
	S:HandleTrimScrollBar(scrollBar)

	if not E.Modern then
		scrollBar.Track:Point('TOPLEFT', 12, -20)
	end

	scrollBar.Track.Thumb:Width(8)

	S:HandleCloseButton(frame.CloseButton)
	frame.OpenParentButton:ClearAllPoints()
	frame.OpenParentButton:Point('TOPLEFT', frame, 'TOPLEFT', 2, -2)

	S:HandleNextPrevButton(frame.OpenParentButton, 'up')
	frame.OpenParentButton:Size(17)

	S:HandleCheckBox(frame.VisibilityButton)
	frame.VisibilityButton:Size(28)

	S:HandleCheckBox(frame.HighlightButton)
	frame.HighlightButton:Size(28)

	S:HandleCheckBox(frame.DynamicUpdateButton)
	frame.DynamicUpdateButton:Size(28)

	frame.NavigateBackwardButton:ClearAllPoints()
	frame.NavigateBackwardButton:Point('LEFT', frame.OpenParentButton, 'RIGHT', 2, 0)
	frame.NavigateForwardButton:ClearAllPoints()
	frame.NavigateForwardButton:Point('LEFT', frame.NavigateBackwardButton, 'RIGHT', 2, 0)
	frame.DuplicateButton:ClearAllPoints()
	frame.DuplicateButton:Point('LEFT', frame.NavigateForwardButton, 'RIGHT', 2, 0)
	frame.DuplicateButton:Size(17)

	S:HandleNextPrevButton(frame.DuplicateButton)
	S:HandleNextPrevButton(frame.NavigateBackwardButton)
	S:HandleNextPrevButton(frame.NavigateForwardButton)
	S:HandleEditBox(frame.FilterBox)

	frame.IsSkinned = true
end

function S:Blizzard_ScriptErrorsFrame()
	S:SecureHookScript(_G.ScriptErrorsFrame, 'OnShow', SkinOnShow)
end

function S:Blizzard_DebugTools()
	if E.private.skins.blizzard.tooltip then
		TT:SetStyle(_G.FrameStackTooltip)
	end

	--New Table Attribute Display: mouse over frame and (/tableinspect or [/fstack -> then Ctrl])
	SkinTableAttributeDisplay(_G.TableAttributeDisplay)
	hooksecurefunc(_G.TableInspectorMixin, 'OnLoad', SkinTableAttributeDisplay)
end
