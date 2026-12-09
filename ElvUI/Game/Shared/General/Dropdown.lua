local E, L, V, P, G = unpack(ElvUI)

local _G = _G
local next = next
local tinsert = tinsert

local CreateFrame = CreateFrame
local GetCursorPosition = GetCursorPosition
local ToggleFrame = ToggleFrame
local UIParent = UIParent

local function OnClick(btn)
	if btn.func then
		btn.func()
	end

	btn:GetParent():Hide()
end

local function OnEnter(btn)
	if btn.hoverTex then
		btn.hoverTex:Show()
	end
end

local function OnLeave(btn)
	if btn.hoverTex then
		btn.hoverTex:Hide()
	end
end

local function CreateButton(frame, i)
	local button = CreateFrame('Button', nil, frame)
	button:SetScript('OnEnter', OnEnter)
	button:SetScript('OnLeave', OnLeave)
	frame.buttons[i] = button

	local hover = button:CreateTexture(nil, 'OVERLAY')
	hover:SetAllPoints()
	hover:SetTexture(E.Media.Textures.Highlight)
	hover:SetVertexColor(1, 1, 1, 0.25)
	hover:SetBlendMode('ADD')
	hover:Hide()
	button.hoverTex = hover

	local text = button:CreateFontString(nil, 'BORDER')
	text:SetAllPoints()
	text:FontTemplate(nil, 12, 'OUTLINE')
	text:SetJustifyH('LEFT')
	button.text = text

	return button
end

function E:DropDown(list, frame, width, height, padding, xOffset, yOffset)
	if not width then width = 135 end
	if not height then height = 16 end
	if not padding then padding = 10 end

	if not frame.buttons then
		frame.buttons = {}

		frame:SetFrameStrata('DIALOG')
		frame:SetClampedToScreen(true)
		frame:Hide()

		tinsert(_G.UISpecialFrames, frame:GetName())
	end

	for _, button in next, frame.buttons do
		button:Hide()
	end

	local visibleCount = 0
	for i = 1, #list do
		local entry = list[i]
		if entry and entry.text then
			visibleCount = visibleCount + 1
			local button = frame.buttons[visibleCount] or CreateButton(frame, visibleCount)
			button.text:SetText(entry.text)
			button.func = entry.func

			button:Show()
			button:ClearAllPoints()
			button:SetScript('OnClick', OnClick)
			button:Size(width, height)

			if visibleCount == 1 then
				button:Point('TOPLEFT', frame, 'TOPLEFT', padding, -padding)
			else
				button:Point('TOPLEFT', frame.buttons[visibleCount-1], 'BOTTOMLEFT')
			end
		end
	end

	local x, y = GetCursorPosition()
	local scale = UIParent:GetEffectiveScale() or E.uiscale or 1
	local SPACING = padding * 2

	frame:ClearAllPoints()
	frame:Point('TOPLEFT', UIParent, 'BOTTOMLEFT', (x / scale) + (xOffset or 0), (y / scale) + (yOffset or 0))
	frame:Size(width + SPACING, (visibleCount * height) + SPACING)

	ToggleFrame(frame)
end
