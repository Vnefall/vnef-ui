package vn

import v2 "../"
import "core:strings"

//
// BACKLOG - Dialogue history viewer
//

Backlog_Entry :: struct {
    speaker:        string,
    text:           string,
    voice_id:       int,    // 0 = no voice
    timestamp:      f32,    // Game time when this was shown
}

Backlog_State :: struct {
    entries:        [dynamic]Backlog_Entry,
    scroll_y:       f32,
    max_entries:    int,
    visible:        bool,
}

Backlog_Config :: struct {
    max_entries:    int,
    entry_padding:  f32,
    entry_gap:      f32,
    name_height:    f32,
    show_voice_btn: bool,
    style:          Maybe(v2.Style),
    name_style:     Maybe(v2.Style),
}

backlog_config_default :: proc() -> Backlog_Config {
    return Backlog_Config{
        max_entries = 100,
        entry_padding = 12,
        entry_gap = 16,
        name_height = 24,
        show_voice_btn = true,
        style = nil,
        name_style = nil,
    }
}

// Initialize backlog
backlog_init :: proc(state: ^Backlog_State, max_entries: int = 100) {
    state.entries = make([dynamic]Backlog_Entry)
    state.scroll_y = 0
    state.max_entries = max_entries
    state.visible = false
}

// Clean up backlog
backlog_destroy :: proc(state: ^Backlog_State) {
    for &entry in state.entries {
        if entry.speaker != "" do delete(entry.speaker)
        if entry.text != "" do delete(entry.text)
    }
    delete(state.entries)
}

// Add entry to backlog
backlog_push :: proc(state: ^Backlog_State, speaker: string, text: string, voice_id: int = 0, timestamp: f32 = 0) {
    // Remove oldest if at capacity
    if len(state.entries) >= state.max_entries && len(state.entries) > 0 {
        oldest := state.entries[0]
        if oldest.speaker != "" do delete(oldest.speaker)
        if oldest.text != "" do delete(oldest.text)
        ordered_remove(&state.entries, 0)
    }
    
    entry := Backlog_Entry{
        speaker = strings.clone(speaker),
        text = strings.clone(text),
        voice_id = voice_id,
        timestamp = timestamp,
    }
    append(&state.entries, entry)
}

