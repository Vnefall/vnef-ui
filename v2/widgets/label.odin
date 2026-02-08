package widgets

import v2 "../"

//
// LABEL WIDGET
//

Label_Config :: struct {
    text:       string,
    style:      Maybe(v2.Style),
    wrap:       bool,
    selectable: bool,
}

label :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, text: string) {
    label_config(ctx, rect, Label_Config{text = text})
}

label_layout :: proc(ctx: ^v2.UI_Context, text: string, w, h: f32) {
    rect := v2.layout_next(ctx, w, h)
    label(ctx, rect, text)
}

label_config :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, config: Label_Config) {
    style := config.style.? or_else ctx.theme.label
    
    if config.wrap {
        line_height := style.font_size * style.line_height
        v2.push_text_wrapped(ctx, rect, config.text, style.font_id, style.font_size, style.fg_color, line_height)
    } else {
        v2.push_text(ctx, rect, config.text, style.font_id, style.font_size, style.fg_color, style.text_align)
    }
}

//
// HEADING VARIANTS
//

heading_xl :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, text: string) {
    style := ctx.theme.label
    style.font_size = ctx.theme.font_size_xl
    v2.push_text(ctx, rect, text, style.font_id, style.font_size, style.fg_color, style.text_align)
}

heading_lg :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, text: string) {
    style := ctx.theme.label
    style.font_size = ctx.theme.font_size_lg
    v2.push_text(ctx, rect, text, style.font_id, style.font_size, style.fg_color, style.text_align)
}

heading_md :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, text: string) {
    style := ctx.theme.label
    style.font_size = ctx.theme.font_size_md
    v2.push_text(ctx, rect, text, style.font_id, style.font_size, style.fg_color, style.text_align)
}


// MUTED/SECONDARY TEXT


label_muted :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, text: string) {
    style := ctx.theme.label
    style.fg_color = ctx.theme.colors.fg_muted
    v2.push_text(ctx, rect, text, style.font_id, style.font_size, style.fg_color, style.text_align)
}

label_secondary :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, text: string) {
    style := ctx.theme.label
    style.fg_color = ctx.theme.colors.fg_secondary
    v2.push_text(ctx, rect, text, style.font_id, style.font_size, style.fg_color, style.text_align)
}

// SEPARATOR

separator :: proc(ctx: ^v2.UI_Context, rect: v2.Rect, vertical: bool = false) {
    color := ctx.theme.colors.border
    
    if vertical {
        line_rect := v2.Rect{
            rect.x + rect.w / 2 - 0.5,
            rect.y,
            1,
            rect.h,
        }
        v2.push_rect(ctx, line_rect, color)
    } else {
        line_rect := v2.Rect{
            rect.x,
            rect.y + rect.h / 2 - 0.5,
            rect.w,
            1,
        }
        v2.push_rect(ctx, line_rect, color)
    }
}

separator_layout :: proc(ctx: ^v2.UI_Context, height: f32 = 1, padding: f32 = 8) {
    rect := v2.layout_next(ctx, 0, height + padding * 2)
    separator(ctx, rect)
}


// SPACER


spacer :: proc(ctx: ^v2.UI_Context, size: f32) {
    v2.layout_space(ctx, size)
}
