package vneuiv2

//
// CONSTRAINT-BASED LAYOUT SYSTEM
//

// Resolve constraints to absolute rect
resolve_constraints :: proc(parent: Rect, constraints: Constraints) -> Rect {
    // Apply margin first
    available := Rect{
        x = parent.x + constraints.margin.left,
        y = parent.y + constraints.margin.top,
        w = parent.w - constraints.margin.left - constraints.margin.right,
        h = parent.h - constraints.margin.top - constraints.margin.bottom,
    }
    
    // Resolve size
    w := resolve_size(constraints.size.w, available.w)
    h := resolve_size(constraints.size.h, available.h)
    
    // Apply min/max
    if constraints.min_size.x > 0 && w < constraints.min_size.x do w = constraints.min_size.x
    if constraints.min_size.y > 0 && h < constraints.min_size.y do h = constraints.min_size.y
    if constraints.max_size.x > 0 && w > constraints.max_size.x do w = constraints.max_size.x
    if constraints.max_size.y > 0 && h > constraints.max_size.y do h = constraints.max_size.y
    
    // Resolve position based on anchor
    x := resolve_anchor_h(constraints.anchor.h, available, w) + constraints.offset.x
    y := resolve_anchor_v(constraints.anchor.v, available, h) + constraints.offset.y
    
    return Rect{x, y, w, h}
}

resolve_size :: proc(size: Size, available: f32) -> f32 {
    switch size.unit {
    case .Pixels:
        return size.value
    case .Percent:
        return available * (size.value / 100.0)
    case .Auto:
        return 0  // Content-based, needs to be set by caller
    case .Fill:
        return available
    case .Aspect:
        return 0  // Needs aspect ratio calculation
    }
    return 0
}

resolve_anchor_h :: proc(anchor: Anchor, parent: Rect, width: f32) -> f32 {
    switch anchor {
    case .None, .Start:
        return parent.x
    case .Center:
        return parent.x + (parent.w - width) / 2
    case .End:
        return parent.x + parent.w - width
    case .Stretch:
        return parent.x
    }
    return parent.x
}

resolve_anchor_v :: proc(anchor: Anchor, parent: Rect, height: f32) -> f32 {
    switch anchor {
    case .None, .Start:
        return parent.y
    case .Center:
        return parent.y + (parent.h - height) / 2
    case .End:
        return parent.y + parent.h - height
    case .Stretch:
        return parent.y
    }
    return parent.y
}

//
// LAYOUT FRAME OPERATIONS
//

layout_push :: proc(ctx: ^UI_Context, rect: Rect, mode: Layout_Mode, padding: Insets, gap: Vec2) {
    frame := Layout_Frame{
        rect         = rect,
        mode         = mode,
        cursor       = {rect.x + padding.left, rect.y + padding.top},
        gap          = gap,
        padding      = padding,
        scroll_offset= {0, 0},
        content_size = {0, 0},
        justify      = .Start,
        align_items  = .Start,
        wrap         = false,
        cols         = 1,
        rows         = 0,
        cell_size    = {0, 0},
        grid_index   = 0,
    }
    append(&ctx.layout_stack, frame)
}

layout_push_row :: proc(ctx: ^UI_Context, rect: Rect, padding: f32, gap: f32) {
    layout_push(ctx, rect, .Row, {padding, padding, padding, padding}, {gap, gap})
}

layout_push_column :: proc(ctx: ^UI_Context, rect: Rect, padding: f32, gap: f32) {
    layout_push(ctx, rect, .Column, {padding, padding, padding, padding}, {gap, gap})
}

layout_push_flex :: proc(ctx: ^UI_Context, rect: Rect, justify: Flex_Justify, align: Flex_Align, padding: f32, gap: f32) {
    layout_push(ctx, rect, .Flex, {padding, padding, padding, padding}, {gap, gap})
    if frame, ok := layout_current(ctx); ok {
        frame.justify = justify
        frame.align_items = align
    }
}

layout_push_grid :: proc(ctx: ^UI_Context, rect: Rect, cols: int, cell_w, cell_h: f32, padding: f32, gap: f32) {
    layout_push(ctx, rect, .Grid, {padding, padding, padding, padding}, {gap, gap})
    if frame, ok := layout_current(ctx); ok {
        frame.cols = cols
        frame.cell_size = {cell_w, cell_h}
    }
}

layout_pop :: proc(ctx: ^UI_Context) -> (Layout_Frame, bool) {
    if len(ctx.layout_stack) == 0 do return {}, false
    return pop(&ctx.layout_stack), true
}

layout_current :: proc(ctx: ^UI_Context) -> (^Layout_Frame, bool) {
    if len(ctx.layout_stack) == 0 do return nil, false
    return &ctx.layout_stack[len(ctx.layout_stack) - 1], true
}

//
// LAYOUT ITEM ALLOCATION
//

