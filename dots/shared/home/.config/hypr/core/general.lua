hl.config({
	general = {
		gaps_in = gaps_in,
		gaps_out = gaps_out,
		float_gaps = gaps_out,
		gaps_workspaces = gaps_in,
		border_size = borders,
		layout = layout,
		resize_on_border = true,
		no_focus_fallback = true,
		allow_tearing = allow_tearing,
		["col.active_border"] = outline,
		["col.inactive_border"] = outline,
		["col.nogroup_border"] = secondary_container,
		["col.nogroup_border_active"] = secondary_container,
	},

	-- Mirror niri's appearance.kdl: center-focused-column "never",
	-- default-column-width 0.5 and the same four preset widths.
	scrolling = {
		fullscreen_on_one_column = false,
		follow_focus = true,
		follow_min_visible = 0,
		focus_fit_method = 1,
		explicit_column_widths = "0.33333, 0.5, 0.66667, 1.0",
		column_width = 0.5,
		direction = "right",
	},

	dwindle = {
		preserve_split = true,
		smart_split = false,
		smart_resizing = true,
		precise_mouse_move = false,
	},

	master = {
		mfact = 0.6,
		slave_count_for_center_master = 7,
		orientation = "left",
	},

	gestures = {
		workspace_swipe_distance = 700,
		workspace_swipe_cancel_ratio = 0.7,
		workspace_swipe_min_speed_to_force = 10,
		workspace_swipe_direction_lock = true,
		workspace_swipe_direction_lock_threshold = 10,
		workspace_swipe_create_new = true,
		gesture = {
			"3, " .. direction .. ", workspace",
			"4, vertical, dispatcher, scrolloverview:overview, toggle",
		},
		-- niri does not warp the pointer when a swipe lands on a column.
		scrolling = {
			move_snap_cursor = false,
		},
	},

	group = {
		auto_group = true,
		drag_into_group = true,

		groupbar = {
			enabled = true,
			font_size = 16,
			font_weight_active = 600,
			rounding = 8,
			indicator_height = 30,
			keep_upper_gap = true,
			stacked = false,
			render_titles = false,
			round_only_edges = true,
			blur = blur,
			["col.active"] = secondary_fixed_dim,
			["col.inactive"] = surface_dim,
			["text_color"] = on_secondary_fixed_variant,
		},
	},

	decoration = {
		rounding = rounding,
		rounding_power = rounding_power,
		border_part_of_window = true,
		dim_around = 0.45,

		wobble = {
			enabled = compiz,
		},

		shadow = {
			enabled = shadows,
			range = shadows_range,
			color = shadow,
		},

		blur = {
			enabled = blur,
			variant = "kawase",
			size = blur_size,
			passes = blur_passes,
			xray = xray,
			proportional = false,
			noise = noise / 100,
			ignore_opacity = ignore_opacity,
			new_optimizations = new_optimizations,
		},
	},

	input = {
		kb_layout = "us,eg",
		kb_options = "grp:caps_toggle",
		numlock_by_default = true,
		repeat_delay = 250,
		repeat_rate = 35,
		follow_mouse = 1,
		sensitivity = 0.105,
		force_no_accel = false,

		touchpad = {
			natural_scroll = true,
			disable_while_typing = true,
			clickfinger_behavior = true,
			scroll_factor = 0.5,
		},
	},

	render = {
		async_commit = true,
		use_shader_blur_blend = false,
		new_render_scheduling = false,
		direct_scanout = 1,
		fp16_sdr_tf = 0,
		expand_undersized_textures = false,
		ctm_animation = false,
		cm_enabled = false,
		cm_auto_hdr = false,
	},

	misc = {
		vrr = 1,
		font_family = font_main,
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		render_unfocused_fps = 4,
		mouse_move_enables_dpms = true,
		key_press_enables_dpms = true,
		animate_manual_resizes = false,
		animate_mouse_windowdragging = false,
		enable_swallow = false,
		swallow_regex = "(foot|kitty|allacritty|Alacritty)",
		allow_session_lock_restore = true,
		initial_workspace_tracking = false,
		focus_on_activate = false,
		disable_watchdog_warning = true,
	},

	binds = {
		scroll_event_delay = 0,
		hide_special_on_workspace_change = true,
	},

	cursor = {
		min_refresh_rate = 30,
		zoom_factor = 1,
		zoom_rigid = true,
		sync_gsettings_theme = true,
		no_hardware_cursors = false,
		inactive_timeout = 3.00,
		use_cpu_buffer = 0,
	},

	ecosystem = {
		no_update_news = true,
		no_donation_nag = true,
		enforce_permissions = false,
	},

	debug = {
		overlay = debug_overlay,
	},
})

-- niri: three-finger horizontal swipe scrolls the tiling view.
hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "scroll_move",
})

hl.on("hyprland.start", function()
	hl.exec_cmd(shell_path .. "/scripts/bash/start_apps.sh")
end)
