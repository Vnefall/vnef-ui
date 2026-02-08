package widgets

import v2 "../"

//
// TOGGLE/CHECKBOX WIDGET
//

Toggle_Config :: struct {
    label:      string,
    style:      Maybe(v2.Style),
    disabled:   bool,
}

toggle :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, value: bool, label: string = "") -> v2.Toggle_Result {
    return toggle_config(ctx, rect, value, Toggle_Config{label = label})
}

toggle_layout :: proc(ctx: ^v2.UI_Context, value: bool, label: string, w, h: f32) -> v2.Toggle_Result {
    rect := v2.layout_next(ctx, w, h)
    return toggle(ctx, rect, value, label)
}

toggle_config :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, value: bool, config: Toggle_Config) -> v2.Toggle_Result {
    id := config.label != "" ? v2.ui_id(config.label) : v2.ui_gen_id(ctx)
    
    style := config.style.? or_else ctx.theme.button
    
    // Box dimensions
    box_size := rect.h * 0.8
    if box_size > 24 do box_size = 24
    
    box_rect := v2.Rect{
        rect.x,
        rect.y + (rect.h - box_size) / 2,
        box_size,
        box_size,
    }
    
    // Determine state
    state := v2.Widget_State.Normal
    focused := v2.ui_focus_register(ctx, id)
    
    if config.disabled {
        state = .Disabled
    } else {
        allowed := v2.ui_input_allowed(ctx, rect)
        hovered := allowed && v2.rect_contains(rect, ctx.input.mouse_pos)
        
        if hovered {
            ctx.hot_id = id
            state = .Hovered
            
            if ctx.input.mouse_pressed {
                ctx.active_id = id
            }
        }
        
        if ctx.active_id == id {
            state = .Pressed
        }
        
        if focused {
            state = .Focused
        }
    }
    
    // Toggle on click
    new_value := value
    changed := false
    
    if !config.disabled {
        if ctx.active_id == id && ctx.input.mouse_released && v2.rect_contains(rect, ctx.input.mouse_pos) {
            new_value = !value
            changed = true
        }
        if focused && ctx.input.nav_confirm {
            new_value = !value
            changed = true
        }
    }
    
    // Draw box background
    box_color := style.bg_color
    if new_value {
        box_color = ctx.theme.colors.accent
    }
    if state == .Hovered {
        box_color = v2.color_scale(box_color, style.hover_brightness)
    }
    if state == .Pressed {
        box_color = v2.color_scale(box_color, style.press_brightness)
    }
    if state == .Disabled {
        box_color = v2.color_alpha(box_color, box_color.a * style.disabled_opacity)
    }
    
    v2.push_rounded_rect(ctx, box_rect, style.corner_radius, box_color)
    
    // Draw border
    border_color := style.border_color
    if new_value {
        border_color = ctx.theme.colors.accent
    }
    v2.push_border(ctx, box_rect, style.corner_radius, style.border_width > 0 ? style.border_width : 1, border_color)
    
    // Draw checkmark if checked
    if new_value {
        check_color := ctx.theme.colors.accent_fg
        check_inset := box_size * 0.25
        check_rect := v2.Rect{
            box_rect.x + check_inset,
            box_rect.y + check_inset,
            box_size - check_inset * 2,
            box_size - check_inset * 2,
        }
        
        // Simple checkmark using lines
        p1 := v2.Vec2{check_rect.x, check_rect.y + check_rect.h * 0.5}
        p2 := v2.Vec2{check_rect.x + check_rect.w * 0.35, check_rect.y + check_rect.h * 0.8}
        p3 := v2.Vec2{check_rect.x + check_rect.w, check_rect.y + check_rect.h * 0.2}
        
        v2.push_line(ctx, p1, p2, 2, check_color)
        v2.push_line(ctx, p2, p3, 2, check_color)
    }
    
    // Focus ring
    if state == .Focused {
        focus_rect := v2.rect_expand(box_rect, 2)
        v2.push_border(ctx, focus_rect, style.corner_radius + 2, 2, ctx.theme.colors.accent)
    }
    
    // Draw label
    if config.label != "" {
        label_rect := v2.Rect{
            box_rect.x + box_rect.w + ctx.theme.spacing_sm,
            rect.y,
            rect.w - box_rect.w - ctx.theme.spacing_sm,
            rect.h,
        }
        
        fg_color := ctx.theme.colors.fg_primary
        if state == .Disabled {
            fg_color = v2.color_alpha(fg_color, fg_color.a * style.disabled_opacity)
        }
        
        v2.push_text(ctx, label_rect, config.label, style.font_id, style.font_size, fg_color, {.Start, .Center})
    }
    
    return v2.Toggle_Result{
        value = new_value,
        changed = changed,
    }
}

//
// SWITCH WIDGET (iOS-style toggle)
//

switch_toggle :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, value: bool) -> v2.Toggle_Result {
    id := v2.ui_gen_id(ctx)
    
    // Switch dimensions
    switch_w := rect.h * 1.8
    switch_h := rect.h * 0.7
    
    switch_rect := v2.Rect{
        rect.x,
        rect.y + (rect.h - switch_h) / 2,
        switch_w,
        switch_h,
    }
    
    // Knob dimensions
    knob_size := switch_h * 0.8
    knob_margin := (switch_h - knob_size) / 2
    
    allowed := v2.ui_input_allowed(ctx, rect)
    hovered := allowed && v2.rect_contains(switch_rect, ctx.input.mouse_pos)
    focused := v2.ui_focus_register(ctx, id)
    
    if hovered {
        ctx.hot_id = id
        if ctx.input.mouse_pressed {
            ctx.active_id = id
        }
    }
    
    new_value := value
    changed := false
    
    if ctx.active_id == id && ctx.input.mouse_released && hovered {
        new_value = !value
        changed = true
    }
    if focused && ctx.input.nav_confirm {
        new_value = !value
        changed = true
    }
    
    // Draw track
    track_color := ctx.theme.colors.bg_tertiary
    if new_value {
        track_color = ctx.theme.colors.accent
    }
    v2.push_rounded_rect(ctx, switch_rect, switch_h / 2, track_color)
    
    // Draw knob
    knob_x := switch_rect.x + knob_margin
    if new_value {
        knob_x = switch_rect.x + switch_rect.w - knob_size - knob_margin
    }
    
    knob_rect := v2.Rect{
        knob_x,
        switch_rect.y + knob_margin,
        knob_size,
        knob_size,
    }
    
    v2.push_rounded_rect(ctx, knob_rect, knob_size / 2, ctx.theme.colors.fg_primary)
    
    // Focus ring
    if focused {
        focus_rect := v2.rect_expand(switch_rect, 2)
        v2.push_border(ctx, focus_rect, switch_h / 2 + 2, 2, ctx.theme.colors.accent)
    }
    
    return v2.Toggle_Result{
        value = new_value,
        changed = changed,
    }
}

switch_toggle_layout :: proc(ctx: ^v2.UI_Context, value: bool, w, h: f32) -> v2.Toggle_Result {
    rect := v2.layout_next(ctx, w, h)
    return switch_toggle(ctx, rect, value)
}
