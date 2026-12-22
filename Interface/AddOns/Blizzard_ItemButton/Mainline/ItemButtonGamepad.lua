--[[
	Shared gamepad prompted bindings for item buttons: FACE_BOTTOM and FACE_LEFT actions, plus a More Actions context menu on FACE_TOP.
	Usage:
		Inherit ItemButtonGamepadTemplate on the item button.
		Opt into actions with a comma-separated gamepadItemActions KeyValue. Available actions are in PRIMARY_ACTIONS and MORE_ACTIONS.
		View Appearance and Share are universal and need no opt-in.
		Opt into ScreenAction to let screens in SCREEN_ITEM_ACTIONS take over FACE_LEFT and hide blockable actions.
		Register the bindings on the owning frame with AddPromptedBindings(ItemButtonGamepadUtil.CreatePromptedBindings()).
	Overrides:
		GamepadGetItemLocation / GamepadGetItemLink when the button doesn't belong to a bag slot.
		Any GamepadCan* method to change when an action shows.
]]

local ITEM_BUTTON_CONTEXT = "ButtonContext_ItemButton";
local FEED_PET_SPELL_ID = 6991;
local OPEN_AUTOLOOT_HOLD_TIME = 0.5;

local function LeftClick(button)
	button:Click("LeftButton");
end

local function RightClick(button)
	button:Click("RightButton");
end

-- Every action must be listed in the button's gamepadItemActions, except universal ones, which every item button gets.
local PRIMARY_ACTIONS = {
	{
		name = "Repair", key = GAMEPAD_FACE_BOTTOM, label = CONTEXT_ACTION_LABEL_REPAIR,
		canRun = function(button) return button:GamepadCanRepair(); end,
		run = RightClick,
	},
	{
		name = "Select", key = GAMEPAD_FACE_BOTTOM, label = ACTION_LABEL_SELECT, showWhenUnusable = true,
		canRun = function(button) return button:GamepadCanSelect(); end,
		run = LeftClick,
	},
	{
		name = "Withdraw", key = GAMEPAD_FACE_LEFT, label = WITHDRAW, showWhenUnusable = true,
		canRun = function(button) return button:GamepadCanWithdraw(); end,
		run = RightClick,
	},
	{
		name = "Read", key = GAMEPAD_FACE_LEFT, label = CONTEXT_ACTION_LABEL_READ, blockable = true,
		canRun = function(button) return button:GamepadCanRead(); end,
		run = RightClick,
	},
	{
		name = "Open", key = GAMEPAD_FACE_LEFT, label = CONTEXT_ACTION_LABEL_OPEN, blockable = true,
		canRun = function(button) return button:GamepadCanOpen(); end,
		run = RightClick,
		holdRun = function(button) button:GamepadOpenWithAutoLoot(); end,
	},
	{
		name = "Use", key = GAMEPAD_FACE_LEFT, label = CONTEXT_ACTION_LABEL_USE, blockable = true,
		canRun = function(button) return button:GamepadCanUse(); end,
		run = function(button) button:GamepadUse(); end,
	},
	{
		name = "Equip", key = GAMEPAD_FACE_LEFT, label = CONTEXT_ACTION_LABEL_EQUIP, blockable = true,
		canRun = function(button) return button:GamepadCanEquip(); end,
		run = RightClick,
	},
};

