package vn

import v2 "../"

//
// QUICK MENU - Floating buttons for save/load/auto/skip
//

Quick_Menu_Button :: enum {
    Save,
    Load,
    Auto,
    Skip,
    Log,
    Config,
    Hide,
}

Quick_Menu_State :: struct {
    auto_enabled:   bool,
    skip_enabled:   bool,
    visible:        bool,
}

Quick_Menu_Config :: struct {
    buttons:        []Quick_Menu_Button,
    position:       v2.Align,   // .Start = left, .End = right
    vertical:       bool,
    button_size:    f32,
    gap:            f32,
    opacity:        f32,
    style:          Maybe(v2.Style),
}

Quick_Menu_Result :: struct {
    clicked:        Quick_Menu_Button,
    was_clicked:    bool,
}

quick_menu_config_default :: proc() -> Quick_Menu_Config {
    return Quick_Menu_Config{
        buttons = nil,  // Use default set
        position = .End,
        vertical = false,
        button_size = 32,
        gap = 4,
        opacity = 0.8,
        style = nil,
    }
}

DEFAULT_QUICK_BUTTONS :: []Quick_Menu_Button{.Save, .Load, .Auto, .Skip, .Log, .Config}

quick_menu :: proc(
    ctx: ^v2.UI_Context,
    bounds: v2.Rect,
    state: ^Quick_Menu_State,
    config: Quick_Menu_Config = {},
) -> Quick_Menu_Result {
    cfg := config
    if cfg.button_size <= 0 do cfg.button_size = 32
    if cfg.gap <= 0 do cfg.gap = 4
    if cfg.opacity <= 0 do cfg.opacity = 0.8
    
    buttons := cfg.buttons
    if buttons == nil {
        buttons = DEFAULT_QUICK_BUTTONS
    }
    
    style := cfg.style.? or_else ctx.theme.button
    result := Quick_Menu_Result{}
    
    if !state.visible do return result
    
    btn_count := len(buttons)
    if btn_count == 0 do return result
    
    // Calculate menu rect
    menu_w, menu_h: f32
    if cfg.vertical {
        menu_w = cfg.button_size
        menu_h = f32(btn_count) * cfg.button_size + f32(btn_count - 1) * cfg.gap
    } else {
        menu_w = f32(btn_count) * cfg.button_size + f32(btn_count - 1) * cfg.gap
        menu_h = cfg.button_size
    }
    
    menu_x := bounds.x + (bounds.w - menu_w) / 2
    if cfg.position == .Start {
        menu_x = bounds.x + 8
    } else if cfg.position == .End {
        menu_x = bounds.x + bounds.w - menu_w - 8
    }
    
    menu_y := bounds.y + bounds.h - menu_h - 8
    
    // Draw buttons
    x, y := menu_x, menu_y
    
    for i := 0; i < btn_count; i += 1 {
        btn := buttons[i]
        btn_rect := v2.Rect{x, y, cfg.button_size, cfg.button_size}
        
        hovered := v2.rect_contains(btn_rect, ctx.input.mouse_pos)
        
        // Active state for auto/skip
        is_active := false
        if btn == .Auto do is_active = state.auto_enabled
        if btn == .Skip do is_active = state.skip_enabled
        
        // Button background
        bg_color := style.bg_color
        bg_color.a = cfg.opacity
        if is_active {
            bg_color = ctx.theme.colors.accent
        } else if hovered {
            bg_color = v2.color_scale(bg_color, 1.2)
        }
        
        v2.push_rounded_rect(ctx, btn_rect, 4, bg_color)
        
        // Button label
        label := button_label(btn)
        label_color := is_active ? ctx.theme.colors.accent_fg : style.fg_color
        v2.push_text(ctx, btn_rect, label, style.font_id, style.font_size * 0.7, label_color, {.Center, .Center})
        
        // Click
        if hovered && ctx.input.mouse_pressed {
            result.clicked = btn
            result.was_clicked = true
            
            // Toggle auto/skip
            if btn == .Auto do state.auto_enabled = !state.auto_enabled
            if btn == .Skip do state.skip_enabled = !state.skip_enabled
        }
        
        if cfg.vertical {
            y += cfg.button_size + cfg.gap
        } else {
            x += cfg.button_size + cfg.gap
        }
    }
    
    return result
}

button_label :: proc(btn: Quick_Menu_Button) -> string {
    switch btn {
    case .Save:   return "💾"
    case .Load:   return "📂"
    case .Auto:   return "▶"
    case .Skip:   return "⏩"
    case .Log:    return "📜"
    case .Config: return "⚙"
    case .Hide:   return "👁"
    }
    return "?"
}

//
// CONFIRMATION DIALOG
//

Confirm_Config :: struct {
    title:          string,
    message:        string,
    confirm_text:   string,
    cancel_text:    string,
    destructive:    bool,   // Red confirm button
    style:          Maybe(v2.Style),
}

Confirm_Result :: enum {
    None,
    Confirmed,
    Cancelled,
}

