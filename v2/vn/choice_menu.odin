package vn

import v2 "../"
import "core:strings"

//
// CHOICE MENU - Branching dialogue choices
//

Choice_Item :: struct {
    id:         u64,
    text:       string,
    disabled:   bool,
    condition:  bool,  // If false, choice is hidden
}

Choice_Result :: struct {
    selected_id:    u64,
    selected_index: int,
    confirmed:      bool,
}

Choice_Menu_State :: struct {
    focused_index:  int,
    timer:          f32,      // For timed choices
    visible:        bool,
}

Choice_Menu_Config :: struct {
    // Layout
    layout:         v2.Align,  // .Start = left, .Center, .End = right
    max_width:      f32,
    button_height:  f32,
    padding:        f32,
    gap:            f32,
    
    // Appearance
    style:          Maybe(v2.Style),
    hover_style:    Maybe(v2.Style),
    disabled_style: Maybe(v2.Style),
    
    // Timed choice
    timed:          bool,
    time_limit:     f32,
    show_timer:     bool,
    default_index:  int,  // Auto-select when time runs out
    
    // Animation
    stagger_delay:  f32,  // Delay between each choice appearing
}

choice_menu_config_default :: proc() -> Choice_Menu_Config {
    return Choice_Menu_Config{
        layout = .Center,
        max_width = 400,
        button_height = 48,
        padding = 16,
        gap = 8,
        style = nil,
        hover_style = nil,
        disabled_style = nil,
        timed = false,
        time_limit = 10,
        show_timer = true,
        default_index = 0,
        stagger_delay = 0.1,
    }
}

