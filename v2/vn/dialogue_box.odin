package vn

import v2 "../"
import "core:strings"

//
// DIALOGUE BOX - Complete VN dialogue system
//

Dialogue_Mode :: enum {
    ADV,    // Adventure style (text box at bottom)
    NVL,    // Novel style (fullscreen text)
}

Dialogue_Box_State :: struct {
    printer:        Text_Printer_State,
    speaker:        string,
    portrait_id:    int,
    portrait_side:  v2.Align,  // .Start = left, .End = right
    mode:           Dialogue_Mode,
    visible:        bool,
    transition:     v2.Transition,
}

Dialogue_Box_Config :: struct {
    // Layout
    mode:               Dialogue_Mode,
    height:             f32,      // For ADV mode (default 200)
    padding:            f32,
    gap:                f32,
    
    // Name plate
    name_height:        f32,
    name_padding:       f32,
    name_offset:        v2.Vec2,
    
    // Portrait
    portrait_width:     f32,
    portrait_height:    f32,
    show_portrait:      bool,
    
    // Text
    text_config:        Text_Printer_Config,
    
    // Style
    box_style:          Maybe(v2.Style),
    name_style:         Maybe(v2.Style),
    text_style:         Maybe(v2.Style),
}

dialogue_box_config_default :: proc() -> Dialogue_Box_Config {
    return Dialogue_Box_Config{
        mode = .ADV,
        height = 200,
        padding = 20,
        gap = 12,
        
        name_height = 32,
        name_padding = 12,
        name_offset = {0, -36},
        
        portrait_width = 150,
        portrait_height = 180,
        show_portrait = true,
        
        text_config = text_printer_config_default(),
        
        box_style = nil,
        name_style = nil,
        text_style = nil,
    }
}

// Set dialogue content
dialogue_set :: proc(state: ^Dialogue_Box_State, speaker: string, text: string, portrait_id: int = 0) {
    if state.speaker != "" {
        delete(state.speaker)
    }
    state.speaker = strings.clone(speaker)
    state.portrait_id = portrait_id
    text_printer_set(&state.printer, text)
}

