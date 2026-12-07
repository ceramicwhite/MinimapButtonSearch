local _, addon = ...;

-- A search box for MinimapButtonButton's panel: what is typed greys out the buttons that do not match, so the one wanted shows
-- without hovering over them one by one. MinimapButtonButton's code is private to it, so this only uses what any addon can see:
-- its main button is a global frame, its panel is that frame's one child and the buttons it has collected are the panel's children.

local MIN_WIDTH = 150;
local HEIGHT = 24;
local GAP = 2;
local DIM_ALPHA = 0.25;
local GREY_DEPTH = 2; -- how many frames down inside a button its pictures are greyed

-- MinimapButtonButton replaces each collected button's own SetAlpha with one that does nothing (so other addons cannot fade them),
-- and sets alpha itself with this, the frame method everything shares. So must this.
local setAlpha = _G.UIParent.SetAlpha;

--##############################################################################
-- what counts as a match
--##############################################################################

-- Lower case, no colour codes, only letters and digits (bytes over 127 are kept: they are other alphabets).
local function normalize (text)
  text = tostring(text or ''):gsub('|c%x%x%x%x%x%x%x%x', ''):gsub('|r', '');
  return (text:lower():gsub('[^%w\128-\255]', ''));
end

-- `haystack` is already normalized. Every word typed has to be in it, in any order; a blank search matches everything.
local function matches (query, haystack)
  for typed in query:gmatch('%S+') do
    local word = normalize(typed);

    if (word ~= '' and not haystack:find(word, 1, true)) then
      return false;
    end
  end

  return true;
end

local function pick (name)
  return (_G.C_AddOns and _G.C_AddOns[name]) or _G[name];
end

local function addOnInfo (index)
  local name, title = pick('GetAddOnInfo')(index);

  if (type(name) == 'table') then
    return name.name, name.title;
  end

  return name, title;
end

local addOns; -- { key = normalized folder name, title = normalized title }, read at the first search, when every addon is loaded

