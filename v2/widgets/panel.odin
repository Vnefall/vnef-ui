package widgets

import v2 "../"

//
// PANEL WIDGET
//

Panel_Config :: struct {
    style:      Maybe(v2.Style),
    layout:     v2.Layout_Mode,
    padding:    f32,
    gap:        f32,
}

panel_begin :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, config: Panel_Config = {}) {
    style := config.style.? or_else ctx.theme.panel
    
    padding := config.padding
    if padding <= 0 do padding = style.padding.top
    
    gap := config.gap
    if gap <= 0 do gap = ctx.theme.spacing_sm
    
    mode := config.layout
    if mode == {} do mode = .Column
    
    // Draw shadow
    if style.shadow_enabled {
        shadow_rect := v2.Rect{
            rect.x + style.shadow_offset.x,
            rect.y + style.shadow_offset.y,
            rect.w,
            rect.h,
        }
        v2.push_rounded_rect(ctx, shadow_rect, style.corner_radius, style.shadow_color)
    }
    
    // Draw background
    v2.push_rounded_rect(ctx, rect, style.corner_radius, style.bg_color)
    
    // Draw border
    if style.border_width > 0 {
        v2.push_border(ctx, rect, style.corner_radius, style.border_width, style.border_color)
    }
    
    // Push layout
    v2.layout_push(ctx, rect, mode, {padding, padding, padding, padding}, {gap, gap})
}

panel_end :: proc(ctx: ^v2.UI_Context) {
    v2.layout_pop(ctx)
}

// Convenience for simple panels
panel :: proc(ctx: ^v2.UI_Context, rect: v2.Rect) {
    style := ctx.theme.panel
    v2.push_rounded_rect(ctx, rect, style.corner_radius, style.bg_color)
}

//
// CARD WIDGET (Panel variant with header)
//

Card_Config :: struct {
    title:      string,
    style:      Maybe(v2.Style),
    padding:    f32,
    gap:        f32,
}

card_begin :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, config: Card_Config) {
    style := config.style.? or_else ctx.theme.panel
    
    padding := config.padding
    if padding <= 0 do padding = style.padding.top
    
    gap := config.gap
    if gap <= 0 do gap = ctx.theme.spacing_sm
    
    // Draw panel
    if style.shadow_enabled {
        shadow_rect := v2.Rect{
            rect.x + style.shadow_offset.x,
            rect.y + style.shadow_offset.y,
            rect.w,
            rect.h,
        }
        v2.push_rounded_rect(ctx, shadow_rect, style.corner_radius, style.shadow_color)
    }
    
    v2.push_rounded_rect(ctx, rect, style.corner_radius, style.bg_color)
    
    if style.border_width > 0 {
        v2.push_border(ctx, rect, style.corner_radius, style.border_width, style.border_color)
    }
    
    // Push layout
    v2.layout_push(ctx, rect, .Column, {padding, padding, padding, padding}, {gap, gap})
    
    // Draw title if set
    if config.title != "" {
        title_rect := v2.layout_next(ctx, 0, ctx.theme.font_size_lg)
        v2.push_text(ctx, title_rect, config.title, style.font_id, ctx.theme.font_size_lg, style.fg_color, {.Start, .Center})
        
        // Add separator
        sep_rect := v2.layout_next(ctx, 0, 1)
        v2.push_rect(ctx, sep_rect, ctx.theme.colors.border)
        
        v2.layout_space(ctx, gap)
    }
}

card_end :: proc(ctx: ^v2.UI_Context) {
    v2.layout_pop(ctx)
}

//
// MODAL OVERLAY
//

modal_overlay :: proc(ctx: ^v2.UI_Context, bounds: v2.Rect) {
    v2.push_rect(ctx, bounds, ctx.theme.colors.overlay)
}

modal_begin :: proc(ctx: ^v2.UI_Context, bounds: v2.Rect, rect: v2.Rect, config: Panel_Config = {}) {
    // Draw overlay
    modal_overlay(ctx, bounds)
    
    // Restrict input to modal
    v2.ui_input_scope_push(ctx, rect)
    
    // Draw panel
    panel_begin(ctx, rect, config)
}

modal_end :: proc(ctx: ^v2.UI_Context) {
    panel_end(ctx)
    v2.ui_input_scope_pop(ctx)
}
