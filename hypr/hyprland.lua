local display = { laptop = "eDP-1", laptop_when_docked = false, rules = {} }
local display_ok, display_saved = pcall(dofile, os.getenv("HOME") .. "/.config/zenix/display.lua")
if display_ok and type(display_saved) == "table" then
	display = display_saved
end

local internal_prefixes = { "eDP", "LVDS", "DSI" }
local external_prefixes = { "HDMI", "DP", "DVI", "VGA", "USB", "TV", "Composite", "SVIDEO", "Component", "DIN", "DPI" }

local function has_prefix(name, prefixes)
	for _, prefix in ipairs(prefixes) do
		if name == prefix or name:sub(1, #prefix + 1) == prefix .. "-" then
			return true
		end
	end
	return false
end

local function is_internal(name)
	return name == display.laptop or has_prefix(name, internal_prefixes)
end

local function is_external(name)
	return not is_internal(name) and has_prefix(name, external_prefixes)
end

local function connected_outputs()
	local found = {}
	local pipe = io.popen("grep -H . /sys/class/drm/card*-*/status 2>/dev/null")
	if not pipe then
		return found
	end
	for line in pipe:lines() do
		local name, status = line:match("/card%d+%-([^/]+)/status:(%a+)")
		if name and status == "connected" then
			found[#found + 1] = name
		end
	end
	pipe:close()
	return found
end

local function laptop_outputs(connected)
	local names, seen = {}, {}
	for _, name in ipairs(connected) do
		if is_internal(name) and not seen[name] then
			names[#names + 1], seen[name] = name, true
		end
	end
	if not seen[display.laptop] then
		names[#names + 1] = display.laptop
	end
	return names
end

local function is_docked(connected)
	for _, name in ipairs(connected) do
		if is_external(name) then
			return true
		end
	end
	for _, m in ipairs(hl.get_monitors()) do
		if is_external(m.name) then
			return true
		end
	end
	return false
end

local function laptop_on_rule(name)
	for _, rule in ipairs(display.rules or {}) do
		if rule.output == name and not rule.disabled then
			return rule
		end
	end
	return { output = name, mode = "preferred", position = "auto", scale = "auto" }
end

local function enabled_outputs()
	local enabled = {}
	for _, m in ipairs(hl.get_monitors()) do
		enabled[m.name] = true
	end
	return enabled
end

local function apply_layout(only_changes)
	local connected = connected_outputs()
	local want_off = is_docked(connected) and not display.laptop_when_docked
	local enabled = only_changes and enabled_outputs() or nil
	for _, name in ipairs(laptop_outputs(connected)) do
		if want_off then
			if not enabled or enabled[name] then
				hl.monitor({ output = name, disabled = true })
			end
		elseif not enabled or not enabled[name] then
			hl.monitor(laptop_on_rule(name))
		end
	end
end

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

for _, rule in ipairs(display.rules or {}) do
	if not is_internal(rule.output) then
		hl.monitor(rule)
	end
end
apply_layout(false)

local terminal = "ghostty"
local fileManager = "thunar"
local menu = "pkill -x wofi || wofi --show drun"

local function refresh_displays()
	apply_layout(true)
	if #hl.get_monitors() == 0 then
		hl.monitor(laptop_on_rule(display.laptop))
	end
	hl.exec_cmd("zenix display refresh --auto")
end

hl.on("monitor.added", refresh_displays)
hl.on("monitor.removed", refresh_displays)
hl.on("monitor.layout_changed", refresh_displays)
hl.on("config.reloaded", refresh_displays)

-- Hyprland is launched by SDDM, before any shell rc file runs, so it never
-- picks up the ~/.local/bin addition zsh makes -- every zenix-shell and
-- zenix-screenshot exec_cmd bind fails to resolve and dies silently without
-- this.
hl.env("PATH", os.getenv("HOME") .. "/.local/bin:" .. os.getenv("PATH"))

hl.env("HYPRCURSOR_THEME", "macOS-hypr")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "macOS")
hl.env("XCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- GTK3 (and anything else that still honours the env var) gets forced dark
-- here; GTK4/libadwaita and the portal-based apps (Chromium, Electron) read
-- the gsettings color-scheme set below instead. Qt gets its dark palette
-- from qt6ct.conf, installed alongside QT_QPA_PLATFORMTHEME above.
hl.env("GTK_THEME", "catppuccin-mocha-blue-standard+default")

hl.on("hyprland.start", function()
	refresh_displays()
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd('$HOME/.local/bin/zenix notch apply --quiet 2>/dev/null || [ -s "$HOME/.config/waybar/zenix-modules.json" ] || cp "$(dirname "$(readlink -f "$HOME/.config/waybar/config.jsonc")")/modules.json" "$HOME/.config/waybar/zenix-modules.json"; [ -e "$HOME/.config/waybar/zenix-notch.css" ] || : > "$HOME/.config/waybar/zenix-notch.css"; waybar')
	hl.exec_cmd('qs -p "$HOME/.config/zenix/shell"')
	hl.exec_cmd("systemctl --user start hyprpolkitagent")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("hyprsunset")
	hl.exec_cmd("systemctl --user restart zenix-nightlight.service")
	hl.exec_cmd("nm-applet --indicator")
	hl.exec_cmd("blueman-applet")
	hl.exec_cmd("wl-paste --type text --watch cliphist store")
	hl.exec_cmd("wl-paste --type image --watch cliphist store")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme prefer-dark")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme catppuccin-mocha-blue-standard+default")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark")
end)

-- >>> zenix theme <<<
local c = {
	border_active_1 = "rgba(89b4facc)",
	border_active_2 = "rgba(74c7eccc)",
	border_inactive = "rgba(313244ff)",
	group_active = "rgba(b4befecc)",
	group_inactive = "rgba(313244ff)",
	shadow = 0x4011111b,
}
-- >>> end zenix theme <<<

hl.config({
	general = {
		gaps_in = 6,
		gaps_out = { top = 8, right = 8, bottom = 8, left = 8 },
		border_size = 2,
		col = {
			active_border = { colors = { c.border_active_1, c.border_active_2 }, angle = 45 },
			inactive_border = c.border_inactive,
		},
		resize_on_border = true,
		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		rounding = 12,
		rounding_power = 2,
		active_opacity = 1.0,
		inactive_opacity = 0.96,
		shadow = {
			enabled = true,
			range = 25,
			render_power = 3,
			color = c.shadow,
		},
		blur = {
			enabled = true,
			size = 8,
			passes = 3,
			vibrancy = 0.22,
		},
	},

	animations = { enabled = true },

	dwindle = { preserve_split = true },

	group = {
		col = {
			border_active = c.group_active,
			border_inactive = c.group_inactive,
		},
		groupbar = { enabled = false },
	},

	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
	},

	input = {
		kb_layout = "us,hr",
		kb_options = "grp:alt_shift_toggle",
		follow_mouse = 1,
		sensitivity = 0,
		touchpad = { natural_scroll = true, tap_to_click = true },
	},
})

hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })
hl.curve("easy", { type = "spring", mass = 1, stiffness = 238.1191, dampening = 24.21279333 })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, spring = "easy" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, spring = "easy", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn", enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

