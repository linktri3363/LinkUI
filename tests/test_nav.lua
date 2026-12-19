-- Controller navigation: python tests/run.py tests/test_nav.lua
dofile('tests/harness.lua')
local ui = require('linkui')
local fails = 0
local function check(cond, what) if not cond then fails = fails + 1; print('FAIL: ' .. what) else print('ok   ' .. what) end end

local pos, clicks = {x = 100, y = 100}, {}
local show_b = true
local win = ui.window{pos = function() return pos end, width = 200, height = 120}
local function btn(id, x, y, opts)
  opts = opts or {}
  opts.on_click = opts.on_click or function() clicks[#clicks + 1] = id end
  return win:add(id, x, y, 40, 20, opts)
end
win:add('title', 0, 0, 200, 20, {color = ui.C.bar, text = 'T'})   -- no click: never focused
btn('a', 10, 30); btn('b', 60, 30, {visible = function() return show_b end}); btn('c', 110, 30)
btn('d', 10, 70); btn('e', 110, 70)
win:open(); win:apply_visibility()

check(win:nav_first() and win:nav_focused() == 'a', 'first: top-left clickable widget (title skipped)')
local ring = win.nav_ring
check(ring and ring[1]._shown and ring[1]._pos[1] == 100 + 10 - ui.NAV_RING, 'gold ring drawn around it')
win:nav_move('right'); check(win:nav_focused() == 'b', 'right -> b')
win:nav_move('right'); check(win:nav_focused() == 'c', 'right -> c')
check(win:nav_move('right') == false and win:nav_focused() == 'c', 'right at the edge: stays')
win:nav_move('down'); check(win:nav_focused() == 'e', 'down -> e (straight below)')
check(win:nav_move('right') == false, 'right from e: nothing in that row')
win:nav_move('left'); check(win:nav_focused() == 'd', 'left -> d')
win:nav_move('up'); check(win:nav_focused() == 'a', 'up -> a')
check(win:nav_press() and clicks[#clicks] == 'a', 'press clicks the focused widget')

-- hidden widget is skipped, and focus on it moves away when it hides
win:nav_move('right'); check(win:nav_focused() == 'b', 'on b')
show_b = false; win:apply_visibility()
check(win:nav_focused() == 'a' or win:nav_focused() == 'c', 'b hidden: ring moved to the nearest shown widget')
win:nav_focus('a'); win:nav_move('right'); check(win:nav_focused() == 'c', 'hidden b is skipped')
show_b = true; win:apply_visibility()

-- the ring follows a dragged window
win:nav_focus('a'); pos.x = 300; win:place()
check(win.nav_ring[1]._pos[1] == 300 + 10 - ui.NAV_RING, 'ring follows the window when it moves')

-- on_nav hook
local hooked
win.o.on_nav = function(dir, w) hooked = dir .. ':' .. w.id; return dir == 'up' end
check(win:nav_move('up') and hooked == 'up:a' and win:nav_focused() == 'a', 'on_nav can take a move')
win.o.on_nav = nil

-- close hides the ring; nil clears it; clear() removes it
win:close(); check(not win.nav_ring[1]._shown, 'close hides the ring')
win:open(); win:apply_visibility(); check(win.nav_ring[1]._shown, 'reopen shows it again')
win:nav_focus(nil); check(win:nav_focused() == nil and win.nav_ring == nil, 'nav_focus(nil) removes it')
check(win:nav_press() == false, 'press with no focus does nothing')
win:nav_focus('title'); check(win:nav_focused() == 'title' and win.nav_ring[1]._shown, 'a widget can be focused by id even without a click')
win:clear(); check(win.nav_ring == nil, 'clear() removes the ring')

print(fails == 0 and 'ALL PASS' or fails .. ' FAILED')
