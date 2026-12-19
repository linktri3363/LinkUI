dofile('tests/harness.lua')
-- extents: unknown until "drawn" (DRAWN = true), then 7px per visible char, 16 high
DRAWN = false
local tnew = package.loaded['texts'] and package.loaded['texts'].new
local realtexts = require('texts')
local orig = realtexts.new
realtexts.new = function(s, t)
  local o = orig(s, t)
  function o:extents()
    if not DRAWN then return 0, 0 end
    local plain = self._text:gsub('\\cs%b()', ''):gsub('\\cr', '')
    return #plain * 7, 16
  end
  return o
end
local events = {}
windower = {addon_path = '/tmp/dock/addons/x/', register_event = function(n, f) events[n] = f end}
local ui = require('linkui')
local fails = 0
local function check(cond, what, x) if not cond then fails = fails + 1; print('FAIL: ' .. what .. (x and ('  [' .. tostring(x) .. ']') or '')) else print('ok   ' .. what) end end

check(ui.VERSION == '1.5.0', 'version')
check(ui.BUTTON_W == 46 and ui.BUTTON_H == 20, 'shared button size 46x20')
-- centered label
local pos = {x = 200, y = 300}
local win = ui.window{pos = function() return pos end, width = 46, height = 20, title_h = 20}
win:add('b', 0, 0, 46, 20, {text = ui.GOLD .. 'Trust', center = true})
win:open(); win:apply_visibility()
local b = win:get('b')
local lx, ly = b.label:pos()
-- estimate: 5 chars * 10 * 0.75 = 37.5 wide, 16 high -> x = 200 + round(4.25) = 204, y = 300 + round(2) = 302
check(lx == 204 and ly == 302, 'estimated center before drawn', lx .. ',' .. ly)
check(b.measured == false, 'marked unmeasured')
DRAWN = true
events.prerender()
lx, ly = b.label:pos()
-- measured: 35 wide -> x = 200 + round(5.5) = 206; 16 high -> y = 302
check(lx == 206 and ly == 302, 'measured center after drawn', lx .. ',' .. ly)
check(b.measured == true, 'marked measured')
local px = lx; pos.x = 300; win:place(); lx = b.label:pos()
check(lx == 306, 'stays centered when moved', lx)
-- two-letter label
win:clear(); win:add('b', 0, 0, 46, 20, {text = ui.GOLD .. 'DI', center = true}); win:place()
check(select(1, win:get('b').label:pos()) == 300 + 16, 'DI centered', select(1, win:get('b').label:pos()))
win:set_text('b', 'EB2'); check(select(1, win:get('b').label:pos()) == 300 + 13, 'set_text recenters', select(1, win:get('b').label:pos()))
-- uncentered labels unchanged
win:clear(); win:add('t', 10, 0, 100, 20, {text = 'Title', text_dy = 2}); win:place()
local tx, ty = win:get('t').label:pos()
check(tx == 314 and ty == 302, 'normal labels still left + text_dy', tx .. ',' .. ty)