local function listAddOns ()
  if (addOns == nil) then
    addOns = {};

    for index = 1, pick('GetNumAddOns')() do
      local name, title = addOnInfo(index);

      if (name) then
        addOns[#addOns + 1] = { key = normalize(name), title = normalize(title) };
      end
    end
  end

  return addOns;
end

local function linked (name, key)
  return #name >= 3 and #key >= 3 and (name:find(key, 1, true) ~= nil or key:find(name, 1, true) ~= nil);
end

local searchable = setmetatable({}, { __mode = 'k' });

-- What a button can be found by: its frame name, what its addon calls its data object, and the title of the addon whose folder
-- name goes with the button's name (a frame is often named for the folder, a person looks for the title). Joined with spaces so a
-- word cannot be found across two of them.
local function haystackOf (button)
  if (searchable[button] == nil) then
    local object = (type(button.dataObject) == 'table') and button.dataObject or {};
    local frameName = normalize(button:GetName());
    local name = normalize(object.tocname or frameName:gsub('^libdbicon10', ''));
    local parts = { frameName, normalize(object.label), normalize(object.text), normalize(object.tocname) };

    for _, entry in ipairs(listAddOns()) do
      if (linked(name, entry.key)) then
        parts[#parts + 1] = entry.title;
      end
    end

    searchable[button] = table.concat(parts, ' ');
  end

  return searchable[button];
end

--##############################################################################
-- greying out
--##############################################################################

local before = setmetatable({}, { __mode = 'k' }); -- picture -> was it grey before this addon touched it

local function grey (frame, on, depth)
  for _, region in ipairs({ frame:GetRegions() }) do
    if (region.SetDesaturated) then
      if (on) then
        if (before[region] == nil) then
          before[region] = (region.IsDesaturated and region:IsDesaturated()) or false;
        end

        region:SetDesaturated(true);
      elseif (before[region] ~= nil) then
        region:SetDesaturated(before[region]);
        before[region] = nil;
      end
    end
  end

  if (depth < GREY_DEPTH) then
    for _, child in ipairs({ frame:GetChildren() }) do
      grey(child, on, depth + 1);
    end
  end
end

-- Buttons all have names (MinimapButtonButton only collects named frames); a frame without one is a skin's, not a button.
local function filter (panel, box, query)
  local on = normalize(query) ~= '';

  for _, button in ipairs({ panel:GetChildren() }) do
    if (button ~= box and button:GetName()) then
      local dim = on and not matches(query, haystackOf(button));

      setAlpha(button, dim and DIM_ALPHA or 1);
      grey(button, dim, 0);
    end
  end
end

--##############################################################################
-- the box
--##############################################################################

-- Above the panel, as wide as it is. Under it instead when the screen has no room above, or the main button is there: the layouts
-- that hang the panel under the main button put it right above the panel's top edge.
local function place (box, panel, main)
  box:SetWidth(math.max(panel:GetWidth(), MIN_WIDTH));
  box:ClearAllPoints();

  local top = panel:GetTop();
  local mainTop = main:GetTop();
  local above = true;

  if (top) then
    local screenTop = _G.UIParent:GetTop() * _G.UIParent:GetEffectiveScale() / panel:GetEffectiveScale();

    above = (top + HEIGHT + GAP <= screenTop) and
        not (mainTop and mainTop > top + 1 and main:GetBottom() < top + HEIGHT + GAP);
  end

  if (above) then
    box:SetPoint('BOTTOM', panel, 'TOP', 0, GAP);
  else
    box:SetPoint('TOP', panel, 'BOTTOM', 0, -GAP);
  end
end

local function createBox (panel, main)
  local box = _G.CreateFrame('EditBox', nil, panel, _G.BackdropTemplateMixin and 'BackdropTemplate');

  box:SetSize(MIN_WIDTH, HEIGHT);
  box:SetAutoFocus(false); -- or every key meant for the game would be typed here whenever the panel opens
  box:SetFontObject('GameFontHighlight');
  box:SetTextInsets(10, 10, 0, 0);
  box:SetMaxLetters(40);

  if (box.SetBackdrop) then
    box:SetBackdrop({
      bgFile = 'Interface/Tooltips/UI-Tooltip-Background',
      edgeFile = 'Interface/Tooltips/UI-Tooltip-Border',
      edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    });
    box:SetBackdropColor(0, 0, 0, 1);
  end

  local hint = box:CreateFontString(nil, 'ARTWORK', 'GameFontDisable');
  hint:SetText('Search addons...');
  hint:SetPoint('LEFT', box, 'LEFT', 10, 0);

  local function updateHint ()
    if (box:GetText() == '' and not box:HasFocus()) then
      hint:Show();
    else
      hint:Hide();
    end
  end

  box:SetScript('OnTextChanged', function ()
    updateHint();
    filter(panel, box, box:GetText());
  end);
  box:SetScript('OnEditFocusGained', updateHint);
  box:SetScript('OnEditFocusLost', updateHint);
  box:SetScript('OnEnterPressed', box.ClearFocus);
  box:SetScript('OnEscapePressed', function ()
    box:SetText('');
    box:ClearFocus();
  end);

  panel:HookScript('OnShow', function () place(box, panel, main); end);
  panel:HookScript('OnSizeChanged', function () place(box, panel, main); end);
  panel:HookScript('OnHide', function ()
    box:SetText('');
    box:ClearFocus();
  end);

  updateHint();
  place(box, panel, main);

  return box;
end

local main = _G.MinimapButtonButtonButton;

if (main == nil or main:GetChildren() == nil) then
  print('|cff00ffffMinimapButtonButton Search Bar|r could not find the panel of MinimapButtonButton, so it does nothing.');
else
  createBox((main:GetChildren()), main);
end

addon.normalize = normalize;
addon.matches = matches;