// Render choice menu
choice_menu :: proc(
    ctx: ^v2.UI_Context,
    bounds: v2.Rect,
    choices: []Choice_Item,
    state: ^Choice_Menu_State,
    config: Choice_Menu_Config = {},
) -> Choice_Result {
    cfg := config
    if cfg.max_width <= 0 do cfg.max_width = 400
    if cfg.button_height <= 0 do cfg.button_height = 48
    if cfg.padding <= 0 do cfg.padding = 16
    if cfg.gap <= 0 do cfg.gap = 8
    
    result := Choice_Result{selected_id = 0, selected_index = -1, confirmed = false}
    
    // Filter visible choices
    visible_choices := make([dynamic]int)
    defer delete(visible_choices)
    
    for i := 0; i < len(choices); i += 1 {
        if choices[i].condition {
            append(&visible_choices, i)
        }
    }
    
    if len(visible_choices) == 0 do return result
    
    // Calculate menu dimensions
    menu_height := f32(len(visible_choices)) * (cfg.button_height + cfg.gap) - cfg.gap + cfg.padding * 2
    menu_width := cfg.max_width
    
    // Position based on layout
    menu_x := bounds.x + (bounds.w - menu_width) / 2
    if cfg.layout == .Start {
        menu_x = bounds.x + cfg.padding
    } else if cfg.layout == .End {
        menu_x = bounds.x + bounds.w - menu_width - cfg.padding
    }
    
    menu_y := bounds.y + (bounds.h - menu_height) / 2
    
    menu_rect := v2.Rect{menu_x, menu_y, menu_width, menu_height}
    
    style := cfg.style.? or_else ctx.theme.button
    
    // Optional: draw menu background
    // v2.push_rounded_rect(ctx, menu_rect, style.corner_radius, ctx.theme.colors.overlay)
    
    // Update timer for timed choices
    dt := ctx.input.delta_time
    if cfg.timed {
        state.timer += dt
        
        if state.timer >= cfg.time_limit {
            // Time's up - select default
            default_idx := cfg.default_index
            if default_idx >= 0 && default_idx < len(visible_choices) {
                actual_idx := visible_choices[default_idx]
                result.selected_id = choices[actual_idx].id
                result.selected_index = actual_idx
                result.confirmed = true
                return result
            }
        }
        
        // Draw timer bar
        if cfg.show_timer {
            timer_height: f32 = 4
            timer_rect := v2.Rect{
                menu_rect.x,
                menu_rect.y - timer_height - 8,
                menu_rect.w,
                timer_height,
            }
            
            // Background
            v2.push_rounded_rect(ctx, timer_rect, timer_height / 2, ctx.theme.colors.bg_tertiary)
            
            // Fill
            progress := 1.0 - (state.timer / cfg.time_limit)
            fill_rect := v2.Rect{
                timer_rect.x,
                timer_rect.y,
                timer_rect.w * progress,
                timer_rect.h,
            }
            
            // Color changes as time runs out
            fill_color := ctx.theme.colors.accent
            if progress < 0.3 {
                fill_color = ctx.theme.colors.error
            } else if progress < 0.5 {
                fill_color = ctx.theme.colors.warning
            }
            
            v2.push_rounded_rect(ctx, fill_rect, timer_height / 2, fill_color)
        }
    }
    
    // Keyboard navigation
    if ctx.input.nav_up {
        state.focused_index -= 1
        if state.focused_index < 0 {
            state.focused_index = len(visible_choices) - 1
        }
    }
    if ctx.input.nav_down {
        state.focused_index += 1
        if state.focused_index >= len(visible_choices) {
            state.focused_index = 0
        }
    }
    
    // Clamp focus
    if state.focused_index < 0 do state.focused_index = 0
    if state.focused_index >= len(visible_choices) do state.focused_index = len(visible_choices) - 1
    
    // Render choices
    y := menu_rect.y + cfg.padding
    
    for vi := 0; vi < len(visible_choices); vi += 1 {
        idx := visible_choices[vi]
        choice := choices[idx]
        
        // Stagger animation
        delay := f32(vi) * cfg.stagger_delay
        if ctx.time < delay do continue
        
        button_rect := v2.Rect{
            menu_rect.x + cfg.padding,
            y,
            menu_rect.w - cfg.padding * 2,
            cfg.button_height,
        }
        
        is_focused := vi == state.focused_index
        is_disabled := choice.disabled
        
        // Determine state
        widget_state := v2.Widget_State.Normal
        hovered := v2.rect_contains(button_rect, ctx.input.mouse_pos)
        
        if is_disabled {
            widget_state = .Disabled
        } else {
            if hovered {
                widget_state = .Hovered
                state.focused_index = vi  // Mouse moves focus
                
                if ctx.input.mouse_pressed {
                    ctx.active_id = choice.id
                }
            }
            
            if is_focused {
                widget_state = .Focused
            }
        }
        
        // Check for selection
        if !is_disabled {
            clicked := ctx.active_id == choice.id && ctx.input.mouse_released && hovered
            kb_confirm := is_focused && ctx.input.nav_confirm
            
            if clicked || kb_confirm {
                result.selected_id = choice.id
                result.selected_index = idx
                result.confirmed = true
            }
        }
        
        // Get style for state
        btn_style := v2.style_for_state(style, widget_state)
        
        // Draw button
        v2.push_rounded_rect(ctx, button_rect, btn_style.corner_radius, btn_style.bg_color)
        
        if btn_style.border_width > 0 {
            v2.push_border(ctx, button_rect, btn_style.corner_radius, btn_style.border_width, btn_style.border_color)
        }
        
        // Focus indicator
        if is_focused && !is_disabled {
            focus_rect := v2.rect_expand(button_rect, 2)
            v2.push_border(ctx, focus_rect, btn_style.corner_radius + 2, 2, ctx.theme.colors.accent)
        }
        
        // Draw text
        text_rect := v2.rect_inset(button_rect, style.padding)
        v2.push_text(ctx, text_rect, choice.text, btn_style.font_id, btn_style.font_size, btn_style.fg_color, {.Center, .Center})
        
        y += cfg.button_height + cfg.gap
    }
    
    return result
}

// Reset state for new menu
choice_menu_reset :: proc(state: ^Choice_Menu_State) {
    state.focused_index = 0
    state.timer = 0
    state.visible = true
}

// Helper to create choice items
make_choice :: proc(text: string, disabled: bool = false) -> Choice_Item {
    return Choice_Item{
        id = v2.ui_id(text),
        text = text,
        disabled = disabled,
        condition = true,
    }
}

make_choice_conditional :: proc(text: string, condition: bool, disabled: bool = false) -> Choice_Item {
    return Choice_Item{
        id = v2.ui_id(text),
        text = text,
        disabled = disabled,
        condition = condition,
    }
}