-- dock
os.remove('/tmp/dock/addons/linkui_buttons.txt')
check(#ui.dock.read() == 0, 'no file: empty')
ui.dock.set('Hub', 110, 740, 46, 20)
ui.dock.set('EB2', 160, 740, 46, 20)
local l = ui.dock.read()
check(#l == 2 and l[1].name == 'Hub' and l[2].x == 160, 'file round trip')
ui.dock.set('EB2', 170, 740, 46, 20); l = ui.dock.read()
check(#l == 2 and l[2].x == 170, 'update in place')
ui.dock.set('EB2'); l = ui.dock.read()
check(#l == 1 and l[1].name == 'Hub', 'remove')
ui.dock.set('EB2', 160, 740, 46, 20)
-- snapping SB near EB2's right side
local x, y = ui.dock.snap('SB', 214, 746, 46, 20)
check(x == 210 and y == 740, 'snaps right of EB2, tops lined up', x .. ',' .. y)
x, y = ui.dock.snap('SB', 58, 735, 46, 20)
check(x == 60 and y == 740, 'snaps left of Hub', x .. ',' .. y)
x, y = ui.dock.snap('SB', 115, 768, 46, 20)
check(x == 110 and y == 764, 'snaps below Hub, lefts lined up', x .. ',' .. y)
x, y = ui.dock.snap('SB', 163, 709, 46, 20)
check(x == 160 and y == 716, 'snaps above EB2', x .. ',' .. y)
x, y = ui.dock.snap('SB', 400, 500, 46, 20)
check(x == 400 and y == 500, 'far away: stays put', x .. ',' .. y)
x, y = ui.dock.snap('SB', 230, 746, 46, 20)
check(x == 230 and y == 746, 'just out of range (20px): stays put', x .. ',' .. y)
-- own entry: EB2 dropped near its old spot only snaps to Hub
x, y = ui.dock.snap('EB2', 158, 742, 46, 20)
check(x == 160 and y == 740, 'own old spot ignored; snaps right of Hub', x .. ',' .. y)
-- picks the nearest of several
ui.dock.set('Trust', 210, 740, 46, 20)
x, y = ui.dock.snap('DI', 262, 743, 46, 20)
check(x == 260 and y == 740, 'nearest: right of Trust', x .. ',' .. y)
-- file is readable text
local f = io.open('/tmp/dock/addons/linkui_buttons.txt'); local txt = f:read('*a'); f:close()
check(txt:find('^%-%- LinkUI button dock') and txt:find('\nTrust 210 740 46 20\n'), 'file format')

-- launcher (One-Touch Button)
do
  windower.ffxi = {get_info = function() return {logged_in = LOGGED ~= false} end}
  windower.get_windower_settings = function() return {ui_y_res = 1080} end
  os.remove('/tmp/dock/addons/linkui_buttons.txt')
  local S = {show = true}
  local clicks, saves = 0, 0
  local otb = ui.launcher{name = 'Forge', label = 'Forge', default_x = 510,
    pos = function() return S.button end, set_pos = function(p) S.button = p end,
    enabled = function() return S.show end, on_click = function() clicks = clicks + 1 end,
    save = function() saves = saves + 1 end}
  otb:refresh()
  check(otb:is_shown(), 'launcher shown when enabled and logged in')
  check(S.button.x == 510 and S.button.y == 740, 'starts at default_x, 340 up', S.button.x .. ',' .. S.button.y)
  local b = otb.win:get('b')
  check(b.w == 46 and b.h == 20 and b.center and b.box._shown and b.label._shown, '46x20, centered, drawn')
  check(b.label._text == ui.GOLD .. 'Forge', 'gold label')
  local function dock() local f = io.open('/tmp/dock/addons/linkui_buttons.txt'); if not f then return '' end; local t = f:read('*a'); f:close(); return t end
  check(dock():find('\nForge 510 740 46 20\n'), 'in the dock')
  -- hover
  otb:mouse(0, 520, 750); check(otb.hover and b.box._color[1] == ui.C.hover[2], 'hover highlight')
  otb:mouse(0, 5, 5); check(not otb.hover and b.box._color[1] == ui.C.bar[2], 'hover off')
  -- click
  check(otb:mouse(1, 520, 750) == true and otb:mouse(2, 520, 750) == true, 'click swallowed')
  check(clicks == 1 and S.button.x == 510, 'click runs on_click, button stays')
  -- outside clicks pass through
  check(otb:mouse(1, 5, 5) == false and otb:mouse(2, 5, 5) == false, 'clicks elsewhere pass through')
  -- drag + snap next to another button
  ui.dock.set('Macro', 360, 600, 46, 20)
  otb:mouse(1, 520, 750); otb:mouse(0, 420 + 5, 605); otb:mouse(2, 420 + 5, 605)
  check(S.button.x == 410 and S.button.y == 600 and clicks == 1, 'drag drops beside Macro (snapped)', S.button.x .. ',' .. S.button.y)
  check(saves >= 1 and dock():find('\nForge 410 600 46 20\n'), 'saved and dock updated')
  -- disable
  S.show = false; otb:refresh()
  check(not otb:is_shown() and not b.box._shown and not dock():find('\nForge '), 'disabled: hidden and out of the dock')
  S.show = true; otb:refresh(); check(otb:is_shown() and dock():find('\nForge 410 600'), 'enabled again')
  -- reset
  otb:reset(); check(S.button.x == 410 and S.button.y == 600 and dock():find('\nForge 410 600'), 'reset: end of the button row (after Macro)', S.button.x .. ',' .. S.button.y)
  -- logged out
  LOGGED = false; otb:refresh(); check(not otb:is_shown(), 'hidden when logged out'); LOGGED = true
  otb:refresh()
  -- logout / unload events
  events.logout(); check(not otb:is_shown() and not dock():find('\nForge '), 'logout hides it')
  otb:refresh(); events.unload(); check(not dock():find('\nForge '), 'unload leaves the dock')
  -- old -9999 sentinel position means "use default"
  S.button = {x = -9999, y = -9999}; otb:refresh(); otb:hide(); otb:refresh()
  check(S.button.x == 410 and S.button.y == 600, 'sentinel position -> end of the row', S.button.x .. ',' .. S.button.y)
end

-- launcher right-click
do
  local S, lefts, rights = {}, 0, 0
  local o2 = ui.launcher{name = 'SM', label = 'SM', default_x = 560, pos = function() return S.b end, set_pos = function(p) S.b = p end,
    on_click = function() lefts = lefts + 1 end, on_right = function() rights = rights + 1 end}
  o2:refresh()
  local ox, oy = o2.win:origin()
  check(o2:mouse(4, ox + 5, oy + 5) == true and o2:mouse(5, ox + 5, oy + 5) == true, 'right-click swallowed')
  check(rights == 1 and lefts == 0, 'right-click runs on_right only')
  local o3 = ui.launcher{name = 'X3', label = 'X3', default_x = 900, pos = function() return S.c end, set_pos = function(p) S.c = p end}
  o3:refresh()
  local tx, ty = o3.win:origin()
  check(o3:mouse(4, tx + 5, ty + 5) == true, 'no on_right: right-click on the button is still swallowed (no error)')
  o2:hide(); o3:hide()
end

-- new buttons join the end of the row you actually use (your layout: row moved to y 935)
do
  os.remove('/tmp/dock/addons/linkui_buttons.txt')
  windower.get_windower_settings = function() return {ui_x_res = 1920, ui_y_res = 1107} end
  for _, b in ipairs({{'Trust', 1283}, {'DI', 1233}, {'EB2', 1133}, {'SB', 1183}, {'Hub', 1083}}) do ui.dock.set(b[1], b[2], 935, 46, 20) end
  local S = {sm = {x = 560, y = 767}, warp = {x = 610, y = 767}}   -- untouched defaults, saved
  local sm = ui.launcher{name = 'SM', label = 'SM', default_x = 560, pos = function() return S.sm end, set_pos = function(p) S.sm = p end}
  local wp = ui.launcher{name = 'Warp', label = 'Warp', default_x = 610, pos = function() return S.warp end, set_pos = function(p) S.warp = p end}
  sm:refresh(); wp:refresh()
  check(S.sm.x == 1333 and S.sm.y == 935, 'SM moves from its untouched default to the end of your row', S.sm.x .. ',' .. S.sm.y)
  check(S.warp.x == 1383 and S.warp.y == 935, 'Warp lands right after it', S.warp.x .. ',' .. S.warp.y)
  local sx = select(1, sm.win:origin()); check(sx == 1333, 'drawn there')
  -- once placed it stays put, even after a reload
  sm:hide(); sm:refresh(); check(S.sm.x == 1333, 'placed once; stays')
  -- a button you moved yourself is never moved
  local S2 = {b = {x = 700, y = 300}}
  local mine = ui.launcher{name = 'Mine', label = 'Mine', default_x = 660, pos = function() return S2.b end, set_pos = function(p) S2.b = p end}
  mine:refresh(); check(S2.b.x == 700 and S2.b.y == 300, 'your own spot is kept')
  -- a button you drag back onto its default spot stays there
  S2.b = {x = 660, y = 767, placed = true}; mine:hide(); mine:refresh()
  check(S2.b.x == 660 and S2.b.y == 767, 'default spot kept once you chose it')
  -- full row wraps below
  local S3 = {}
  ui.dock.set('Far', 1870, 935, 46, 20); for i = 1, 4 do ui.dock.set('F' .. i, 1870 - i * 50, 935, 46, 20) end
  local w3 = ui.launcher{name = 'New', label = 'New', default_x = 900, pos = function() return S3.b end, set_pos = function(p) S3.b = p end}
  w3:refresh(); check(S3.b.y == 959 and S3.b.x == 1083, 'row full: starts a new row underneath', S3.b.x .. ',' .. S3.b.y)
  -- no other buttons: plain default
  os.remove('/tmp/dock/addons/linkui_buttons.txt')
  local S4 = {}
  local w4 = ui.launcher{name = 'Solo', label = 'Solo', default_x = 360, pos = function() return S4.b end, set_pos = function(p) S4.b = p end}
  w4:refresh(); check(S4.b.x == 360 and S4.b.y == 767, 'alone: the default spot', S4.b.x .. ',' .. S4.b.y)
  for _, l in ipairs({sm, wp, mine, w3, w4}) do l:hide() end
end
print(fails == 0 and 'ALL PASS' or (fails .. ' FAILED'))
