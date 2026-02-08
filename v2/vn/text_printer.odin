package vn

import v2 "../"
import "core:strings"

Text_Printer_State :: struct {
    text:           string,
    visible_chars:  int,
    timer:          f32,
    complete:       bool,
    paused:         bool,
    current_speed:  f32,
    auto_advance:   bool,
    auto_timer:     f32,
}

Text_Printer_Config :: struct {
    char_speed:     f32,      // Seconds per character (default 0.03)
    punctuation_delay: f32,   // Extra delay for . ! ? (default 0.15)
    auto_delay:     f32,      // Delay before auto-advance (default 2.0)
    style:          Maybe(v2.Style),
    line_height:    f32,
}

text_printer_config_default :: proc() -> Text_Printer_Config {
    return Text_Printer_Config{
        char_speed = 0.03,
        punctuation_delay = 0.15,
        auto_delay = 2.0,
        style = nil,
        line_height = 0,
    }
}

// Initialize printer with new text
text_printer_set :: proc(state: ^Text_Printer_State, text: string) {
    if state.text != "" {
        delete(state.text)
    }
    state.text = strings.clone(text)
    state.visible_chars = 0
    state.timer = 0
    state.complete = false
    state.paused = false
    state.current_speed = 0.03
    state.auto_timer = 0
}

// Update and render the text printer
text_printer :: proc(
    ctx: ^v2.UI_Context, 
    rect: v2.Rect, 
    state: ^Text_Printer_State, 
    config: Text_Printer_Config = {},
) -> (complete: bool, advance_requested: bool) {
    cfg := config
    if cfg.char_speed <= 0 do cfg.char_speed = 0.03
    if cfg.punctuation_delay <= 0 do cfg.punctuation_delay = 0.15
    if cfg.auto_delay <= 0 do cfg.auto_delay = 2.0
    
    style := cfg.style.? or_else ctx.theme.label
    
    dt := ctx.input.delta_time
    total_chars := len(state.text)
    
    // Skip to end on click
    if !state.complete && ctx.input.mouse_pressed && v2.rect_contains(rect, ctx.input.mouse_pos) {
        state.visible_chars = total_chars
        state.complete = true
    }
    
    // Skip on confirm key
    if !state.complete && ctx.input.nav_confirm {
        state.visible_chars = total_chars
        state.complete = true
    }
    
    // Advance text if not complete
    if !state.complete && !state.paused {
        state.timer += dt
        
        speed := cfg.char_speed
        if state.current_speed > 0 do speed = state.current_speed
        
        for state.timer >= speed && state.visible_chars < total_chars {
            state.timer -= speed
            state.visible_chars += 1
            
            // Check for punctuation delay
            if state.visible_chars > 0 && state.visible_chars <= total_chars {
                c := state.text[state.visible_chars - 1]
                if c == '.' || c == '!' || c == '?' || c == ',' {
                    state.timer -= cfg.punctuation_delay
                }
            }
        }
        
        if state.visible_chars >= total_chars {
            state.complete = true
        }
    }
    
    // Auto-advance timer
    advance := false
    if state.complete && state.auto_advance {
        state.auto_timer += dt
        if state.auto_timer >= cfg.auto_delay {
            advance = true
        }
    }
    
    // Request advance on click when complete
    if state.complete && ctx.input.mouse_pressed && v2.rect_contains(rect, ctx.input.mouse_pos) {
        advance = true
    }
    if state.complete && ctx.input.nav_confirm {
        advance = true
    }
    
    // Render visible portion
    if state.visible_chars > 0 {
        visible_text := state.text[:state.visible_chars]
        
        line_height := cfg.line_height
        if line_height <= 0 do line_height = style.font_size * style.line_height
        
        v2.push_text_wrapped(ctx, rect, visible_text, style.font_id, style.font_size, style.fg_color, line_height)
    }
    
    return state.complete, advance
}

// Clean up state
text_printer_clear :: proc(state: ^Text_Printer_State) {
    if state.text != "" {
        delete(state.text)
        state.text = ""
    }
    state.visible_chars = 0
    state.complete = false
    state.paused = false
}

// Control functions
text_printer_pause :: proc(state: ^Text_Printer_State) {
    state.paused = true
}

text_printer_resume :: proc(state: ^Text_Printer_State) {
    state.paused = false
}

text_printer_skip :: proc(state: ^Text_Printer_State) {
    state.visible_chars = len(state.text)
    state.complete = true
}

text_printer_set_speed :: proc(state: ^Text_Printer_State, speed: f32) {
    state.current_speed = speed
}

text_printer_set_auto :: proc(state: ^Text_Printer_State, auto: bool) {
    state.auto_advance = auto
    state.auto_timer = 0
}