local MORE_ACTIONS = {
	{
		name = "EquipFromMenu", label = CONTEXT_ACTION_LABEL_EQUIP, onlyWhenBlocked = true,
		canRun = function(button) return button:GamepadCanEquip(); end,
		run = function(button) button:GamepadEquipFromCursor(); end,
	},
	{
		name = "FeedPet", label = CONTEXT_ACTION_LABEL_FEED_TO_PET,
		canRun = function(button) return button:GamepadCanFeedPet(); end,
		run = function(button) button:GamepadFeedPet(); end,
	},
	{
		name = "BindToActionBar", label = CONTEXT_ACTION_LABEL_BIND_TO_GAMEPAD_ACTION_BAR,
		canRun = function(button) return button:GamepadCanBindToActionBar(); end,
		run = function(button) button:GamepadBindToActionBar(); end,
	},
	{
		name = "Destroy", label = CONTEXT_ACTION_LABEL_DESTROY_ITEM,
		canRun = function(button) return button:GamepadCanDestroy(); end,
		run = function(button) button:GamepadDestroy(); end,
	},
	{
		name = "ViewAppearance", label = CONTEXT_ACTION_LABEL_VIEW_APPEARANCE, universal = true,
		canRun = function(button) return button:GamepadCanViewAppearance(); end,
		run = function(button) button:GamepadViewAppearance(); end,
	},
	{
		name = "Share", label = SHARE_IN_CHAT, universal = true,
		canRun = function(button) return button:GamepadCanShare(); end,
		run = function(button) button:GamepadShare(); end,
	},
	{
		name = "Split", label = CONTEXT_ACTION_LABEL_SPLIT_ITEM_STACK,
		canRun = function(button) return button:GamepadCanSplit(); end,
		run = function(button) button:GamepadSplit(); end,
	},
	{
		name = "PostAuction", label = CONTEXT_ACTION_LABEL_SELL,
		canRun = function(button) return button:GamepadCanPostAuction(); end,
		run = RightClick,
	},
};

-- While one of these is shown, right-clicking an owned item replaces the primary action with the screen's action.
local SCREEN_ITEM_ACTIONS = {
	{ frameName = "MerchantFrame", label = CONTEXT_ACTION_LABEL_SELL, isActive = function(frame) return frame.selectedTab == 1; end }, -- Condition is essentially CanSellItems, checked the same way MerchantFrame does.
	{ frameName = "AuctionHouseFrame", label = CONTEXT_ACTION_LABEL_SELL, isActive = function(frame, button) return button:GamepadCanPostAuction()	end },
	{ frameName = "BankFrame", label = CONTEXT_ACTION_LABEL_EQUIP, isActive = function(bankFrame) return bankFrame:CanEquipFocusedItem(); end },
	{ frameName = "BankFrame", label = DEPOSIT, isActive = function(bankFrame) return bankFrame:CanDepositItems(); end },
};

ItemButtonGamepadMixin = {};

function ItemButtonGamepadMixin:GamepadIsActionEnabled(actionName)
	if not self.gamepadItemActionSet then
		self.gamepadItemActionSet = {};
		for name in string.gmatch(self.gamepadItemActions or "", "[^,%s]+") do
			self.gamepadItemActionSet[name] = true;
		end
	end

	return self.gamepadItemActionSet[actionName] == true;
end

function ItemButtonGamepadMixin:GamepadGetItemLocation()
	local itemLocation = self:GetItemLocation();
	if itemLocation and C_Item.DoesItemExist(itemLocation) then
		return itemLocation;
	end

	return nil;
end

function ItemButtonGamepadMixin:GamepadGetBagAndSlot()
	local itemLocation = self:GamepadGetItemLocation();
	if itemLocation and itemLocation:IsBagAndSlot() then
		return itemLocation:GetBagAndSlot();
	end

	return nil;
end

-- Buttons without an item location (vendor, guild bank) fall back to their item link.
function ItemButtonGamepadMixin:GamepadGetItemLink()
	local itemLocation = self:GamepadGetItemLocation();
	if itemLocation then
		return C_Item.GetItemLink(itemLocation);
	end

	return self:GetItemLink();
end

function ItemButtonGamepadMixin:GamepadGetItemID()
	local itemLink = self:GamepadGetItemLink();
	return itemLink and C_Item.GetItemInfoInstant(itemLink);
end

function ItemButtonGamepadMixin:GamepadHasItem()
	return self:GamepadGetItemLocation() ~= nil or self:GamepadGetItemLink() ~= nil;
end

function ItemButtonGamepadMixin:GamepadIsOwned()
	return self:GamepadGetItemLocation() ~= nil;
end

function ItemButtonGamepadMixin:GamepadIsInteractable()
	return self:GamepadHasItem() and not CursorHasItem();
end