// Render dialogue box
dialogue_box :: proc(
    ctx: ^v2.UI_Context,
    bounds: v2.Rect,
    state: ^Dialogue_Box_State,
    config: Dialogue_Box_Config = {},
) -> (complete: bool, advance: bool) {
    cfg := config
    if cfg.height <= 0 do cfg.height = 200
    if cfg.padding <= 0 do cfg.padding = 20
    if cfg.gap <= 0 do cfg.gap = 12
    if cfg.name_height <= 0 do cfg.name_height = 32
    
    box_style := cfg.box_style.? or_else ctx.theme.panel
    
    // Calculate box rect based on mode
    box_rect := v2.Rect{}
    if cfg.mode == .ADV {
        // Bottom-aligned box
        margin := ctx.theme.spacing_lg
        box_rect = v2.Rect{
            bounds.x + margin,
            bounds.y + bounds.h - cfg.height - margin,
            bounds.w - margin * 2,
            cfg.height,
        }
    } else {
        // NVL: near fullscreen with margins
        margin := ctx.theme.spacing_xl
        box_rect = v2.Rect{
            bounds.x + margin,
            bounds.y + margin,
            bounds.w - margin * 2,
            bounds.h - margin * 2,
        }
    }
    
    // Draw box background with shadow
    if box_style.shadow_enabled {
        shadow_rect := v2.Rect{
            box_rect.x + box_style.shadow_offset.x,
            box_rect.y + box_style.shadow_offset.y,
            box_rect.w,
            box_rect.h,
        }
        v2.push_rounded_rect(ctx, shadow_rect, box_style.corner_radius, box_style.shadow_color)
    }
    
    // Semi-transparent background
    bg_color := box_style.bg_color
    bg_color.a = 0.9
    v2.push_rounded_rect(ctx, box_rect, box_style.corner_radius, bg_color)
    
    if box_style.border_width > 0 {
        v2.push_border(ctx, box_rect, box_style.corner_radius, box_style.border_width, box_style.border_color)
    }
    
    // Draw name plate if speaker is set
    if state.speaker != "" {
        name_style := cfg.name_style.? or_else ctx.theme.button
        
        name_width := v2.measure_text(ctx, state.speaker, name_style.font_id, name_style.font_size) + cfg.name_padding * 2
        
        name_rect := v2.Rect{
            box_rect.x + cfg.padding + cfg.name_offset.x,
            box_rect.y + cfg.name_offset.y,
            name_width,
            cfg.name_height,
        }
        
        // Draw name background
        v2.push_rounded_rect(ctx, name_rect, name_style.corner_radius, ctx.theme.colors.accent)
        
        // Draw name text
        v2.push_text(ctx, name_rect, state.speaker, name_style.font_id, name_style.font_size, ctx.theme.colors.accent_fg, {.Center, .Center})
    }
    
    // Calculate text area
    text_rect := v2.Rect{
        box_rect.x + cfg.padding,
        box_rect.y + cfg.padding,
        box_rect.w - cfg.padding * 2,
        box_rect.h - cfg.padding * 2,
    }
    
    // Adjust for portrait if shown
    if cfg.show_portrait && state.portrait_id > 0 {
        portrait_rect := v2.Rect{}
        
        if state.portrait_side == .End {
            portrait_rect = v2.Rect{
                box_rect.x + box_rect.w - cfg.padding - cfg.portrait_width,
                box_rect.y + box_rect.h - cfg.portrait_height,
                cfg.portrait_width,
                cfg.portrait_height,
            }
            text_rect.w -= cfg.portrait_width + cfg.gap
        } else {
            portrait_rect = v2.Rect{
                box_rect.x + cfg.padding,
                box_rect.y + box_rect.h - cfg.portrait_height,
                cfg.portrait_width,
                cfg.portrait_height,
            }
            text_rect.x += cfg.portrait_width + cfg.gap
            text_rect.w -= cfg.portrait_width + cfg.gap
        }
        
        // Draw portrait
        v2.push_image(ctx, portrait_rect, state.portrait_id, v2.color(1, 1, 1, 1))
    }
    
    // Render text with printer
    complete, advance = text_printer(ctx, text_rect, &state.printer, cfg.text_config)
    
    // Draw continue indicator when complete
    if complete {
        indicator_size: f32 = 12
        indicator_rect := v2.Rect{
            box_rect.x + box_rect.w - cfg.padding - indicator_size,
            box_rect.y + box_rect.h - cfg.padding - indicator_size,
            indicator_size,
            indicator_size,
        }
        
        // Simple blinking triangle indicator
        alpha := (v2.ease((ctx.time * 2) - f32(int(ctx.time * 2)), .Ease_In_Out))
        color := ctx.theme.colors.accent
        color.a = alpha
        
        // Draw as small triangle pointing down
        p1 := v2.Vec2{indicator_rect.x, indicator_rect.y}
        p2 := v2.Vec2{indicator_rect.x + indicator_size, indicator_rect.y}
        p3 := v2.Vec2{indicator_rect.x + indicator_size / 2, indicator_rect.y + indicator_size}
        
        v2.push_line(ctx, p1, p3, 2, color)
        v2.push_line(ctx, p2, p3, 2, color)
    }
    
    return complete, advance
}

// Clean up state
dialogue_box_clear :: proc(state: ^Dialogue_Box_State) {
    text_printer_clear(&state.printer)
    if state.speaker != "" {
        delete(state.speaker)
        state.speaker = ""
    }
    state.portrait_id = 0
}

// Show/hide with transition
dialogue_box_show :: proc(ctx: ^v2.UI_Context, state: ^Dialogue_Box_State) {
    state.visible = true
    v2.transition_start(ctx, v2.ui_id("dialogue_box"), .Slide_Up, 0.3)
}

dialogue_box_hide :: proc(ctx: ^v2.UI_Context, state: ^Dialogue_Box_State) {
    v2.transition_start(ctx, v2.ui_id("dialogue_box"), .Slide_Down, 0.2, true)
}
