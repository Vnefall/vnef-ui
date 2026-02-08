package widgets

import v2 "../"

//
// TABS - Tabbed interface for settings, menus
//

Tab_Item :: struct {
    id:     string,
    label:  string,
    icon:   int,  // 0 = no icon
}

Tab_Config :: struct {
    style:          Maybe(v2.Style),
    tab_height:     f32,
    tab_min_width:  f32,
    indicator_height: f32,
    gap:            f32,
}

Tab_Result :: struct {
    selected_index: int,
    changed:        bool,
}

tabs :: proc(
    ctx: ^v2.UI_Context,
    rect: v2.Rect,
    items: []Tab_Item,
    selected: int,
    config: Tab_Config = {},
) -> Tab_Result {
    cfg := config
    if cfg.tab_height <= 0 do cfg.tab_height = 40
    if cfg.tab_min_width <= 0 do cfg.tab_min_width = 80
    if cfg.indicator_height <= 0 do cfg.indicator_height = 3
    if cfg.gap <= 0 do cfg.gap = 4
    
    style := cfg.style.? or_else ctx.theme.button
    result := Tab_Result{selected_index = selected, changed = false}
    
    if len(items) == 0 do return result
    
    // Calculate tab widths
    total_gap := f32(len(items) - 1) * cfg.gap
    available_w := rect.w - total_gap
    tab_w := max(available_w / f32(len(items)), cfg.tab_min_width)
    
    // Draw tab bar background
    v2.push_rect(ctx, rect, ctx.theme.colors.bg_secondary)
    
    // Draw tabs
    x := rect.x
    for i := 0; i < len(items); i += 1 {
        item := items[i]
        
        tab_rect := v2.Rect{x, rect.y, tab_w, cfg.tab_height}
        
        is_selected := i == selected
        hovered := v2.rect_contains(tab_rect, ctx.input.mouse_pos)
        
        // Tab background
        if is_selected {
            v2.push_rect(ctx, tab_rect, ctx.theme.colors.bg_primary)
        } else if hovered {
            v2.push_rect(ctx, tab_rect, ctx.theme.colors.bg_tertiary)
        }
        
        // Tab label
        label_color := is_selected ? ctx.theme.colors.accent : style.fg_color
        if hovered && !is_selected do label_color = ctx.theme.colors.fg_primary
        
        v2.push_text(ctx, tab_rect, item.label, style.font_id, style.font_size, label_color, {.Center, .Center})
        
        // Selection indicator
        if is_selected {
            indicator_rect := v2.Rect{
                tab_rect.x,
                tab_rect.y + tab_rect.h - cfg.indicator_height,
                tab_rect.w,
                cfg.indicator_height,
            }
            v2.push_rect(ctx, indicator_rect, ctx.theme.colors.accent)
        }
        
        // Click handling
        if hovered && ctx.input.mouse_pressed {
            result.selected_index = i
            result.changed = i != selected
        }
        
        x += tab_w + cfg.gap
    }
    
    return result
}

//
// DROPDOWN - Select from list
//

Dropdown_State :: struct {
    open:           bool,
    scroll_y:       f32,
    focused_index:  int,
}

Dropdown_Config :: struct {
    placeholder:    string,
    max_visible:    int,
    style:          Maybe(v2.Style),
}

Dropdown_Result :: struct {
    selected_index: int,
    changed:        bool,
}