function ItemButtonGamepadMixin:GamepadCanSelect()
	local type = GetCursorInfo();
	return not InRepairMode() and (CursorHasItem() or self:GamepadHasItem() or type == "item");
end

function ItemButtonGamepadMixin:GamepadCanRepair()
	local itemLocation = InRepairMode() and self:GamepadGetItemLocation();
	if not itemLocation then
		return false;
	end

	local durability, maxDurability;
	if itemLocation:IsBagAndSlot() then
		durability, maxDurability = C_Container.GetContainerItemDurability(itemLocation:GetBagAndSlot());
	elseif itemLocation:IsEquipmentSlot() then
		durability, maxDurability = GetInventoryItemDurability(itemLocation:GetEquipmentSlot());
	end

	return durability ~= nil and maxDurability ~= nil and durability < maxDurability;
end

function ItemButtonGamepadMixin:GamepadCanUseScreenAction()
	return self:GamepadIsInteractable() and self:GamepadGetBagAndSlot() ~= nil and not InRepairMode();
end

function ItemButtonGamepadMixin:GamepadCanRead()
	local bagID, slotIndex = self:GamepadGetBagAndSlot();
	if not bagID or CursorHasItem() or InRepairMode() then
		return false;
	end

	local info = C_Container.GetContainerItemInfo(bagID, slotIndex);
	return info ~= nil and info.isReadable;
end

function ItemButtonGamepadMixin:GamepadCanOpen()
	local bagID, slotIndex = self:GamepadGetBagAndSlot();
	if not bagID or CursorHasItem() or InRepairMode() then
		return false;
	end

	local info = C_Container.GetContainerItemInfo(bagID, slotIndex);
	return info ~= nil and info.hasLoot;
end

function ItemButtonGamepadMixin:GamepadCanUse()
	if not self:GamepadIsInteractable() or not self:GamepadIsOwned() or InRepairMode() then
		return false;
	end

	local itemID = self:GamepadGetItemID();
	return itemID ~= nil and C_Item.IsUsableItem(itemID);
end

function ItemButtonGamepadMixin:GamepadCanEquip()
	if not self:GamepadIsInteractable() or self:GamepadGetBagAndSlot() == nil or InRepairMode() then
		return false;
	end

	local itemID = self:GamepadGetItemID();
	return itemID ~= nil and C_Item.IsEquippableItem(itemID);
end

function ItemButtonGamepadMixin:GamepadCanWithdraw()
	return self:GamepadIsInteractable() and self:GamepadGetBagAndSlot() ~= nil and not InRepairMode();
end

function ItemButtonGamepadMixin:GamepadCanSplit()
	local itemLocation = self.SplitStack and self:GamepadGetItemLocation();
	return itemLocation and not C_Item.IsLocked(itemLocation) and C_Item.GetStackCount(itemLocation) > 1;
end

function ItemButtonGamepadMixin:GamepadCanFeedPet()
	if self:GamepadGetBagAndSlot() == nil or not C_Spell.IsSpellUsable(FEED_PET_SPELL_ID) then
		return false;
	end

	local itemID = self:GamepadGetItemID();
	return itemID ~= nil and C_PetInfo.CanPetEatItem(itemID);
end

function ItemButtonGamepadMixin:GamepadCanBindToActionBar()
	if not GamepadActionBarEditFrame or not self:GamepadIsOwned() then
		return false;
	end

	local itemID = self:GamepadGetItemID();
	return itemID ~= nil and (C_Item.IsUsableItem(itemID) or C_Item.IsEquippableItem(itemID));
end

function ItemButtonGamepadMixin:GamepadCanViewAppearance()
	local itemLocation = self:GamepadGetItemLocation();
	return itemLocation ~= nil and DressUpItemLocationValid(itemLocation);
end

function ItemButtonGamepadMixin:GamepadCanDestroy()
	return self:GamepadGetBagAndSlot() ~= nil;
end

function ItemButtonGamepadMixin:GamepadCanShare()
	return self:GamepadGetItemLink() ~= nil;
end

function ItemButtonGamepadMixin:GamepadCanOpenMoreActions()
	return self:GamepadIsInteractable() and not InRepairMode();
