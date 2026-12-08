-- Compat335_FileDataIDs.lua: Auto-extracted FileDataID -> WoW 3.3.5a texture path map
local Compat = _G.ElvUI_Compat335 or {}
_G.ElvUI_Compat335 = Compat

Compat.FILE_DATA_IDS = {
	[130751] = [[Interface\Buttons\UI-CheckBox-Check]],
	[130753] = [[Interface\Buttons\UI-CheckBox-Highlight]],
	[130755] = [[Interface\Buttons\UI-CheckBox-Up]],
	[130761] = [[Interface\Buttons\UI-DialogBox-Button-Down]],
	[130762] = [[Interface\Buttons\UI-DialogBox-Button-Highlight]],
	[130763] = [[Interface\Buttons\UI-DialogBox-Button-Up]],
	[130820] = [[Interface\Buttons\UI-MinusButton-DOWN]],
	[130821] = [[Interface\Buttons\UI-MinusButton-UP]],
	[130836] = [[Interface\Buttons\UI-PlusButton-DOWN]],
	[130837] = [[Interface\Buttons\UI-PlusButton-Hilight]],
	[130838] = [[Interface\Buttons\UI-PlusButton-UP]],
	[130843] = [[Interface\Buttons\UI-RadioButton]],
	[130939] = [[Interface\ChatFrame\ChatFrameColorSwatch]],
	[130940] = [[Interface\ChatFrame\ChatFrameExpandArrow]],
	[130980] = [[Interface\ContainerFrame\KeyRing-Bag-Icon]],
	[131080] = [[Interface\DialogFrame\UI-DialogBox-Header]],
	[132854] = [[Interface\ICONS\INV_Enchant_DustArcane]],
	[133074] = [[interface\icons\inv_helmet_06.blp]],
	[133784] = [[Interface\ICONS\INV_Misc_Coin_01]],
	[134237] = [[Interface\ICONS\INV_Misc_Key_03]],
	[134376] = [[Interface\ICONS\INV_Misc_PocketWatch_01]],
	[134400] = [[Interface\Icons\INV_Misc_QuestionMark]],
	[134419] = [[Interface\Icons\INV_Misc_Rune_06]],
	[136243] = [[Interface\ICONS\Trade_Engineering]],
	[136460] = [[Interface\Minimap\Tracking\None]],
	[136511] = [[Interface\PaperDoll\UI-PaperDoll-Slot-Bag]],
	[136580] = [[Interface\PaperDollInfoFrame\UI-Character-Tab-Highlight]],
	[136810] = [[Interface\QuestFrame\UI-QuestTitleHighlight]],
	[137056] = [[Interface\Tooltips\UI-Tooltip-Background]],
	[137057] = [[Interface\Tooltips\UI-Tooltip-Border]],
	[188523] = [[Tileset\Generic\Checkers]],
	[235486] = [[Interface\Calendar\MeetingIcon]],
	[236293] = [[interface\icons\ability_warlock_demonicpower]],
	[251963] = [[Interface\PaperDollInfoFrame\UI-GearManager-Border]],
	[251966] = [[Interface\PaperDollInfoFrame\UI-GearManager-Title-Background]],
	[443269] = [[Interface\Common\StreamCircle]],
	[443270] = [[Interface\Common\StreamFrame]],
	[450905] = [[Interface\ICONS\misc_arrowdown]],
	[457289] = [[Interface\Common\StreamSpark]],
	[796351] = [[Interface\FriendsFrame\Battlenet-BattlenetIcon]],
	[2056011] = [[Interface\ICONS\UI_Chat]],
	[3500068] = [[Interface\Waypoint\WaypoinMapPinUI]],
}

function Compat.ResolveTexture(tex)
	if type(tex) == "number" then
		if tex == 0 then return "" end
		return Compat.FILE_DATA_IDS[tex] or [[Interface\Icons\INV_Misc_QuestionMark]]
	end
	return tex
end
