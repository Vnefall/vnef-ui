package widgets

import v2 "../"


Button_Config :: struct {
    label:      string,
    style:      Maybe(v2.Style),
    disabled:   bool,
    icon_id:    int,      // 0 = no icon
    icon_side:  v2.Align, // .Start or .End
}

button :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, label: string) -> v2.Button_Result {
    return button_config(ctx, rect, Button_Config{label = label})
}

button_layout :: proc(ctx: ^v2.UI_Context, label: string, w, h: f32) -> v2.Button_Result {
    rect := v2.layout_next(ctx, w, h)
    return button(ctx, rect, label)
}

button_config :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, config: Button_Config) -> v2.Button_Result {
    id := v2.ui_id(config.label)
    
    style := config.style.? or_else ctx.theme.button
    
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
    
    // Determine if clicked
    clicked := false
    if !config.disabled {
        if ctx.active_id == id && ctx.input.mouse_released && v2.rect_contains(rect, ctx.input.mouse_pos) {
            clicked = true
        }
        if focused && ctx.input.nav_confirm {
            clicked = true
        }
    }
    
    // Apply state to style
    render_style := v2.style_for_state(style, state)
    
    // Draw shadow
    if render_style.shadow_enabled {
        shadow_rect := v2.Rect{
            rect.x + render_style.shadow_offset.x,
            rect.y + render_style.shadow_offset.y,
            rect.w,
            rect.h,
        }
        v2.push_rounded_rect(ctx, shadow_rect, render_style.corner_radius, render_style.shadow_color)
    }
    
    // Draw background
    v2.push_rounded_rect(ctx, rect, render_style.corner_radius, render_style.bg_color)
    
    // Draw border if set
    if render_style.border_width > 0 {
        v2.push_border(ctx, rect, render_style.corner_radius, render_style.border_width, render_style.border_color)
    }
    
    // Draw focus ring
    if state == .Focused {
        focus_rect := v2.rect_expand(rect, 2)
        v2.push_border(ctx, focus_rect, render_style.corner_radius + 2, 2, ctx.theme.colors.accent)
    }
    
    // Draw text
    text_rect := v2.rect_inset(rect, render_style.padding)
    v2.push_text(ctx, text_rect, config.label, render_style.font_id, render_style.font_size, render_style.fg_color, {.Center, .Center})
    
    return v2.Button_Result{
        clicked = clicked,
        hovered = state == .Hovered,
        focused = focused,
    }
}

//
// ICON BUTTON
//

icon_button :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, icon_id: int, tooltip: string = "") -> v2.Button_Result {
    id := v2.ui_gen_id(ctx)
    
    style := ctx.theme.button
    
    allowed := v2.ui_input_allowed(ctx, rect)
    hovered := allowed && v2.rect_contains(rect, ctx.input.mouse_pos)
    
    state := v2.Widget_State.Normal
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
    
    clicked := ctx.active_id == id && ctx.input.mouse_released && hovered
    
    render_style := v2.style_for_state(style, state)
    
    v2.push_rounded_rect(ctx, rect, render_style.corner_radius, render_style.bg_color)
    
    // Icon centered
    v2.push_image(ctx, rect, icon_id, render_style.fg_color)
    
    // Register tooltip
    if tooltip != "" && hovered {
        ctx.tooltip.text = tooltip
        ctx.tooltip.pos = ctx.input.mouse_pos
        ctx.tooltip.visible = true
    }
    
    return v2.Button_Result{
        clicked = clicked,
        hovered = hovered,
        focused = false,
    }
}