dropdown :: proc(
    ctx: ^v2.UI_Context,
    rect: v2.Rect,
    items: []string,
    selected: int,
    state: ^Dropdown_State,
    config: Dropdown_Config = {},
) -> Dropdown_Result {
    cfg := config
    if cfg.max_visible <= 0 do cfg.max_visible = 5
    
    style := cfg.style.? or_else ctx.theme.input
    result := Dropdown_Result{selected_index = selected, changed = false}
    
    hovered := v2.rect_contains(rect, ctx.input.mouse_pos)
    
    // Draw main button
    bg_color := style.bg_color
    if hovered do bg_color = v2.color_scale(bg_color, 1.1)
    
    v2.push_rounded_rect(ctx, rect, style.corner_radius, bg_color)
    v2.push_border(ctx, rect, style.corner_radius, 1, style.border_color)
    
    // Display text
    display := cfg.placeholder
    if selected >= 0 && selected < len(items) {
        display = items[selected]
    }
    
    text_rect := v2.Rect{rect.x + 12, rect.y, rect.w - 36, rect.h}
    v2.push_text(ctx, text_rect, display, style.font_id, style.font_size, style.fg_color, {.Start, .Center})
    
    // Arrow indicator
    arrow_rect := v2.Rect{rect.x + rect.w - 24, rect.y, 24, rect.h}
    arrow := state.open ? "▲" : "▼"
    v2.push_text(ctx, arrow_rect, arrow, style.font_id, style.font_size * 0.7, style.fg_color, {.Center, .Center})
    
    // Toggle on click
    if hovered && ctx.input.mouse_pressed {
        state.open = !state.open
        if state.open {
            state.focused_index = selected
        }
    }
    
    // Draw dropdown list when open
    if state.open {
        item_h := rect.h
        visible := min(cfg.max_visible, len(items))
        list_h := f32(visible) * item_h
        
        list_rect := v2.Rect{
            rect.x,
            rect.y + rect.h + 2,
            rect.w,
            list_h,
        }
        
        // Background
        v2.push_rounded_rect(ctx, list_rect, style.corner_radius, style.bg_color)
        v2.push_border(ctx, list_rect, style.corner_radius, 1, style.border_color)
        
        // Scissor for scrolling
        v2.push_scissor(ctx, list_rect)
        
        y := list_rect.y - state.scroll_y
        for i := 0; i < len(items); i += 1 {
            item_rect := v2.Rect{list_rect.x, y, list_rect.w, item_h}
            
            if item_rect.y + item_rect.h >= list_rect.y && item_rect.y <= list_rect.y + list_rect.h {
                item_hovered := v2.rect_contains(item_rect, ctx.input.mouse_pos)
                is_focused := i == state.focused_index
                
                if item_hovered || is_focused {
                    v2.push_rect(ctx, item_rect, ctx.theme.colors.accent_bg)
                    state.focused_index = i
                }
                
                v2.push_text(ctx, v2.Rect{item_rect.x + 12, item_rect.y, item_rect.w - 24, item_rect.h},
                    items[i], style.font_id, style.font_size, style.fg_color, {.Start, .Center})
                
                if item_hovered && ctx.input.mouse_pressed {
                    result.selected_index = i
                    result.changed = i != selected
                    state.open = false
                }
            }
            
            y += item_h
        }
        
        v2.pop_scissor(ctx)
        
        // Scroll handling
        if v2.rect_contains(list_rect, ctx.input.mouse_pos) {
            state.scroll_y -= ctx.input.scroll.y * 20
            max_scroll := f32(len(items)) * item_h - list_h
            if max_scroll < 0 do max_scroll = 0
            state.scroll_y = v2.clamp(state.scroll_y, 0, max_scroll)
        }
        
        // Close on outside click
        if ctx.input.mouse_pressed && !v2.rect_contains(rect, ctx.input.mouse_pos) && !v2.rect_contains(list_rect, ctx.input.mouse_pos) {
            state.open = false
        }
        
        // Keyboard nav
        if ctx.input.nav_down {
            state.focused_index = min(state.focused_index + 1, len(items) - 1)
        }
        if ctx.input.nav_up {
            state.focused_index = max(state.focused_index - 1, 0)
        }
        if ctx.input.nav_confirm {
            result.selected_index = state.focused_index
            result.changed = state.focused_index != selected
            state.open = false
        }
        if ctx.input.nav_cancel {
            state.open = false
        }
    }
    
    return result
}

//
// RADIO GROUP - Single selection from options
//

Radio_Config :: struct {
    layout:     v2.Layout_Mode,  // .Row or .Column
    gap:        f32,
    style:      Maybe(v2.Style),
}

Radio_Result :: struct {
    selected_index: int,
    changed:        bool,
}

radio_group :: proc(
    ctx: ^v2.UI_Context,
    rect: v2.Rect,
    options: []string,
    selected: int,
    config: Radio_Config = {},
) -> Radio_Result {
    cfg := config
    if cfg.gap <= 0 do cfg.gap = 8
    
    style := cfg.style.? or_else ctx.theme.toggle
    result := Radio_Result{selected_index = selected, changed = false}
    
    is_row := cfg.layout == .Row
    
    item_count := len(options)
    if item_count == 0 do return result
    
    // Calculate item size
    item_w, item_h: f32
    if is_row {
        item_w = (rect.w - f32(item_count - 1) * cfg.gap) / f32(item_count)
        item_h = rect.h
    } else {
        item_w = rect.w
        item_h = (rect.h - f32(item_count - 1) * cfg.gap) / f32(item_count)
    }
    
    x, y := rect.x, rect.y
    
    for i := 0; i < item_count; i += 1 {
        item_rect := v2.Rect{x, y, item_w, item_h}
        
        is_selected := i == selected
        hovered := v2.rect_contains(item_rect, ctx.input.mouse_pos)
        
        // Radio circle
        radio_size: f32 = min(item_h * 0.6, 20)
        radio_rect := v2.Rect{
            item_rect.x,
            item_rect.y + (item_rect.h - radio_size) / 2,
            radio_size,
            radio_size,
        }
        
        // Outer circle
        circle_color := style.border_color
        if hovered do circle_color = ctx.theme.colors.accent
        v2.push_rounded_rect(ctx, radio_rect, radio_size / 2, ctx.theme.colors.bg_secondary)
        v2.push_border(ctx, radio_rect, radio_size / 2, 2, circle_color)
        
        // Inner dot for selected
        if is_selected {
            dot_size := radio_size * 0.5
            dot_rect := v2.Rect{
                radio_rect.x + (radio_size - dot_size) / 2,
                radio_rect.y + (radio_size - dot_size) / 2,
                dot_size,
                dot_size,
            }
            v2.push_rounded_rect(ctx, dot_rect, dot_size / 2, ctx.theme.colors.accent)
        }
        
        // Label
        label_rect := v2.Rect{
            radio_rect.x + radio_size + 8,
            item_rect.y,
            item_rect.w - radio_size - 8,
            item_rect.h,
        }
        v2.push_text(ctx, label_rect, options[i], style.font_id, style.font_size, style.fg_color, {.Start, .Center})
        
        // Click handling
        if hovered && ctx.input.mouse_pressed {
            result.selected_index = i
            result.changed = i != selected
        }
        
        if is_row {
            x += item_w + cfg.gap
        } else {
            y += item_h + cfg.gap
        }
    }
    
    return result
}

