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

## Tests

`pip install lupa`, then from this folder: `python tests/run.py tests/test_linkui.lua`

## License

MIT. By Linktri @ Asura.
