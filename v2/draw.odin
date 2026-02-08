package vneuiv2

import "core:strings"

//
// DRAW COMMANDS - Renderer-agnostic drawing primitives
//

push_rect :: proc(ctx: ^UI_Context, rect: Rect, color: Color) {
    append(&ctx.commands, Draw_Command{
        kind = .Rect,
        rect = rect,
        color = color,
        opacity = 1,
    })
}

push_rounded_rect :: proc(ctx: ^UI_Context, rect: Rect, radius: f32, color: Color) {
    append(&ctx.commands, Draw_Command{
        kind = .Rounded_Rect,
        rect = rect,
        radius = radius,
        color = color,
        opacity = 1,
    })
}

push_border :: proc(ctx: ^UI_Context, rect: Rect, radius, thickness: f32, color: Color) {
    append(&ctx.commands, Draw_Command{
        kind = .Border,
        rect = rect,
        radius = radius,
        thickness = thickness,
        color = color,
        opacity = 1,
    })
}

push_line :: proc(ctx: ^UI_Context, p0, p1: Vec2, thickness: f32, color: Color) {
    append(&ctx.commands, Draw_Command{
        kind = .Line,
        p0 = p0,
        p1 = p1,
        thickness = thickness,
        color = color,
        opacity = 1,
    })
}

push_text :: proc(ctx: ^UI_Context, rect: Rect, text: string, font_id: int, font_size: f32, color: Color, align: Align2) {
    append(&ctx.commands, Draw_Command{
        kind = .Text,
        rect = rect,
        text = strings.clone(text),
        font_id = font_id,
        font_size = font_size,
        color = color,
        align = align,
        opacity = 1,
    })
}

push_image :: proc(ctx: ^UI_Context, rect: Rect, image_id: int, color: Color) {
    append(&ctx.commands, Draw_Command{
        kind = .Image,
        rect = rect,
        image_id = image_id,
        color = color,
        uv0 = {0, 0},
        uv1 = {1, 1},
        opacity = 1,
    })
}

push_image_uv :: proc(ctx: ^UI_Context, rect: Rect, image_id: int, uv0, uv1: Vec2, color: Color) {
    append(&ctx.commands, Draw_Command{
        kind = .Image,
        rect = rect,
        image_id = image_id,
        color = color,
        uv0 = uv0,
        uv1 = uv1,
        opacity = 1,
    })
}

push_scissor :: proc(ctx: ^UI_Context, rect: Rect) {
    append(&ctx.commands, Draw_Command{
        kind = .Scissor_Push,
        rect = rect,
    })
}

pop_scissor :: proc(ctx: ^UI_Context) {
    append(&ctx.commands, Draw_Command{
        kind = .Scissor_Pop,
    })
}

//
// COLOR HELPERS
//

color :: proc(r, g, b, a: f32) -> Color {
    return Color{r, g, b, a}
}

color_rgba8 :: proc(r, g, b, a: u8) -> Color {
    return Color{
        r = f32(r) / 255.0,
        g = f32(g) / 255.0,
        b = f32(b) / 255.0,
        a = f32(a) / 255.0,
    }
}

color_hex :: proc(hex: u32) -> Color {
    return Color{
        r = f32((hex >> 24) & 0xFF) / 255.0,
        g = f32((hex >> 16) & 0xFF) / 255.0,
        b = f32((hex >> 8) & 0xFF) / 255.0,
        a = f32(hex & 0xFF) / 255.0,
    }
}

color_scale :: proc(c: Color, s: f32) -> Color {
    return Color{
        r = clamp(c.r * s, 0, 1),
        g = clamp(c.g * s, 0, 1),
        b = clamp(c.b * s, 0, 1),
        a = c.a,
    }
}

color_alpha :: proc(c: Color, a: f32) -> Color {
    return Color{c.r, c.g, c.b, a}
}

color_lerp :: proc(a, b: Color, t: f32) -> Color {
    return Color{
        r = lerp(a.r, b.r, t),
        g = lerp(a.g, b.g, t),
        b = lerp(a.b, b.b, t),
        a = lerp(a.a, b.a, t),
    }
}

//
// TEXT MEASUREMENT
//

measure_text :: proc(ctx: ^UI_Context, text: string, font_id: int, font_size: f32) -> f32 {
    if ctx.measure_text != nil {
        return ctx.measure_text(text, font_id, font_size)
    }
    // Fallback: approximate width
    return f32(len(text)) * font_size * 0.55
}

measure_text_height :: proc(ctx: ^UI_Context, text: string, font_id: int, font_size: f32, max_width: f32, line_height: f32) -> f32 {
    if max_width <= 0 do return line_height
    
    text_width := measure_text(ctx, text, font_id, font_size)
    if text_width <= max_width do return line_height
    
    lines := int(text_width / max_width) + 1
    return f32(lines) * line_height
}

//
// TEXT WRAPPING
//

push_text_wrapped :: proc(ctx: ^UI_Context, rect: Rect, text: string, font_id: int, font_size: f32, color: Color, line_height: f32) {
    if rect.w <= 0 do return
    
    // Simple word-wrap implementation
    words := strings.split(text, " ")
    defer delete(words)
    
    current_line: strings.Builder
    strings.builder_init(&current_line)
    defer strings.builder_destroy(&current_line)
    
    y := rect.y
    line_h := line_height
    if line_h <= 0 do line_h = font_size * 1.2
    
    for word in words {
        test_line := strings.clone(strings.to_string(current_line))
        defer delete(test_line)
        
        if len(test_line) > 0 {
            strings.write_string(&current_line, " ")
        }
        strings.write_string(&current_line, word)
        
        line_width := measure_text(ctx, strings.to_string(current_line), font_id, font_size)
        
        if line_width > rect.w && len(test_line) > 0 {
            // Flush current line
            line_rect := Rect{rect.x, y, rect.w, line_h}
            push_text(ctx, line_rect, test_line, font_id, font_size, color, {.Start, .Start})
            y += line_h
            
            // Start new line with current word
            strings.builder_reset(&current_line)
            strings.write_string(&current_line, word)
        }
    }
    
    // Flush remaining
    remaining := strings.to_string(current_line)
    if len(remaining) > 0 {
        line_rect := Rect{rect.x, y, rect.w, line_h}
        push_text(ctx, line_rect, remaining, font_id, font_size, color, {.Start, .Start})
    }
}