// Render backlog
backlog :: proc(
    ctx: ^v2.UI_Context,
    bounds: v2.Rect,
    state: ^Backlog_State,
    config: Backlog_Config = {},
) -> (voice_replay_id: int, close_requested: bool) {
    cfg := config
    if cfg.entry_padding <= 0 do cfg.entry_padding = 12
    if cfg.entry_gap <= 0 do cfg.entry_gap = 16
    if cfg.name_height <= 0 do cfg.name_height = 24
    
    style := cfg.style.? or_else ctx.theme.panel
    name_style := cfg.name_style.? or_else ctx.theme.button
    
    voice_id := 0
    close := false
    
    // Draw overlay background
    v2.push_rect(ctx, bounds, ctx.theme.colors.overlay)
    
    // Restrict input
    v2.ui_input_scope_push(ctx, bounds)
    
    // Close on ESC/cancel
    if ctx.input.nav_cancel || ctx.input.key_escape {
        close = true
    }
    
    // Main panel
    panel_margin := ctx.theme.spacing_xl
    panel_rect := v2.Rect{
        bounds.x + panel_margin,
        bounds.y + panel_margin,
        bounds.w - panel_margin * 2,
        bounds.h - panel_margin * 2,
    }
    
    // Draw panel background
    v2.push_rounded_rect(ctx, panel_rect, style.corner_radius, style.bg_color)
    
    // Header
    header_height: f32 = 48
    header_rect := v2.Rect{
        panel_rect.x,
        panel_rect.y,
        panel_rect.w,
        header_height,
    }
    
    // Title
    title_rect := v2.Rect{
        header_rect.x + style.padding.left,
        header_rect.y,
        header_rect.w - style.padding.left * 2,
        header_height,
    }
    v2.push_text(ctx, title_rect, "Backlog", style.font_id, ctx.theme.font_size_lg, style.fg_color, {.Center, .Center})
    
    // Separator
    sep_rect := v2.Rect{
        panel_rect.x + style.padding.left,
        header_rect.y + header_rect.h,
        panel_rect.w - style.padding.left * 2,
        1,
    }
    v2.push_rect(ctx, sep_rect, ctx.theme.colors.border)
    
    // Scroll area
    scroll_rect := v2.Rect{
        panel_rect.x,
        header_rect.y + header_rect.h + 1,
        panel_rect.w,
        panel_rect.h - header_height - 1,
    }
    
    // Calculate content height
    content_height: f32 = 0
    for entry in state.entries {
        // Estimate text height
        text_height := v2.measure_text_height(ctx, entry.text, style.font_id, style.font_size, scroll_rect.w - cfg.entry_padding * 2, style.font_size * style.line_height)
        entry_height := cfg.name_height + text_height + cfg.entry_padding * 2
        content_height += entry_height + cfg.entry_gap
    }
    
    // Handle scrolling
    if v2.rect_contains(scroll_rect, ctx.input.mouse_pos) {
        state.scroll_y -= ctx.input.scroll.y * 30
    }
    
    // Clamp scroll
    max_scroll := content_height - scroll_rect.h
    if max_scroll < 0 do max_scroll = 0
    state.scroll_y = v2.clamp(state.scroll_y, 0, max_scroll)
    
    // Scissor for scrolling
    v2.push_scissor(ctx, scroll_rect)
    
    // Render entries (newest at bottom, scroll to bottom by default)
    y := scroll_rect.y + scroll_rect.h - cfg.entry_padding + state.scroll_y - content_height
    
    for i := 0; i < len(state.entries); i += 1 {
        entry := state.entries[i]
        
        text_height := v2.measure_text_height(ctx, entry.text, style.font_id, style.font_size, scroll_rect.w - cfg.entry_padding * 4, style.font_size * style.line_height)
        entry_height := cfg.name_height + text_height + cfg.entry_padding * 2
        
        entry_rect := v2.Rect{
            scroll_rect.x + cfg.entry_padding,
            y,
            scroll_rect.w - cfg.entry_padding * 2,
            entry_height,
        }
        
        // Only render if visible
        if entry_rect.y + entry_rect.h >= scroll_rect.y && entry_rect.y <= scroll_rect.y + scroll_rect.h {
            // Entry background
            v2.push_rounded_rect(ctx, entry_rect, style.corner_radius * 0.5, v2.color_scale(style.bg_color, 0.8))
            
            // Speaker name
            if entry.speaker != "" {
                name_rect := v2.Rect{
                    entry_rect.x + cfg.entry_padding,
                    entry_rect.y + cfg.entry_padding,
                    entry_rect.w - cfg.entry_padding * 2,
                    cfg.name_height,
                }
                v2.push_text(ctx, name_rect, entry.speaker, name_style.font_id, name_style.font_size, ctx.theme.colors.accent, {.Start, .Center})
            }
            
            // Text
            text_rect := v2.Rect{
                entry_rect.x + cfg.entry_padding,
                entry_rect.y + cfg.name_height + cfg.entry_padding,
                entry_rect.w - cfg.entry_padding * 2,
                text_height,
            }
            v2.push_text_wrapped(ctx, text_rect, entry.text, style.font_id, style.font_size, style.fg_color, style.font_size * style.line_height)
            
            // Voice replay button
            if cfg.show_voice_btn && entry.voice_id > 0 {
                btn_size: f32 = 24
                btn_rect := v2.Rect{
                    entry_rect.x + entry_rect.w - cfg.entry_padding - btn_size,
                    entry_rect.y + cfg.entry_padding,
                    btn_size,
                    btn_size,
                }
                
                hovered := v2.rect_contains(btn_rect, ctx.input.mouse_pos)
                btn_color := ctx.theme.colors.accent
                if hovered {
                    btn_color = ctx.theme.colors.accent_hover
                    if ctx.input.mouse_pressed {
                        voice_id = entry.voice_id
                    }
                }
                
                v2.push_rounded_rect(ctx, btn_rect, btn_size / 2, btn_color)
                // Simple play icon (triangle)
                p1 := v2.Vec2{btn_rect.x + 8, btn_rect.y + 6}
                p2 := v2.Vec2{btn_rect.x + 8, btn_rect.y + 18}
                p3 := v2.Vec2{btn_rect.x + 18, btn_rect.y + 12}
                v2.push_line(ctx, p1, p2, 2, ctx.theme.colors.accent_fg)
                v2.push_line(ctx, p2, p3, 2, ctx.theme.colors.accent_fg)
                v2.push_line(ctx, p3, p1, 2, ctx.theme.colors.accent_fg)
            }
        }
        
        y += entry_height + cfg.entry_gap
    }
    
    v2.pop_scissor(ctx)
    v2.ui_input_scope_pop(ctx)
    
    return voice_id, close
}

// Clear all entries
backlog_clear :: proc(state: ^Backlog_State) {
    for &entry in state.entries {
        if entry.speaker != "" do delete(entry.speaker)
        if entry.text != "" do delete(entry.text)
    }
    clear(&state.entries)
    state.scroll_y = 0
}
