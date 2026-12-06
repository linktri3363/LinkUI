dofile('tests/harness.lua')
local ui = require('linkui')
local fails = 0
local function check(cond, what) if not cond then fails = fails + 1; print('FAIL: ' .. what) else print('ok   ' .. what) end end

-- text helpers
check(ui.short('Abcdefgh', 5) == 'Abcd~', 'short')
check(ui.pad('ab', 4) == 'ab  ', 'pad')
check(ui.visible_len(ui.GOLD .. 'abc\\cr') == 3, 'visible_len ignores color codes')
local w = ui.wrap(ui.GOLD .. 'one two three four', 9, 5)
check(w == ui.GOLD .. 'one two\n' .. ui.GOLD .. 'three\n' .. ui.GOLD .. 'four', 'wrap keeps color on new lines')
check(ui.wrap('a b c d e f', 1, 2) == 'a\nb~', 'wrap cuts to max lines')
local ks = ui.keyset_decode(ui.keyset_encode({b = true, a = true}))
check(ks.a and ks.b, 'keyset round trip')
check(ui.keyset_encode({}) == 'none' and next(ui.keyset_decode('none')) == nil, 'empty keyset is "none"')
check(ui.palette({go = {1, 2, 3, 4}, extra = {5, 6, 7, 8}}).extra[1] == 5 and ui.palette().hover ~= nil, 'palette')

-- window
local pos, saved, renders, clicked, righted, wheeled = {x = 100, y = 50}, 0, 0, 0, 0, 0
local show_help = true
local win = ui.window{
  pos = function() return pos end, save = function() saved = saved + 1 end,
  width = 300, height = function() return show_help and 200 or 150 end,
  font = function() return 'Consolas', 10 end,
  render = function() renders = renders + 1 end,
  on_wheel = function(x, y, d) wheeled = wheeled + d; return true end,
}
local title = win:add('title', 0, 0, 300, 22, {color = ui.C.bar, text = 'T'})
local btn = win:add('btn', 10, 30, 50, 20, {text = 'Go', on_click = function() clicked = clicked + 1 end,
  on_right = function() righted = righted + 1 end})
local help = win:add('help', 0, 160, 300, 40, {visible = function() return show_help end, text = 'help'})
local bar = win:add('bar', 290, 30, 6, 100, {label = false})
check(bar.label == nil, 'label = false makes no text')
check(btn.box._pos[1] == 110 and btn.label._pos[1] == 114 and btn.label._pos[2] == 83, 'widget placed at window origin + offsets')

check(win:mouse(1, 120, 40) == false, 'closed window ignores mouse')
win:open(); win:apply_visibility()
check(btn.box._shown and help.box._shown, 'open shows widgets')

-- hover
win:mouse(0, 115, 85)
check(win.hovered == 'btn' and renders == 1, 'hover sets hovered and redraws')
win:mouse(0, 116, 86)
check(renders == 1, 'no redraw when hover is unchanged')
check(win:hover_color(btn, ui.C.slot) == ui.C.hover and win:hover_color(title, ui.C.bar) == ui.C.bar, 'hover_color')

-- click
check(win:mouse(1, 115, 85) == true, 'left down inside is swallowed')
win:mouse(2, 115, 85)
check(clicked == 1, 'click fires on_click')
win:mouse(4, 115, 85); win:mouse(5, 115, 85)
check(righted == 1, 'right click fires on_right')
check(win:mouse(1, 900, 900) == false, 'click outside is not swallowed')

-- drag by the title bar
win:mouse(1, 150, 60)
win:mouse(0, 170, 90)
check(pos.x == 120 and pos.y == 80, 'drag moves the window position')
check(btn.box._pos[1] == 130 and btn.box._pos[2] == 110, 'drag moves the widgets')
win:mouse(2, 170, 90)
check(saved == 1 and win.drag == nil, 'drag end saves')
check(clicked == 1, 'drag end does not click')

-- dragging from a button does not drag
win:add('tbtn', 270, 2, 22, 18, {text = 'X', on_click = function() clicked = clicked + 10 end})
win:mouse(1, 120 + 280, 80 + 10); win:mouse(2, 120 + 280, 80 + 10)
check(clicked == 11 and saved == 1, 'button in the title bar clicks instead of dragging')

-- wheel
check(win:mouse(10, 130, 120, 1) == true and wheeled == 1, 'wheel goes to on_wheel')

-- height follows help visibility
show_help = false; win:apply_visibility()
check(not help.box._shown and btn.box._shown, 'visible function hides help')
check(win:inside(130, 80 + 180) == false, 'height shrinks without help')

-- close / clear
win:close()
check(not btn.box._shown and not win:is_open(), 'close hides everything')
win:clear()
check(btn.box._destroyed and win:get('btn') == nil, 'clear destroys widgets')

-- scroller
local rows, tab = 50, 'A'
local sc = ui.scroller{count = function() return rows end, visible = 10, step = 3, key = function() return tab end}
check(sc:max() == 40, 'scroller max')
sc:wheel(-1); sc:wheel(-1)
check(sc:get() == 6, 'wheel down scrolls by step')
tab = 'B'; check(sc:get() == 0, 'separate position per key')
tab = 'A'; sc:set(999); check(sc:get() == 40, 'set clamps')
local ty, th = sc:thumb(100)
check(th == 20 and ty == 80, 'thumb at bottom')
rows = 5; check(sc:get() == 0 and select(2, sc:thumb(100)) == 100, 'short list: no scrolling, full thumb')

-- text input
local entered, changes = nil, 0
local input = ui.text_input{max = 5, on_enter = function(t) entered = t end, on_change = function() changes = changes + 1 end}
check(input:key(30, true) == false, 'inactive input ignores keys')
input:start('')
input:key(42, true); input:key(30, true); input:key(42, false); input:key(48, true); input:key(57, true)
check(input.text == 'Ab ', 'typing with shift')
input:key(14, true); check(input.text == 'Ab', 'backspace')
for _ = 1, 9 do input:key(30, true) end
check(#input.text == 5, 'max length')
input:key(28, true)
check(entered == 'Abaaa' and not input:active(), 'enter finishes')
input:start('x'); input:key(1, true)
check(not input:active() and entered == 'Abaaa', 'esc cancels')

-- opacity
local op = ui.window{pos = {x = 0, y = 0}, width = 10, height = 10, opacity = function() return 0.5 end}
local ow = op:add('a', 0, 0, 10, 10, {color = {200, 1, 2, 3}, kind = 'k'})
op:set_color(ow, {100, 1, 2, 3})
check(ow.box._alpha == 50 and ow.kind == 'k', 'opacity scales box alpha; kind kept')
local in2 = ui.text_input{}
in2:start(''); in2:key(41, true); in2:key(79, true)
check(in2.text == '`1', 'backtick and number pad keys')

-- redraw_on_hover filter
local rd = 0
local hw = ui.window{pos = {x = 0, y = 0}, width = 100, height = 100, render = function() rd = rd + 1 end,
  redraw_on_hover = function(new, old) return (new or old) == 'job1' end}
hw:add('job1', 0, 0, 10, 10, {on_click = function() end}); hw:add('other', 20, 0, 10, 10, {on_click = function() end})
hw:open(); hw:mouse(0, 25, 5); hw:mouse(0, 5, 5); hw:mouse(0, 50, 50)
check(rd == 2 and hw.hovered == nil, 'redraw_on_hover skips redraws it does not need')

print(fails == 0 and 'ALL PASS' or (fails .. ' FAILED'))