confirm_dialog :: proc(
    ctx: ^v2.UI_Context,
    bounds: v2.Rect,
    config: Confirm_Config,
) -> Confirm_Result {
    confirm_text := config.confirm_text != "" ? config.confirm_text : "Confirm"
    cancel_text := config.cancel_text != "" ? config.cancel_text : "Cancel"
    
    style := config.style.? or_else ctx.theme.panel
    
    result := Confirm_Result.None
    
    // Overlay
    v2.push_rect(ctx, bounds, ctx.theme.colors.overlay)
    v2.ui_input_scope_push(ctx, bounds)
    
    // Dialog
    dialog_w: f32 = 360
    dialog_h: f32 = 180
    dialog_rect := v2.Rect{
        bounds.x + (bounds.w - dialog_w) / 2,
        bounds.y + (bounds.h - dialog_h) / 2,
        dialog_w,
        dialog_h,
    }
    
    // Shadow
    shadow_rect := v2.Rect{dialog_rect.x + 4, dialog_rect.y + 4, dialog_rect.w, dialog_rect.h}
    v2.push_rounded_rect(ctx, shadow_rect, style.corner_radius, v2.color_rgba8(0, 0, 0, 100))
    
    // Background
    v2.push_rounded_rect(ctx, dialog_rect, style.corner_radius, style.bg_color)
    
    padding: f32 = 24
    
    // Title
    if config.title != "" {
        title_rect := v2.Rect{dialog_rect.x + padding, dialog_rect.y + padding, dialog_rect.w - padding * 2, 28}
        v2.push_text(ctx, title_rect, config.title, style.font_id, ctx.theme.font_size_lg, style.fg_color, {.Center, .Start})
    }
    
    // Message
    if config.message != "" {
        msg_rect := v2.Rect{
            dialog_rect.x + padding,
            dialog_rect.y + padding + 40,
            dialog_rect.w - padding * 2,
            dialog_rect.h - padding * 2 - 80,
        }
        v2.push_text(ctx, msg_rect, config.message, style.font_id, style.font_size, ctx.theme.colors.fg_secondary, {.Center, .Center})
    }
    
    // Buttons
    btn_w: f32 = 100
    btn_h: f32 = 36
    btn_gap: f32 = 12
    btn_y := dialog_rect.y + dialog_rect.h - padding - btn_h
    
    // Cancel button
    cancel_rect := v2.Rect{
        dialog_rect.x + (dialog_rect.w - btn_w * 2 - btn_gap) / 2,
        btn_y,
        btn_w,
        btn_h,
    }
    
    cancel_hovered := v2.rect_contains(cancel_rect, ctx.input.mouse_pos)
    cancel_bg := ctx.theme.colors.bg_tertiary
    if cancel_hovered do cancel_bg = v2.color_scale(cancel_bg, 1.2)
    
    v2.push_rounded_rect(ctx, cancel_rect, 4, cancel_bg)
    v2.push_text(ctx, cancel_rect, cancel_text, style.font_id, style.font_size, style.fg_color, {.Center, .Center})
    
    if cancel_hovered && ctx.input.mouse_pressed {
        result = .Cancelled
    }
    
    // Confirm button
    confirm_rect := v2.Rect{
        cancel_rect.x + btn_w + btn_gap,
        btn_y,
        btn_w,
        btn_h,
    }
    
    confirm_hovered := v2.rect_contains(confirm_rect, ctx.input.mouse_pos)
    confirm_bg := config.destructive ? ctx.theme.colors.error : ctx.theme.colors.accent
    if confirm_hovered do confirm_bg = v2.color_scale(confirm_bg, 1.1)
    
    v2.push_rounded_rect(ctx, confirm_rect, 4, confirm_bg)
    confirm_fg := config.destructive ? ctx.theme.colors.error_fg : ctx.theme.colors.accent_fg
    v2.push_text(ctx, confirm_rect, confirm_text, style.font_id, style.font_size, confirm_fg, {.Center, .Center})
    
    if confirm_hovered && ctx.input.mouse_pressed {
        result = .Confirmed
    }
    
    // ESC to cancel
    if ctx.input.nav_cancel || ctx.input.key_escape {
        result = .Cancelled
    }
    
    v2.ui_input_scope_pop(ctx)
    
    return result
}

//
// MUSIC ROOM - Track list with playback controls
//

Music_Track :: struct {
    id:         int,
    title:      string,
    artist:     string,
    unlocked:   bool,
    duration:   f32,  // Seconds
}

Music_Room_State :: struct {
    playing_index:  int,
    play_position:  f32,
    paused:         bool,
    volume:         f32,
    scroll_y:       f32,
}

Music_Room_Result :: struct {
    play_track:     int,    // -1 = no change
    stop:           bool,
    pause:          bool,
    volume_changed: bool,
    close:          bool,
}

