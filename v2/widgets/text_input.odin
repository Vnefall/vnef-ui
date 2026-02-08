package widgets

import v2 "../"
import "core:strings"

//
// TEXT INPUT WIDGET
//

Text_Input_State :: struct {
    cursor:     int,
    selection:  int,    // Selection end (-1 = no selection)
    focused:    bool,
    blink:      f32,
}

Text_Input_Config :: struct {
    placeholder:    string,
    password:       bool,
    max_length:     int,
    style:          Maybe(v2.Style),
}

text_input :: proc(
    ctx: ^v2.UI_Context,
    rect: v2.Rect,
    id: string,
    text: ^string,
    state: ^Text_Input_State,
    config: Text_Input_Config = {},
) -> v2.Text_Input_Result {
    widget_id := v2.ui_id(id)
    
    style := config.style.? or_else ctx.theme.input
    
    result := v2.Text_Input_Result{
        text = text^,
        changed = false,
        submitted = false,
    }
    
    // Focus handling
    focused := v2.ui_focus_register(ctx, widget_id)
    allowed := v2.ui_input_allowed(ctx, rect)
    hovered := allowed && v2.rect_contains(rect, ctx.input.mouse_pos)
    
    // Click to focus
    if allowed && ctx.input.mouse_pressed && hovered {
        ctx.focus_id = widget_id
        state.focused = true
        ctx.active_id = widget_id
    }
    
    // Lose focus on click outside
    if ctx.input.mouse_pressed && !hovered && state.focused {
        state.focused = false
    }
    
    focused = state.focused || ctx.focus_id == widget_id
    
    // Determine visual state
    widget_state := v2.Widget_State.Normal
    if focused {
        widget_state = .Focused
    } else if hovered {
        widget_state = .Hovered
    }
    
    render_style := v2.style_for_state(style, widget_state)
    
    // Text editing when focused
    if focused {
        state.blink += ctx.input.delta_time
        
        text_len := len(text^)
        
        // Text input
        if ctx.input.text_input != "" {
            for c in ctx.input.text_input {
                if config.max_length > 0 && text_len >= config.max_length do break
                
                // Insert at cursor
                if state.cursor >= text_len {
                    text^ = strings.concatenate({text^, string([]u8{u8(c)})})
                } else {
                    before := text^[:state.cursor]
                    after := text^[state.cursor:]
                    text^ = strings.concatenate({before, string([]u8{u8(c)}), after})
                }
                state.cursor += 1
                result.changed = true
            }
        }
        
        // Backspace
        if ctx.input.key_backspace && state.cursor > 0 {
            before := text^[:state.cursor - 1]
            after := text^[state.cursor:]
            new_text := strings.concatenate({before, after})
            delete(text^)
            text^ = new_text
            state.cursor -= 1
            result.changed = true
        }
        
        // Delete
        if ctx.input.key_delete && state.cursor < len(text^) {
            before := text^[:state.cursor]
            after := text^[state.cursor + 1:]
            new_text := strings.concatenate({before, after})
            delete(text^)
            text^ = new_text
            result.changed = true
        }
        
        // Cursor movement
        if ctx.input.key_left && state.cursor > 0 {
            state.cursor -= 1
        }
        if ctx.input.key_right && state.cursor < len(text^) {
            state.cursor += 1
        }
        if ctx.input.key_home {
            state.cursor = 0
        }
        if ctx.input.key_end {
            state.cursor = len(text^)
        }
        
        // Submit on Enter
        if ctx.input.key_enter {
            result.submitted = true
            state.focused = false
        }
        
        // Cancel on Escape
        if ctx.input.key_escape {
            state.focused = false
        }
    }
    
    // Clamp cursor
    if state.cursor < 0 do state.cursor = 0
    if state.cursor > len(text^) do state.cursor = len(text^)
    
    // Draw background
    v2.push_rounded_rect(ctx, rect, render_style.corner_radius, render_style.bg_color)
    
    // Draw border
    border_color := render_style.border_color
    if focused {
        border_color = ctx.theme.colors.accent
    }
    v2.push_border(ctx, rect, render_style.corner_radius, render_style.border_width > 0 ? render_style.border_width : 1, border_color)
    
    // Text area
    text_rect := v2.rect_inset(rect, render_style.padding)
    
    // Draw text or placeholder
    display_text := text^
    text_color := render_style.fg_color
    
    if len(text^) == 0 && config.placeholder != "" {
        display_text = config.placeholder
        text_color = ctx.theme.colors.fg_muted
    } else if config.password {
        // Show dots for password
        display_text = strings.repeat("•", len(text^))
    }
    
    v2.push_text(ctx, text_rect, display_text, render_style.font_id, render_style.font_size, text_color, {.Start, .Center})
    
    // Draw cursor when focused
    if focused && int(state.blink * 2) % 2 == 0 {
        cursor_text := display_text[:state.cursor] if !config.password else strings.repeat("•", state.cursor)
        cursor_x := text_rect.x + v2.measure_text(ctx, cursor_text, render_style.font_id, render_style.font_size)
        
        cursor_rect := v2.Rect{
            cursor_x,
            text_rect.y + 4,
            2,
            text_rect.h - 8,
        }
        v2.push_rect(ctx, cursor_rect, ctx.theme.colors.accent)
        
        if config.password && cursor_text != "" {
            delete(cursor_text)
        }
    }
    
    if config.password && display_text != text^ && display_text != config.placeholder {
        delete(display_text)
    }
    
    result.text = text^
    return result
}

text_input_layout :: proc(
    ctx: ^v2.UI_Context,
    id: string,
    text: ^string,
    state: ^Text_Input_State,
    w, h: f32,
    config: Text_Input_Config = {},
) -> v2.Text_Input_Result {
    rect := v2.layout_next(ctx, w, h)
    return text_input(ctx, rect, id, text, state, config)
}