local mod = "SUPER"

local function toggle_workspace_tabs()
	local monitor = hl.get_active_monitor()
	local workspace = monitor and monitor.active_workspace
	if not workspace then
		return
	end

	local tiled = {}
	for _, window in ipairs(hl.get_workspace_windows(workspace)) do
		if not window.floating then
			tiled[#tiled + 1] = window
		end
	end
	if #tiled == 0 then
		return
	end

	local grouped = false
	for _, window in ipairs(tiled) do
		if window.group then
			grouped = true
			break
		end
	end

	if grouped then
		for i = #tiled, 1, -1 do
			local window = tiled[i]
			if window.group then
				window.group:remove(window)
			end
		end
		return
	end

	local head = tiled[1]
	hl.dispatch(hl.dsp.group.toggle({ window = "address:" .. head.address }))

	local anchored = hl.get_window("address:" .. head.address) or head
	local group = anchored.group
	if not group then
		return
	end

	for i = 2, #tiled do
		group:add(tiled[i])
	end
end

hl.bind(mod .. " + Q", hl.dsp.window.close())
hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mod .. " + E", toggle_workspace_tabs)
hl.bind(mod .. " + Tab", hl.dsp.group.next())
hl.bind(mod .. " + SHIFT + Tab", hl.dsp.group.prev())
hl.bind(mod .. " + Space", hl.dsp.exec_cmd(menu))
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind("CTRL + SHIFT + F5", hl.dsp.exec_cmd("zenix display refresh"))
hl.bind(mod .. " + N", hl.dsp.exec_cmd("zenix nightlight toggle"))