music_room :: proc(
    ctx: ^v2.UI_Context,
    bounds: v2.Rect,
    tracks: []Music_Track,
    state: ^Music_Room_State,
) -> Music_Room_Result {
    result := Music_Room_Result{play_track = -1}
    
    style := ctx.theme.panel
    
    // Overlay
    v2.push_rect(ctx, bounds, ctx.theme.colors.overlay)
    v2.ui_input_scope_push(ctx, bounds)
    
    // ESC to close
    if ctx.input.nav_cancel || ctx.input.key_escape {
        result.close = true
    }
    
    // Panel
    margin := ctx.theme.spacing_xl
    panel_rect := v2.Rect{
        bounds.x + margin,
        bounds.y + margin,
        bounds.w - margin * 2,
        bounds.h - margin * 2,
    }
    
    v2.push_rounded_rect(ctx, panel_rect, style.corner_radius, style.bg_color)
    
    // Header
    header_h: f32 = 56
    header_rect := v2.Rect{panel_rect.x, panel_rect.y, panel_rect.w, header_h}
    v2.push_text(ctx, header_rect, "Music Room", style.font_id, ctx.theme.font_size_xl, style.fg_color, {.Center, .Center})
    
    // Playback controls
    controls_h: f32 = 80
    controls_rect := v2.Rect{
        panel_rect.x,
        panel_rect.y + panel_rect.h - controls_h,
        panel_rect.w,
        controls_h,
    }
    
    // Now playing
    if state.playing_index >= 0 && state.playing_index < len(tracks) {
        playing := tracks[state.playing_index]
        now_rect := v2.Rect{controls_rect.x + 20, controls_rect.y + 10, controls_rect.w - 40, 20}
        v2.push_text(ctx, now_rect, playing.title, style.font_id, style.font_size, ctx.theme.colors.accent, {.Center, .Center})
    }
    
    // Play/pause button
    btn_size: f32 = 40
    play_rect := v2.Rect{
        controls_rect.x + (controls_rect.w - btn_size) / 2,
        controls_rect.y + 35,
        btn_size,
        btn_size,
    }
    
    play_hovered := v2.rect_contains(play_rect, ctx.input.mouse_pos)
    play_bg := ctx.theme.colors.accent
    if play_hovered do play_bg = ctx.theme.colors.accent_hover
    
    v2.push_rounded_rect(ctx, play_rect, btn_size / 2, play_bg)
    
    play_label := state.paused || state.playing_index < 0 ? "▶" : "⏸"
    v2.push_text(ctx, play_rect, play_label, style.font_id, style.font_size, ctx.theme.colors.accent_fg, {.Center, .Center})
    
    if play_hovered && ctx.input.mouse_pressed {
        result.pause = !state.paused
    }
    
    // Track list
    list_rect := v2.Rect{
        panel_rect.x,
        header_rect.y + header_rect.h,
        panel_rect.w,
        panel_rect.h - header_h - controls_h,
    }
    
    item_h: f32 = 48
    
    // Scroll
    content_h := f32(len(tracks)) * item_h
    max_scroll := content_h - list_rect.h
    if max_scroll < 0 do max_scroll = 0
    
    if v2.rect_contains(list_rect, ctx.input.mouse_pos) {
        state.scroll_y -= ctx.input.scroll.y * 30
        state.scroll_y = v2.clamp(state.scroll_y, 0, max_scroll)
    }
    
    v2.push_scissor(ctx, list_rect)
    
    y := list_rect.y - state.scroll_y
    
    for i := 0; i < len(tracks); i += 1 {
        track := tracks[i]
        item_rect := v2.Rect{list_rect.x + 20, y, list_rect.w - 40, item_h}
        
        if item_rect.y + item_rect.h >= list_rect.y && item_rect.y <= list_rect.y + list_rect.h {
            is_playing := i == state.playing_index
            hovered := v2.rect_contains(item_rect, ctx.input.mouse_pos)
            
            if is_playing {
                v2.push_rect(ctx, item_rect, ctx.theme.colors.accent_bg)
            } else if hovered && track.unlocked {
                v2.push_rect(ctx, item_rect, ctx.theme.colors.bg_tertiary)
            }
            
            if track.unlocked {
                // Track number
                num_text: string = "?"  // Would format i+1
                v2.push_text(ctx, v2.Rect{item_rect.x, item_rect.y, 30, item_rect.h},
                    num_text, style.font_id, style.font_size * 0.8, ctx.theme.colors.fg_muted, {.End, .Center})
                
                // Title
                title_rect := v2.Rect{item_rect.x + 40, item_rect.y, item_rect.w - 100, item_rect.h}
                title_color := is_playing ? ctx.theme.colors.accent : style.fg_color
                v2.push_text(ctx, title_rect, track.title, style.font_id, style.font_size, title_color, {.Start, .Center})
                
                // Click to play
                if hovered && ctx.input.mouse_pressed {
                    result.play_track = i
                }
            } else {
                // Locked
                v2.push_text(ctx, item_rect, "???", style.font_id, style.font_size, ctx.theme.colors.fg_muted, {.Center, .Center})
            }
        }
        
        y += item_h
    }
    
    v2.pop_scissor(ctx)
    v2.ui_input_scope_pop(ctx)
    
    return result
}