//
// SCROLLABLE LIST
//

List_State :: struct {
    scroll_y:       f32,
    selected_index: int,
}

List_Config :: struct {
    item_height:    f32,
    selectable:     bool,
    style:          Maybe(v2.Style),
}

List_Result :: struct {
    selected_index: int,
    clicked_index:  int,
}

scrollable_list :: proc(
    ctx: ^v2.UI_Context,
    rect: v2.Rect,
    items: []string,
    state: ^List_State,
    config: List_Config = {},
) -> List_Result {
    cfg := config
    if cfg.item_height <= 0 do cfg.item_height = 36
    
    style := cfg.style.? or_else ctx.theme.panel
    
    result := List_Result{
        selected_index = state.selected_index,
        clicked_index = -1,
    }
    
    // Background
    v2.push_rounded_rect(ctx, rect, style.corner_radius, style.bg_color)
    
    content_h := f32(len(items)) * cfg.item_height
    max_scroll := content_h - rect.h
    if max_scroll < 0 do max_scroll = 0
    
    // Handle scrolling
    if v2.rect_contains(rect, ctx.input.mouse_pos) {
        state.scroll_y -= ctx.input.scroll.y * 30
        state.scroll_y = v2.clamp(state.scroll_y, 0, max_scroll)
    }
    
    // Scissor
    v2.push_scissor(ctx, rect)
    
    y := rect.y - state.scroll_y
    
    for i := 0; i < len(items); i += 1 {
        item_rect := v2.Rect{rect.x, y, rect.w, cfg.item_height}
        
        // Only render visible items
        if item_rect.y + item_rect.h >= rect.y && item_rect.y <= rect.y + rect.h {
            hovered := v2.rect_contains(item_rect, ctx.input.mouse_pos)
            is_selected := cfg.selectable && i == state.selected_index
            
            if is_selected {
                v2.push_rect(ctx, item_rect, ctx.theme.colors.accent_bg)
            } else if hovered {
                v2.push_rect(ctx, item_rect, ctx.theme.colors.bg_tertiary)
            }
            
            text_rect := v2.Rect{item_rect.x + 12, item_rect.y, item_rect.w - 24, item_rect.h}
            v2.push_text(ctx, text_rect, items[i], style.font_id, style.font_size, style.fg_color, {.Start, .Center})
            
            if hovered && ctx.input.mouse_pressed {
                result.clicked_index = i
                if cfg.selectable {
                    state.selected_index = i
                    result.selected_index = i
                }
            }
        }
        
        y += cfg.item_height
    }
    
    v2.pop_scissor(ctx)
    
    // Scrollbar
    if max_scroll > 0 {
        bar_w: f32 = 6
        bar_rect := v2.Rect{
            rect.x + rect.w - bar_w - 2,
            rect.y + 2,
            bar_w,
            rect.h - 4,
        }
        
        // Track
        v2.push_rounded_rect(ctx, bar_rect, bar_w / 2, ctx.theme.colors.bg_tertiary)
        
        // Thumb
        visible_ratio := rect.h / content_h
        thumb_h := bar_rect.h * visible_ratio
        thumb_y := bar_rect.y + (state.scroll_y / max_scroll) * (bar_rect.h - thumb_h)
        
        thumb_rect := v2.Rect{bar_rect.x, thumb_y, bar_w, thumb_h}
        v2.push_rounded_rect(ctx, thumb_rect, bar_w / 2, ctx.theme.colors.fg_muted)
    }
    
    return result
}

// Helper
max :: proc(a, b: $T) -> T { return a > b ? a : b }
min :: proc(a, b: $T) -> T { return a < b ? a : b }