hl.bind(mod .. " + M", hl.dsp.exec_cmd("zenix-shell shell toggle zenix.power"))
hl.bind(mod .. " + D", hl.dsp.exec_cmd("zenix-shell shell toggle zenix.containers"))
hl.bind(mod .. " + B", hl.dsp.exec_cmd("zenix-shell shell toggle zenix.bluetooth"))
hl.bind(mod .. " + W", hl.dsp.exec_cmd("zenix-shell shell toggle zenix.wifi"))
hl.bind(mod .. " + S", hl.dsp.exec_cmd("zenix-shell shell toggle zenix.audio"))
hl.bind(mod .. " + SHIFT + H", hl.dsp.exec_cmd("zenix-shell shell toggle zenix.help"))
hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("zenix-shell notch pin"))

hl.bind(mod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down", hl.dsp.focus({ direction = "down" }))

hl.bind(mod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))

for i = 1, 10 do
	local key = i % 10
	hl.bind(mod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mod .. " + A", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + A", hl.dsp.window.move({ workspace = "special:magic" }))

hl.bind("CTRL + left", hl.dsp.focus({ workspace = "e-1" }))
hl.bind("CTRL + right", hl.dsp.focus({ workspace = "e+1" }))

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

hl.bind(mod .. " + SHIFT + P", hl.dsp.exec_cmd("zenix-screenshot screen"))
hl.bind(mod .. "+ SHIFT + S", hl.dsp.exec_cmd("zenix-screenshot region"))
hl.bind(mod .. " + SHIFT + V", hl.dsp.exec_cmd("cliphist list | wofi --dmenu | cliphist decode | wl-copy"))

hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
	{ locked = true, repeating = true }
)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({
	name = "fix-xwayland-drags",
	match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
	no_focus = true,
})
for _, c in ipairs({ "pavucontrol", "org.pulseaudio.pavucontrol", "blueman-manager", "nm-connection-editor" }) do
	hl.window_rule({ match = { class = c }, float = true })
end

for _, spec in ipairs({
	{ class = "^zenix\\.container-logs$", size = { 1100, 700 } },
	{ class = "^zenix\\.container-shell$", size = { 1000, 620 } },
	{ class = "^zenix\\.lazydocker$", size = { 1280, 800 } },
	{ class = "^zenix\\.btop$", size = { 1280, 800 } },
}) do
	hl.window_rule({ match = { class = spec.class }, float = true })
	hl.window_rule({ match = { class = spec.class }, center = true })
	hl.window_rule({ match = { class = spec.class }, size = spec.size })
end

hl.layer_rule({ match = { namespace = "waybar" }, blur = true, ignore_alpha = 0.1 })
hl.layer_rule({ match = { namespace = "wofi" }, blur = true, ignore_alpha = 0.4 })
hl.layer_rule({ match = { namespace = "^zenix-" }, blur = true, ignore_alpha = 0.4 })
hl.layer_rule({ match = { namespace = "^zenix-notch$" }, blur = false })
