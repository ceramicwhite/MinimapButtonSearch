-- Runs the addon against a stand-in for the game's frames: `lua tests/run.lua` (or luajit).
-- The game cannot be run from here, so this only shows what the addon does with the calls it makes, not that the client answers as the stand-in does.

local unpack = unpack or table.unpack
local say = print -- the tests swap out the game's print, so the report keeps its own
local ROOT = (arg and arg[0] or 'tests/run.lua'):gsub('tests/run%.lua$', '')

--##############################################################################
-- stand-ins
--##############################################################################

local function newFrame (name)
  local f = { name = name, children = {}, regions = {}, scripts = {}, hooks = {}, shown = true, width = 40, height = 40, top = 500, bottom = 460, scale = 1 }
  local m = {}
  function m.GetName () return f.name end
  function m.GetChildren () return unpack(f.children) end
  function m.GetRegions () return unpack(f.regions) end
  function m.GetWidth () return f.width end
  function m.GetTop () return f.top end
  function m.GetBottom () return f.bottom end
  function m.GetEffectiveScale () return f.scale end
  function m.SetWidth (_, w) f.width = w end
  function m.SetSize (_, w, h) f.width, f.height = w, h end
  function m.ClearAllPoints () f.points = {} end
  function m.SetPoint (_, ...) f.points = f.points or {}; f.points[#f.points + 1] = { ... } end
  function m.SetScript (_, event, fn) f.scripts[event] = fn end
  function m.HookScript (_, event, fn) f.hooks[event] = f.hooks[event] or {}; table.insert(f.hooks[event], fn) end
  function m.IsShown () return f.shown end
  function m.Show (self) if not f.shown then f.shown = true; self:fire('OnShow') end end
  function m.Hide (self) if f.shown then f.shown = false; self:fire('OnHide') end end
  function m.fire (self, event, ...)
    if f.scripts[event] then f.scripts[event](self, ...) end
    for _, fn in ipairs(f.hooks[event] or {}) do fn(self, ...) end
  end
  -- what a skin or a layout does to a frame, which the tests set up by hand
  function m.SetFrameBox (_, top, bottom, width) f.top, f.bottom, f.width = top, bottom, width or f.width end
  f.self = setmetatable({ raw = f }, { __index = m })
  return f.self
end

local function adopt (parent, child)
  table.insert(parent.raw.children, child)
  return child
end

local function newTexture (desaturated)
  local t = { grey = desaturated or false }
  function t:SetDesaturated (on) self.grey = on end
  function t:IsDesaturated () return self.grey end
  return t
end

-- the game's own method, which every frame shares: what the addon must use because the buttons' own SetAlpha is switched off
local function rawSetAlpha (frame, alpha) frame.alpha = alpha end

local addons = {
  { 'DBM-Core', 'Deadly Boss Mods' },
  { 'Questie', '|cffff0000Questie|r' },
  { 'Auctionator', 'Auctionator' },
  { 'ZygorGuidesViewer', 'Zygor Guides' },
}

local W -- the world built for the test in hand

local function world (opts)
  opts = opts or {}
  local out = {}
  local printed = {}

  local ui = newFrame('UIParent')
  ui.SetAlpha = rawSetAlpha
  ui:SetFrameBox(1000, 0, 1920)

  _G.UIParent = ui
  _G.print = function (...) printed[#printed + 1] = table.concat({ ... }, ' ') end
  _G.C_AddOns = {
    GetNumAddOns = function () return #addons end,
    GetAddOnInfo = function (i) local a = addons[i]; if opts.tableInfo then return { name = a[1], title = a[2] } end return a[1], a[2] end,
  }
  _G.BackdropTemplateMixin = {}

  local main = newFrame('MinimapButtonButtonButton')
  main:SetFrameBox(500, 456, 44)
  local panel = adopt(main, newFrame(nil))
  panel:SetFrameBox(500, 300, 220)
  panel.raw.shown = false
  if not opts.noMain then _G.MinimapButtonButtonButton = main else _G.MinimapButtonButtonButton = nil end

  local function button (name, extra)
    local b = adopt(panel, newFrame(name))
    b.SetAlpha = function () end -- MinimapButtonButton does this to every button it collects
    b.icon, b.border = newTexture(), newTexture()
    b.raw.regions = { b.icon, b.border }
    for k, v in pairs(extra or {}) do b[k] = v end
    return b
  end
  out.zygor = button('ZygorGuidesViewerMapIcon')
  out.dbm = button('LibDBIcon10_DBM')
  out.questie = button('LibDBIcon10_Questie')
  out.helper = button('QHMinimapButton', { dataObject = { label = 'Quest Helper' } })
  out.atlas = button('AtlasLootMinimapButton')
  out.buttons = { out.zygor, out.dbm, out.questie, out.helper, out.atlas }

  out.addon = {}
  _G.CreateFrame = function (kind, name, parent)
    local f = newFrame(name)
    local text, focus = '', false
    function f:SetAutoFocus () end
    function f:SetFontObject () end
    function f:SetTextInsets () end
    function f:SetMaxLetters () end
    function f:SetBackdrop () end
    function f:SetBackdropColor () end
    function f:GetText () return text end
    function f:SetText (t) if t ~= text then text = t; self:fire('OnTextChanged', false) end end
    function f:HasFocus () return focus end
    function f:SetFocus () focus = true; self:fire('OnEditFocusGained') end
    function f:ClearFocus () if focus then focus = false; self:fire('OnEditFocusLost') end end
    function f:CreateFontString ()
      local s = { shown = true }
      function s:SetText () end
      function s:SetPoint () end
      function s:Show () self.shown = true end
      function s:Hide () self.shown = false end
      out.hint = s
      return s
    end
    adopt(parent, f)
    out.box = f
    return f
  end

  local chunk = assert(loadfile(ROOT .. 'MinimapButtonSearch.lua'))
  chunk('MinimapButtonSearch', out.addon)

  out.main, out.panel, out.printed = main, panel, printed
  out.type = function (text) out.box:SetText(text) end
  out.alphas = function ()
    local r = {}
    for i, b in ipairs(out.buttons) do r[i] = b.alpha end
    return r
  end
  W = out
  return out
end

--##############################################################################
-- tiny runner
--##############################################################################

local failed, passed = 0, 0
local function test (name, fn)
  local ok, err = pcall(fn)
  if ok then passed = passed + 1 else failed = failed + 1; say('FAIL  ' .. name .. '\n      ' .. tostring(err)) end
end
local function eq (got, want, what)
  if got ~= want then error((what or 'value') .. ': wanted ' .. tostring(want) .. ', got ' .. tostring(got), 2) end
end
local DIM = 0.25

--##############################################################################
-- what counts as a match
--##############################################################################

test('a blank search, or one of only punctuation, matches everything', function ()
  local w = world()
  eq(w.addon.matches('', 'x'), true)
  eq(w.addon.matches('   ', 'x'), true)
  eq(w.addon.matches(' -- ', 'x'), true)
end)

test('capitals, spaces and punctuation do not matter, on either side', function ()
  local w = world()
  local n = w.addon.normalize
  eq(w.addon.matches('ZYGOR', n('ZygorGuidesViewerMapIcon')), true)
  eq(w.addon.matches('deadly boss', n('Deadly Boss Mods')), true)
  eq(w.addon.matches('deadlyboss', n('Deadly Boss Mods')), true)
  eq(w.addon.matches('boss-mods', n('Deadly Boss Mods')), true)
end)

test('every word has to be found, in any order', function ()
  local w = world()
  local hay = w.addon.normalize('Deadly Boss Mods')
  eq(w.addon.matches('mods deadly', hay), true)
  eq(w.addon.matches('deadly zygor', hay), false)
end)

test('colour codes are not part of a name', function ()
  eq(world().addon.normalize('|cffff0000Questie|r'), 'questie')
end)

--##############################################################################
-- greying out
--##############################################################################

test('typing greys out the buttons that do not match and leaves the ones that do', function ()
  local w = world()
  w.type('zygor')
  eq(w.zygor.alpha, 1, 'match')
  for _, b in ipairs({ w.dbm, w.questie, w.helper, w.atlas }) do
    eq(b.alpha, DIM, b:GetName())
    eq(b.icon.grey, true, b:GetName() .. ' icon')
    eq(b.border.grey, true, b:GetName() .. ' border')
  end
  eq(w.zygor.icon.grey, false, 'match icon')
end)

test('matches the title of the addon whose folder name is in the button name', function ()
  local w = world()
  w.type('deadly')
  eq(w.dbm.alpha, 1, 'DBM button, folder DBM-Core')
  eq(w.zygor.alpha, DIM)
  w.type('boss mods')
  eq(w.dbm.alpha, 1)
  w.type('guides')
  eq(w.zygor.alpha, 1, 'Zygor Guides, folder ZygorGuidesViewer')
  eq(w.dbm.alpha, DIM)
end)

test('reads the addon list whichever way the game hands it back', function ()
  local w = world({ tableInfo = true })
  w.type('deadly')
  eq(w.dbm.alpha, 1)
  eq(w.zygor.alpha, DIM)
end)

test('matches the label an addon gives its data object', function ()
  local w = world()
  w.type('quest helper')
  eq(w.helper.alpha, 1)
  eq(w.atlas.alpha, DIM)
end)

test('a title with colour codes is found without them', function ()
  local w = world()
  w.type('questie')
  eq(w.questie.alpha, 1)
  eq(w.dbm.alpha, DIM)
end)

test('clearing the search brings everything back, and an icon that was grey already stays grey', function ()
  local w = world()
  w.atlas.icon.grey = true
  w.type('zygor')
  w.type('')
  for i, a in ipairs(w.alphas()) do eq(a, 1, 'button ' .. i) end
  eq(w.dbm.icon.grey, false, 'dbm icon')
  eq(w.atlas.icon.grey, true, 'icon that was grey before')
  eq(w.atlas.border.grey, false, 'atlas border')
end)

test('a search with no match greys out every button', function ()
  local w = world()
  w.type('qqqq')
  for _, a in ipairs(w.alphas()) do eq(a, DIM) end
end)

test('leaves alone the box itself and any frame without a name, such as a skin\'s backdrop', function ()
  local w = world()
  local backdrop = adopt(w.panel, newFrame(nil))
  w.type('zygor')
  eq(backdrop.alpha, nil, 'unnamed frame')
  eq(w.box.alpha, nil, 'the box')
end)

test('greys the pictures in a button\'s own frames too', function ()
  local w = world()
  local inner = adopt(w.dbm, newFrame('inner'))
  inner.raw.regions = { newTexture() }
  w.type('zygor')
  eq(inner.raw.regions[1].grey, true)
  w.type('')
  eq(inner.raw.regions[1].grey, false)
end)

--##############################################################################
-- keys and closing
--##############################################################################

test('closing the panel clears the search and brings the buttons back', function ()
  local w = world()
  w.panel:Show()
  w.box:SetFocus()
  w.type('zygor')
  w.panel:Hide()
  eq(w.box:GetText(), '')
  eq(w.box:HasFocus(), false)
  for _, a in ipairs(w.alphas()) do eq(a, 1) end
end)

test('escape clears the text and lets go of the keyboard', function ()
  local w = world()
  w.box:SetFocus()
  w.type('zygor')
  w.box:fire('OnEscapePressed')
  eq(w.box:GetText(), '')
  eq(w.box:HasFocus(), false)
  eq(w.dbm.alpha, 1)
end)

test('enter lets go of the keyboard and keeps the search', function ()
  local w = world()
  w.box:SetFocus()
  w.type('zygor')
  w.box:fire('OnEnterPressed')
  eq(w.box:HasFocus(), false)
  eq(w.box:GetText(), 'zygor')
  eq(w.dbm.alpha, DIM)
end)

test('the hint shows only while the box is empty and not being typed in', function ()
  local w = world()
  eq(w.hint.shown, true, 'empty')
  w.box:SetFocus()
  eq(w.hint.shown, false, 'focused')
  w.box:ClearFocus()
  w.type('z')
  eq(w.hint.shown, false, 'has text')
  w.type('')
  eq(w.hint.shown, true, 'empty again')
end)

--##############################################################################
-- where the box goes
--##############################################################################

local function where (w)
  local p = w.box.raw.points[#w.box.raw.points]
  return p[1], p[2], p[3]
end

test('sits above the panel, beside the main button, as in the default layout', function ()
  local w = world()
  w.panel:Show()
  local at, to, rel = where(w)
  eq(at, 'BOTTOM'); eq(to, w.panel); eq(rel, 'TOP')
end)

test('is as wide as the panel, but never narrower than a box can be typed in', function ()
  local w = world()
  w.panel:Show()
  eq(w.box.raw.width, 220, 'wide panel')
  w.panel:SetFrameBox(500, 300, 60)
  w.panel:fire('OnSizeChanged')
  eq(w.box.raw.width, 150, 'narrow panel')
end)

test('follows the panel when its size changes while it is open', function ()
  local w = world()
  w.panel:Show()
  w.panel:SetFrameBox(500, 300, 300)
  w.panel:fire('OnSizeChanged')
  eq(w.box.raw.width, 300)
end)

test('goes under the panel when there is no room above it on the screen', function ()
  local w = world()
  w.panel:SetFrameBox(990, 800, 220)
  w.main:SetFrameBox(990, 946, 44)
  w.panel:Show()
  local at, _, rel = where(w)
  eq(at, 'TOP'); eq(rel, 'BOTTOM')
end)

test('goes under the panel when the main button hangs just above it, as in the down layouts', function ()
  local w = world()
  w.main:SetFrameBox(544, 500, 44) -- bottom edge on the panel's top edge
  w.panel:SetFrameBox(500, 300, 44)
  w.panel:Show()
  local at, _, rel = where(w)
  eq(at, 'TOP'); eq(rel, 'BOTTOM')
end)

test('counts the panel\'s scale when it asks if there is room on the screen', function ()
  local w = world()
  w.panel.raw.scale = 2
  w.panel:SetFrameBox(480, 300, 220) -- 960 on the screen, 40 under the top: room for a box of 24 + gap, not at scale 2 unless it is counted
  w.main:SetFrameBox(480, 440, 44)
  w.panel:Show()
  local at = where(w)
  eq(at, 'TOP', 'at scale 2 the 26 high box takes 52 screen units, more than the 40 left')
end)

--##############################################################################
-- what the addon needs from MinimapButtonButton
--##############################################################################

test('says so once, and does nothing else, when MinimapButtonButton\'s button is not there', function ()
  local w = world({ noMain = true })
  eq(#w.printed, 1)
  eq(w.printed[1]:find('MinimapButtonButton', 1, true) ~= nil, true)
  eq(w.box, nil)
end)

--##############################################################################
-- what a release is made of
--##############################################################################

local function read (path)
  local f = assert(io.open(ROOT .. path, 'rb'), 'missing ' .. path)
  local text = f:read('*a')
  f:close()
  return text
end

test('every TOC has the same version and lists the code', function ()
  local version
  for _, suffix in ipairs({ '', '_Vanilla', '_TBC', '_Wrath', '_Cata', '_Mists', '_Camelot' }) do
    local toc = read('MinimapButtonSearch' .. suffix .. '.toc')
    local v = toc:match('## Version: ([^\r\n]+)')
    version = version or v
    eq(v, version, 'version in the ' .. suffix .. ' TOC')
    eq(toc:find('MinimapButtonSearch.lua', 1, true) ~= nil, true, 'the ' .. suffix .. ' TOC lists the code')
    eq(toc:match('## Title: ([^\r\n]+)'), 'MinimapButtonButton Search Bar', 'the name of the project on CurseForge, in the ' .. suffix .. ' TOC')
    eq(toc:match('## X%-Curse%-Project%-ID: ([^\r\n]+)'), '1859249', 'the CurseForge project, in the ' .. suffix .. ' TOC')
    eq(toc:match('## Dependencies: ([^\r\n]+)'), 'MinimapButtonButton', 'the game loads MinimapButtonButton first, per the ' .. suffix .. ' TOC')
  end
end)

test('the changelog, which CurseForge shows and the release notes are cut from, has an entry for the version', function ()
  local version = read('MinimapButtonSearch.toc'):match('## Version: ([^\r\n]+)')
  local pattern = '\n## ' .. version:gsub('%.', '%%.') .. '\r?\n'
  eq(read('CHANGELOG.md'):find(pattern) ~= nil, true, 'a "## ' .. version .. '" heading')
end)

test('the CurseForge packager is told which folder to make, and the license goes with the zip', function ()
  eq(read('.pkgmeta'):find('package-as: MinimapButtonSearch', 1, true) ~= nil, true, 'package-as')
  eq(read('.pkgmeta'):find('manual-changelog', 1, true) ~= nil, true, 'manual-changelog')
  eq(read('.pkgmeta'):find('\nrequired-dependencies:\n  - minimapbuttonbutton\n', 1, true) ~= nil, true, 'CurseForge lists MinimapButtonButton as a required dependency (its slug)')
  eq(read('.pkgmeta'):find('\n  - docs\n', 1, true) ~= nil, true, 'the pictures for the pages are not part of the addon')
  eq(read('LICENSE'):find('MIT License', 1, true) ~= nil, true, 'MIT asks for its notice in every copy')
end)

test('the logo CurseForge asks for is a PNG, square, at least 400 by 400, and left out of the package', function ()
  local png = read('branding/logo.png')
  eq(png:sub(1, 8), '\137PNG\r\n\26\n', 'a PNG')
  local function int (at) return png:byte(at) * 16777216 + png:byte(at + 1) * 65536 + png:byte(at + 2) * 256 + png:byte(at + 3) end
  local width, height = int(17), int(21) -- the IHDR chunk
  eq(width, height, 'square')
  eq(width >= 400, true, 'at least 400 wide, it is ' .. width)
  eq(read('.pkgmeta'):find('\n  - branding\n', 1, true) ~= nil, true, 'the logo is not part of the addon')
end)

say(string.format('%d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
