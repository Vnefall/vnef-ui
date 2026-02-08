package widgets

import v2 "../"

//
// SLIDER WIDGET
//

Slider_Config :: struct {
    min:        f32,
    max:        f32,
    step:       f32,      // 0 = continuous
    style:      Maybe(v2.Style),
    show_value: bool,
    vertical:   bool,
}

slider :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, value: f32, min: f32 = 0, max: f32 = 1) -> v2.Slider_Result {
    return slider_config(ctx, rect, value, Slider_Config{min = min, max = max})
}

slider_layout :: proc(ctx: ^v2.UI_Context, value: f32, min: f32, max: f32, w, h: f32) -> v2.Slider_Result {
    rect := v2.layout_next(ctx, w, h)
    return slider(ctx, rect, value, min, max)
}

slider_config :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, value: f32, config: Slider_Config) -> v2.Slider_Result {
    id := v2.ui_gen_id(ctx)
    
    style := config.style.? or_else ctx.theme.input
    
    min_val := config.min
    max_val := config.max
    if max_val <= min_val do max_val = min_val + 1
    
    // Track dimensions
    track_h := rect.h * 0.3
    if track_h < 4 do track_h = 4
    if track_h > 8 do track_h = 8
    
    track_rect := v2.Rect{
        rect.x,
        rect.y + (rect.h - track_h) / 2,
        rect.w,
        track_h,
    }
    
    // Handle size
    handle_size := rect.h * 0.8
    if handle_size < 16 do handle_size = 16
    if handle_size > 24 do handle_size = 24
    
    // Normalize value
    normalized := (value - min_val) / (max_val - min_val)
    normalized = v2.clamp(normalized, 0, 1)
    
    handle_x := track_rect.x + normalized * (track_rect.w - handle_size)
    handle_rect := v2.Rect{
        handle_x,
        rect.y + (rect.h - handle_size) / 2,
        handle_size,
        handle_size,
    }
    
    // Interaction
    allowed := v2.ui_input_allowed(ctx, rect)
    hovered := allowed && v2.rect_contains(rect, ctx.input.mouse_pos)
    focused := v2.ui_focus_register(ctx, id)
    
    state := v2.Widget_State.Normal
    if hovered {
        ctx.hot_id = id
        state = .Hovered
    }
    if focused {
        state = .Focused
    }
    
    // Drag handling
    new_value := value
    changed := false
    dragging := false
    
    if allowed && ctx.input.mouse_pressed && hovered {
        ctx.active_id = id
    }
    
    if ctx.active_id == id {
        dragging = true
        state = .Pressed
        
        // Calculate new value from mouse position
        mouse_x := ctx.input.mouse_pos.x
        rel_x := (mouse_x - track_rect.x) / (track_rect.w - handle_size)
        rel_x = v2.clamp(rel_x, 0, 1)
        
        new_value = min_val + rel_x * (max_val - min_val)
        
        // Apply step
        if config.step > 0 {
            new_value = min_val + f32(int((new_value - min_val) / config.step + 0.5)) * config.step
        }
        
        new_value = v2.clamp(new_value, min_val, max_val)
        
        if new_value != value {
            changed = true
        }
    }
    
    // Keyboard control
    if focused {
        step := config.step
        if step <= 0 do step = (max_val - min_val) * 0.1
        
        if ctx.input.nav_left || ctx.input.key_left {
            new_value = v2.clamp(value - step, min_val, max_val)
            changed = new_value != value
        }
        if ctx.input.nav_right || ctx.input.key_right {
            new_value = v2.clamp(value + step, min_val, max_val)
            changed = new_value != value
        }
    }
    
    // Draw track background
    v2.push_rounded_rect(ctx, track_rect, track_h / 2, style.bg_color)
    
    // Draw filled portion
    fill_rect := v2.Rect{
        track_rect.x,
        track_rect.y,
        (new_value - min_val) / (max_val - min_val) * track_rect.w,
        track_rect.h,
    }
    v2.push_rounded_rect(ctx, fill_rect, track_h / 2, ctx.theme.colors.accent)
    
    // Draw handle
    handle_color := ctx.theme.colors.fg_primary
    if state == .Hovered || state == .Pressed {
        handle_color = ctx.theme.colors.accent
    }
    
    // Recalculate handle position with new value
    new_normalized := (new_value - min_val) / (max_val - min_val)
    handle_x = track_rect.x + new_normalized * (track_rect.w - handle_size)
    handle_rect = v2.Rect{
        handle_x,
        rect.y + (rect.h - handle_size) / 2,
        handle_size,
        handle_size,
    }
    
    v2.push_rounded_rect(ctx, handle_rect, handle_size / 2, handle_color)
    
    // Focus ring
    if state == .Focused {
        focus_rect := v2.rect_expand(handle_rect, 2)
        v2.push_border(ctx, focus_rect, handle_size / 2 + 2, 2, ctx.theme.colors.accent)
    }
    
    return v2.Slider_Result{
        value = new_value,
        changed = changed,
        dragging = dragging,
    }
}

//
// PROGRESS BAR
//

Progress_Config :: struct {
    min:        f32,
    max:        f32,
    animated:   bool,
    color:      Maybe(v2.Color),
}

progress_bar :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, value: f32, config: Progress_Config = {}) {
    min_val := config.min
    max_val := config.max
    if max_val <= min_val do max_val = 1
    
    style := ctx.theme.input
    
    // Background
    v2.push_rounded_rect(ctx, rect, style.corner_radius, style.bg_color)
    
    // Fill
    normalized := (value - min_val) / (max_val - min_val)
    normalized = v2.clamp(normalized, 0, 1)
    
    fill_color := config.color.? or_else ctx.theme.colors.accent
    
    fill_rect := v2.Rect{
        rect.x,
        rect.y,
        rect.w * normalized,
        rect.h,
    }
    
    v2.push_rounded_rect(ctx, fill_rect, style.corner_radius, fill_color)
}

progress_bar_layout :: proc(ctx: ^v2.UI_Context, value: f32, w, h: f32, config: Progress_Config = {}) {
    rect := v2.layout_next(ctx, w, h)
    progress_bar(ctx, rect, value, config)
}