layout_next :: proc(ctx: ^UI_Context, w, h: f32) -> Rect {
    frame, ok := layout_current(ctx)
    if !ok do return {}
    
    inner_w := frame.rect.w - frame.padding.left - frame.padding.right
    inner_h := frame.rect.h - frame.padding.top - frame.padding.bottom
    
    rw := w
    rh := h
    
    rect := Rect{}
    
    switch frame.mode {
    case .Free:
        // Position at cursor, no auto-advance
        if rw <= 0 do rw = inner_w
        if rh <= 0 do rh = inner_h
        rect = Rect{frame.cursor.x, frame.cursor.y, rw, rh}
        
    case .Row:
        if rw <= 0 do rw = 0  // Auto width not supported, use explicit
        if rh <= 0 do rh = inner_h
        rect = Rect{frame.cursor.x, frame.cursor.y, rw, rh}
        frame.cursor.x += rw + frame.gap.x
        
    case .Column:
        if rw <= 0 do rw = inner_w
        if rh <= 0 do rh = 0  // Auto height not supported, use explicit
        rect = Rect{frame.cursor.x, frame.cursor.y, rw, rh}
        frame.cursor.y += rh + frame.gap.y
        
    case .Flex:
        // Flexbox layout
        if rw <= 0 do rw = 0
        if rh <= 0 do rh = inner_h
        rect = Rect{frame.cursor.x, frame.cursor.y, rw, rh}
        frame.cursor.x += rw + frame.gap.x
        
    case .Grid:
        cols := frame.cols
        if cols <= 0 do cols = 1
        
        col := frame.grid_index % cols
        row := frame.grid_index / cols
        
        cell_w := frame.cell_size.x
        cell_h := frame.cell_size.y
        if cell_w <= 0 do cell_w = inner_w / f32(cols) - frame.gap.x * f32(cols - 1) / f32(cols)
        if cell_h <= 0 do cell_h = inner_h
        
        if rw > 0 do cell_w = rw
        if rh > 0 do cell_h = rh
        
        base_x := frame.rect.x + frame.padding.left
        base_y := frame.rect.y + frame.padding.top - frame.scroll_offset.y
        
        rect = Rect{
            x = base_x + f32(col) * (cell_w + frame.gap.x),
            y = base_y + f32(row) * (cell_h + frame.gap.y),
            w = cell_w,
            h = cell_h,
        }
        frame.grid_index += 1
    }
    
    // Track content bounds
    right := rect.x + rect.w
    bottom := rect.y + rect.h
    if right > frame.content_size.x do frame.content_size.x = right
    if bottom > frame.content_size.y do frame.content_size.y = bottom
    
    return rect
}

layout_space :: proc(ctx: ^UI_Context, amount: f32) {
    frame, ok := layout_current(ctx)
    if !ok do return
    
    switch frame.mode {
    case .Row, .Flex:
        frame.cursor.x += amount
    case .Column:
        frame.cursor.y += amount
    case .Free, .Grid:
        // No-op
    }
}

layout_content_size :: proc(ctx: ^UI_Context) -> Vec2 {
    frame, ok := layout_current(ctx)
    if !ok do return {}
    
    origin_x := frame.rect.x + frame.padding.left
    origin_y := frame.rect.y + frame.padding.top
    
    return Vec2{
        frame.content_size.x - origin_x,
        frame.content_size.y - origin_y,
    }
}

//
// CONSTRAINT BUILDER HELPERS
//

// Centered in parent with fixed size
centered :: proc(width, height: f32) -> Constraints {
    c := constraints_default()
    c.anchor = {.Center, .Center}
    c.size = {size_px(width), size_px(height)}
    return c
}

// Fill parent with optional margin
fill :: proc(margin: f32 = 0) -> Constraints {
    c := constraints_default()
    c.anchor = {.Stretch, .Stretch}
    c.size = {size_fill(), size_fill()}
    c.margin = {margin, margin, margin, margin}
    return c
}

// Anchored to corner
top_left :: proc(width, height, margin: f32) -> Constraints {
    c := constraints_default()
    c.anchor = {.Start, .Start}
    c.size = {size_px(width), size_px(height)}
    c.margin = {margin, margin, margin, margin}
    return c
}

top_right :: proc(width, height, margin: f32) -> Constraints {
    c := constraints_default()
    c.anchor = {.End, .Start}
    c.size = {size_px(width), size_px(height)}
    c.margin = {margin, margin, margin, margin}
    return c
}

bottom_left :: proc(width, height, margin: f32) -> Constraints {
    c := constraints_default()
    c.anchor = {.Start, .End}
    c.size = {size_px(width), size_px(height)}
    c.margin = {margin, margin, margin, margin}
    return c
}

bottom_right :: proc(width, height, margin: f32) -> Constraints {
    c := constraints_default()
    c.anchor = {.End, .End}
    c.size = {size_px(width), size_px(height)}
    c.margin = {margin, margin, margin, margin}
    return c
}

// Bottom bar (full width, fixed height)
bottom_bar :: proc(height, margin: f32) -> Constraints {
    c := constraints_default()
    c.anchor = {.Stretch, .End}
    c.size = {size_fill(), size_px(height)}
    c.margin = {0, margin, margin, margin}
    return c
}

// Top bar (full width, fixed height)
top_bar :: proc(height, margin: f32) -> Constraints {
    c := constraints_default()
    c.anchor = {.Stretch, .Start}
    c.size = {size_fill(), size_px(height)}
    c.margin = {margin, margin, 0, margin}
    return c
}