end

function ItemButtonGamepadMixin:GamepadCanPostAuction()
	if not AuctionHouseFrame or not AuctionHouseFrame:IsShown() then
		return false;
	end

	local itemLocation = self:GamepadGetItemLocation();
	if not itemLocation then
		return false;
	end

	return AuctionHouseFrame:IsListingAuctions() or C_AuctionHouse.IsSellItemValid(itemLocation, false);
end

function ItemButtonGamepadMixin:GamepadOpenWithAutoLoot()
	C_AutoLoot.SetUseAutoLootToggle(true);
	RightClick(self);
	C_AutoLoot.SetUseAutoLootToggle(false);
end

function ItemButtonGamepadMixin:GamepadUse()
	local bagID, slotIndex = self:GamepadGetBagAndSlot();
	if bagID and SpellIsTargeting() then
		C_Container.UseContainerItem(bagID, slotIndex);
		return;
	end

	RightClick(self);
end

function ItemButtonGamepadMixin:GamepadSplit()
	GamepadMode.FrameControlsManager:UnsuspendAllFrames();

	if not self:GamepadCanSplit() then
		return;
	end

	GamepadMode.FrameControlsManager:SuspendFrame();
	StackSplitFrame:OpenStackSplitFrame(C_Item.GetStackCount(self:GamepadGetItemLocation()), self, "BOTTOMRIGHT", "TOPRIGHT");
	ShowUIPanel(StackSplitFrame);
end

function ItemButtonGamepadMixin:GamepadFeedPet()
	if not self:GamepadCanFeedPet() then
		return;
	end

	-- Make sure the cursor wasn't already holding something.
	ClearCursor();
	C_Container.PickupContainerItem(self:GamepadGetBagAndSlot());

	if CursorHasItem() then
		C_Item.DropItemOnUnit("pet");
		-- Clear the cursor again in case DropItemOnUnit failed for some reason.
		ClearCursor();
	end
end

function ItemButtonGamepadMixin:GamepadEquipFromCursor()
	if not self:GamepadCanEquip() then
		return;
	end

	ClearCursor();
	C_Container.PickupContainerItem(self:GamepadGetBagAndSlot());
	if CursorHasItem() then
		AutoEquipCursorItem();
		ClearCursor();
	end
end

function ItemButtonGamepadMixin:GamepadBindToActionBar()
	GamepadActionBarEditFrame:BindItem(self:GamepadGetItemID());
end

function ItemButtonGamepadMixin:GamepadViewAppearance()
	DressUpItemLocation(self:GamepadGetItemLocation());
end

function ItemButtonGamepadMixin:GamepadDestroy()
	C_Item.ConfirmDeleteItem(C_Item.GetItemGUID(self:GamepadGetItemLocation()));
end

function ItemButtonGamepadMixin:GamepadShare()
	local itemLink = self:GamepadGetItemLink();
	if itemLink and not ChatFrameUtil.InsertLink(itemLink) then
		ChatFrameUtil.OpenChat(itemLink);
	end
end

ItemButtonGamepadUtil = {};

local function GetShownScreenItemAction(button)
	local foundAction, foundFrame = nil, nil;
	for _, screenAction in ipairs(SCREEN_ITEM_ACTIONS) do
		local frame = _G[screenAction.frameName];
		if frame and frame:IsShown() then
			foundAction = screenAction
			foundFrame = frame;
			if not screenAction.isActive or screenAction.isActive(frame, button) then
				break;
			end
		end
	end
	return foundAction, foundFrame;
end

local function IsActionAvailable(button, action)
	if not action.universal and not button:GamepadIsActionEnabled(action.name) then
		return false;
	end

	local blockedByScreen = (action.blockable or action.onlyWhenBlocked) and button:GamepadIsActionEnabled("ScreenAction") and GetShownScreenItemAction(button) ~= nil;
	if (action.blockable and blockedByScreen) or (action.onlyWhenBlocked and not blockedByScreen) then
		return false;
	end

	return action.canRun(button);
end

local function RunOnFocusedButton(run)
	local button = SmartNavigation:GetCurrentButton();
	if button then
		run(button);
	end
