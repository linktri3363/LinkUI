# LinkUI

A small window toolkit for Windower 4 addons. MacroBuilder, bluGuide, AutoControl and Forge all use it,
so their windows look and work the same way:

- a title bar you drag to move the window (the new spot is saved)
- buttons and boxes that light up under the mouse
- left-click and right-click actions
- mouse-wheel scrolling, with a scroll bar
- a help panel you can turn on and off
- typing into a box (for names)
- text helpers: word wrap that keeps colors, cut-to-fit, padding

## How addons use it

Each addon carries its own copy of `linkui.lua` in its folder. Players never install LinkUI on its own.
When this master copy changes, copy the new file into each addon. The version number is at the top
of the file, so you can tell which copy an addon has.

```lua
local ui = require('linkui')

local win = ui.window{
	pos = function() return settings.pos end,          -- a table with x and y; dragging moves it
	save = function() settings:save() end,             -- called after a drag
	width = 400,
	height = function() return 300 end,                -- a number, or a function if it changes
	font = function() return settings.font, settings.font_size end,
	render = render,                                   -- your draw function
	on_wheel = function(x, y, delta) ... return true end,
}

win:add('title', 0, 0, 400, 22, {color = ui.C.bar, text = 'My Addon'})
win:add('close', 374, 2, 22, 18, {text = 'X', text_dy = 1, on_click = function() win:close() end})

windower.register_event('mouse', function(kind, x, y, delta, blocked)
	if blocked then return end
	return win:mouse(kind, x, y, delta)
end)
```

In your render function, set texts and colors, then call `win:apply_visibility()`.

| Part | What it does |
|---|---|
| `ui.window{...}` | A window. `win:add`, `win:add_text`, `win:get(id)`, `win:open()`, `win:close()`, `win:place()`, `win:clear()`, `win:mouse(...)`, `win.hovered` |
| `ui.scroller{...}` | Keeps a scroll position (one per tab if you give it a `key`) and sizes the scroll bar thumb |
| `ui.text_input{...}` | Typing into a box: Enter finishes, Esc cancels, Backspace deletes |
| `ui.palette{...}` | The shared colors plus your own |
| `ui.wrap`, `ui.short`, `ui.pad`, `ui.chars` | Text fitting |
| `ui.keyset_encode/decode` | Save a set of names (like closed groups) in Windower settings |
| `win:add(..., {center = true})` | Center the label in its box, both ways (measured once Windower has drawn it) |
| `ui.BUTTON_W`, `ui.BUTTON_H` | The size every launcher button uses (46 x 20) |
| `ui.dock.set / snap / read` | Launcher buttons from different addons snap together (see below) |
| `win:nav_focus / nav_move / nav_press / nav_first` | Controller navigation: a gold ring, moved with arrows, pressed with Enter (see below) |
| `ui.launcher{...}` | A ready-made One-Touch Button: click, drag, hover, snapping, shown only in game (see below) |

## Launcher buttons

Hub, EB2, SB, Trust and DI each have a small button. To keep them matching: make it
`ui.BUTTON_W` x `ui.BUTTON_H`, Consolas 10, `ui.C.bar` (hover `ui.C.hover`), gold text, `center = true`.

So they can snap together, tell the dock where yours is, and ask it where to drop it after a drag:

```lua
ui.dock.set('Hub', p.x, p.y, ui.BUTTON_W, ui.BUTTON_H)            -- after building or moving it
p.x, p.y = ui.dock.snap('Hub', p.x, p.y, ui.BUTTON_W, ui.BUTTON_H) -- when a drag ends
ui.dock.set('Hub')                                                 -- hidden, logout, unload
```

The easy way is `ui.launcher`, which does all of that for you:

```lua
local otb = ui.launcher{
	name = 'Forge', label = 'Forge', default_x = 510,
	pos = function() return settings.ui.button end, set_pos = function(p) settings.ui.button = p end,
	enabled = function() return settings.ui.show_button ~= false end,
	on_click = function() UI.toggle() end, save = function() settings:save() end,
}
otb:refresh()                                             -- on load/login and when the setting changes
if otb:mouse(kind, x, y, delta) then return true end      -- first in your mouse event
```

A new button starts at the end of the row your other buttons are in (wherever you moved them), or at its default spot if it is the first. A button dropped within 12 pixels of another's side snaps beside it (tops lined up, 4 pixels apart),
or above/below it (left edges lined up). Positions are shared through `addons/linkui_buttons.txt`.
Default row, bottom-left above the compass: Hub x 110, EB2 160, SB 210, Trust 260, DI 310, Macro 360, BLU 410, Auto 460, Forge 510, SM 560, Warp 610.

## Controller navigation

A gold ring shows which widget is focused. LinkUI doesn't read keys on its own: one addon (the Hub)
owns the controller and calls these, so a press never clicks in two addons at once.

```lua
win:nav_first()          -- ring on the top-left clickable widget
win:nav_move('down')     -- 'up' / 'down' / 'left' / 'right': nearest clickable widget that way
win:nav_press()          -- click it (its on_click)
win:nav_focus('close')   -- ring on a widget by id (nil removes the ring)
win:nav_focused()        -- the focused id
```

- Only widgets with `on_click` that are shown can be reached by moving. Left/right stays in the same row.
- If the focused widget gets hidden, the ring moves to the nearest shown one. It follows the window when you drag it.
- Window option `on_nav = function(dir, wdg) ... return true end` runs before a move: use it to scroll a list
  when the ring reaches its top or bottom row.

## Tests

`pip install lupa`, then from this folder: `python tests/run.py tests/test_linkui.lua` and `python tests/run.py tests/test_buttons.lua` and `python tests/run.py tests/test_nav.lua`

## License

MIT. By Linktri @ Asura.