end

local function CreatePrimaryBinding(action)
	local onTap = GenerateClosure(RunOnFocusedButton, action.run);
	local binding;
	if action.holdRun then
		binding = GamepadSharedUtility.CreateTapOrHoldPromptedBinding(action.key, OPEN_AUTOLOOT_HOLD_TIME, onTap, GenerateClosure(RunOnFocusedButton, action.holdRun), action.label);
	else
		binding = GamepadSharedUtility.CreatePromptedBinding(action.key, onTap, action.label);
	end

	-- Only fall back to a greyed prompt on buttons that opt into the action, so it doesn't mask other actions on the same key.
	binding:SetVisibilityType(function()
		local button = SmartNavigation:GetCurrentButton();
		local alwaysShow = action.showWhenUnusable and button ~= nil and button.GamepadIsActionEnabled ~= nil and button:GamepadIsActionEnabled(action.name);
		return alwaysShow and PromptedBindingMixin.VISIBILITY_TYPE.ALWAYS or PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE;
	end);
	binding:AddButtonContext(ITEM_BUTTON_CONTEXT);
	binding:AddCondition(function()
		local button = SmartNavigation:GetCurrentButton();
		return button ~= nil and IsActionAvailable(button, action);
	end);

	return binding;
end

local function CreateScreenActionBinding()
	local function GetAvailableScreenAction()
		local button = SmartNavigation:GetCurrentButton();
		if not button or not button:GamepadIsActionEnabled("ScreenAction") or not button:GamepadCanUseScreenAction() then
			return nil;
		end

		local screenAction, frame = GetShownScreenItemAction(button);
		if not screenAction then
			return nil;
		end

		if screenAction.isActive and not screenAction.isActive(frame, button) then
			return nil;
		end

		return screenAction;
	end

	local binding = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_LEFT, GenerateClosure(RunOnFocusedButton, RightClick), nil);
	binding:SetLabelFunction(function()
		local screenAction = GetAvailableScreenAction();
		return screenAction and screenAction.label;
	end);
	binding:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	binding:AddButtonContext(ITEM_BUTTON_CONTEXT);
	binding:AddCondition(function()
		return GetAvailableScreenAction() ~= nil;
	end);

	return binding;
end

local function OpenContextMenu()
	SmartNavigation:Signal("OpenContextMenu");
end

local function CreateMoreActionsBinding()
	local binding = GamepadSharedUtility.CreatePromptedBinding(GAMEPAD_FACE_TOP, OpenContextMenu, CONTEXT_ACTION_LABEL_MORE_ACTIONS);
	binding:SetVisibilityType(PromptedBindingMixin.VISIBILITY_TYPE.ONLY_IF_USABLE);
	binding:AddButtonContext(ITEM_BUTTON_CONTEXT);
	binding:AddCondition(function()
		local button = SmartNavigation:GetCurrentButton();
		return button ~= nil and button:GamepadCanOpenMoreActions();
	end);

	return binding;
end

local function GenerateMoreActionsMenu(owner, rootDescription)
	for _, action in ipairs(MORE_ACTIONS) do
		if IsActionAvailable(owner, action) then
			rootDescription:CreateButton(action.label, GenerateClosure(action.run, owner));
		end
	end
end

function ItemButtonGamepadMixin:OnSignal(signal)
	if signal == "OpenContextMenu" and self:GamepadCanOpenMoreActions() then
		local menu = MenuUtil.CreateContextMenu(self, GenerateMoreActionsMenu);
		self:LockHighlight();
		menu:SetClosedCallback(GenerateClosure(self.UnlockHighlight, self));
	end
end

-- Returns actions for ItemButtons, in priority order, to add to the owning frame's footer.
function ItemButtonGamepadUtil.CreatePromptedBindings()
	local bindings = { CreateScreenActionBinding() };
	for _, action in ipairs(PRIMARY_ACTIONS) do
		table.insert(bindings, CreatePrimaryBinding(action));
	end
	table.insert(bindings, CreateMoreActionsBinding());
	return bindings;
end
