package vn

import v2 "../"
import "core:fmt"

//
// CG GALLERY - Image gallery for collected CGs
//

CG_Item :: struct {
    id:         int,
    image_id:   int,
    thumbnail_id: int,
    unlocked:   bool,
    title:      string,
}

CG_Gallery_State :: struct {
    page:           int,
    selected_index: int,
    viewing:        bool,    // Full-screen view mode
    zoom:           f32,
    pan:            v2.Vec2,
}

CG_Gallery_Config :: struct {
    cols:           int,
    rows:           int,
    thumbnail_size: f32,
    gap:            f32,
    padding:        f32,
    locked_color:   v2.Color,
    style:          Maybe(v2.Style),
}

CG_Gallery_Result :: struct {
    selected_id:    int,
    page_changed:   bool,
    close_requested: bool,
}

cg_gallery_config_default :: proc() -> CG_Gallery_Config {
    return CG_Gallery_Config{
        cols = 4,
        rows = 3,
        thumbnail_size = 0,  // Auto-calculate
        gap = 12,
        padding = 24,
        locked_color = v2.color_rgba8(40, 40, 45, 255),
        style = nil,
    }
}

// Render CG gallery
cg_gallery :: proc(
    ctx: ^v2.UI_Context,
    bounds: v2.Rect,
    items: []CG_Item,
    state: ^CG_Gallery_State,
    config: CG_Gallery_Config = {},
) -> CG_Gallery_Result {
    cfg := config
    if cfg.cols <= 0 do cfg.cols = 4
    if cfg.rows <= 0 do cfg.rows = 3
    if cfg.gap <= 0 do cfg.gap = 12
    if cfg.padding <= 0 do cfg.padding = 24
    
    result := CG_Gallery_Result{}
    
    style := cfg.style.? or_else ctx.theme.panel
    
    items_per_page := cfg.cols * cfg.rows
    total_pages := (len(items) + items_per_page - 1) / items_per_page
    if total_pages <= 0 do total_pages = 1
    
    // Clamp page
    if state.page < 0 do state.page = 0
    if state.page >= total_pages do state.page = total_pages - 1
    
    // Full-screen view mode
    if state.viewing {
        result.close_requested = cg_viewer(ctx, bounds, items, state)
        return result
    }
    
    // Draw overlay
    v2.push_rect(ctx, bounds, ctx.theme.colors.overlay)
    v2.ui_input_scope_push(ctx, bounds)
    
    // Close on ESC
    if ctx.input.nav_cancel || ctx.input.key_escape {
        result.close_requested = true
    }
    
    // Main panel
    margin := ctx.theme.spacing_xl
    panel_rect := v2.Rect{
        bounds.x + margin,
        bounds.y + margin,
        bounds.w - margin * 2,
        bounds.h - margin * 2,
    }
    
    v2.push_rounded_rect(ctx, panel_rect, style.corner_radius, style.bg_color)
    
    // Header
    header_height: f32 = 56
    header_rect := v2.Rect{panel_rect.x, panel_rect.y, panel_rect.w, header_height}
    
    // Title
    title_rect := v2.Rect{header_rect.x + cfg.padding, header_rect.y, header_rect.w - cfg.padding * 2, header_height}
    v2.push_text(ctx, title_rect, "Gallery", style.font_id, ctx.theme.font_size_xl, style.fg_color, {.Center, .Center})
    
    // Progress counter
    unlocked_count := 0
    for item in items {
        if item.unlocked do unlocked_count += 1
    }
    
    progress_text := fmt.tprintf("%d / %d", unlocked_count, len(items))
    progress_rect := v2.Rect{
        header_rect.x + header_rect.w - cfg.padding - 80,
        header_rect.y,
        80,
        header_height,
    }
    v2.push_text(ctx, progress_rect, progress_text, style.font_id, style.font_size, ctx.theme.colors.fg_secondary, {.End, .Center})
    
    // Separator
    sep_rect := v2.Rect{panel_rect.x + cfg.padding, header_rect.y + header_rect.h, panel_rect.w - cfg.padding * 2, 1}
    v2.push_rect(ctx, sep_rect, ctx.theme.colors.border)
    
    // Grid area
    footer_height: f32 = 48
    grid_rect := v2.Rect{
        panel_rect.x + cfg.padding,
        header_rect.y + header_rect.h + cfg.padding,
        panel_rect.w - cfg.padding * 2,
        panel_rect.h - header_height - footer_height - cfg.padding * 2,
    }
    
    // Calculate thumbnail size
    thumb_size := cfg.thumbnail_size
    if thumb_size <= 0 {
        available_w := grid_rect.w - cfg.gap * f32(cfg.cols - 1)
        available_h := grid_rect.h - cfg.gap * f32(cfg.rows - 1)
        thumb_size = min(available_w / f32(cfg.cols), available_h / f32(cfg.rows))
    }
    
    // Center the grid
    grid_w := f32(cfg.cols) * thumb_size + f32(cfg.cols - 1) * cfg.gap
    grid_h := f32(cfg.rows) * thumb_size + f32(cfg.rows - 1) * cfg.gap
    grid_x := grid_rect.x + (grid_rect.w - grid_w) / 2
    grid_y := grid_rect.y + (grid_rect.h - grid_h) / 2
    
    // Render thumbnails
    start_idx := state.page * items_per_page
    
    for i := 0; i < items_per_page; i += 1 {
        item_idx := start_idx + i
        if item_idx >= len(items) do break
        
        item := items[item_idx]
        
        col := i % cfg.cols
        row := i / cfg.cols
        
        thumb_rect := v2.Rect{
            grid_x + f32(col) * (thumb_size + cfg.gap),
            grid_y + f32(row) * (thumb_size + cfg.gap),
            thumb_size,
            thumb_size,
        }
        
        hovered := v2.rect_contains(thumb_rect, ctx.input.mouse_pos)
        
        if item.unlocked {
            // Draw thumbnail
            v2.push_image(ctx, thumb_rect, item.thumbnail_id, v2.color(1, 1, 1, 1))
            
            // Hover effect
            if hovered {
                v2.push_border(ctx, thumb_rect, 4, 3, ctx.theme.colors.accent)
                
                if ctx.input.mouse_pressed {
                    state.selected_index = item_idx
                    state.viewing = true
                    state.zoom = 1
                    state.pan = {0, 0}
                    result.selected_id = item.id
                }
            }
        } else {
            // Locked placeholder
            v2.push_rounded_rect(ctx, thumb_rect, 4, cfg.locked_color)
            
            // Lock icon (simple X pattern)
            center := v2.Vec2{thumb_rect.x + thumb_size / 2, thumb_rect.y + thumb_size / 2}
            icon_size: f32 = 24
            v2.push_line(ctx, 
                {center.x - icon_size / 2, center.y - icon_size / 2},
                {center.x + icon_size / 2, center.y + icon_size / 2},
                2, ctx.theme.colors.fg_muted)
            v2.push_line(ctx,
                {center.x + icon_size / 2, center.y - icon_size / 2},
                {center.x - icon_size / 2, center.y + icon_size / 2},
                2, ctx.theme.colors.fg_muted)
        }
    }
    
    // Footer with pagination
    footer_rect := v2.Rect{
        panel_rect.x + cfg.padding,
        panel_rect.y + panel_rect.h - footer_height,
        panel_rect.w - cfg.padding * 2,
        footer_height,
    }
    
    // Page indicator
    page_text := fmt.tprintf("Page %d / %d", state.page + 1, total_pages)
    v2.push_text(ctx, footer_rect, page_text, style.font_id, style.font_size, style.fg_color, {.Center, .Center})
    
    // Navigation buttons
    btn_size: f32 = 36
    
    // Previous button
    if state.page > 0 {
        prev_rect := v2.Rect{footer_rect.x, footer_rect.y + (footer_height - btn_size) / 2, btn_size, btn_size}
        hovered := v2.rect_contains(prev_rect, ctx.input.mouse_pos)
        btn_color := ctx.theme.colors.bg_tertiary
        if hovered {
            btn_color = ctx.theme.colors.accent
            if ctx.input.mouse_pressed {
                state.page -= 1
                result.page_changed = true
            }
        }
        v2.push_rounded_rect(ctx, prev_rect, btn_size / 2, btn_color)
        // Left arrow
        v2.push_text(ctx, prev_rect, "<", style.font_id, style.font_size, style.fg_color, {.Center, .Center})
    }
    
    // Next button
    if state.page < total_pages - 1 {
        next_rect := v2.Rect{footer_rect.x + footer_rect.w - btn_size, footer_rect.y + (footer_height - btn_size) / 2, btn_size, btn_size}
        hovered := v2.rect_contains(next_rect, ctx.input.mouse_pos)
        btn_color := ctx.theme.colors.bg_tertiary
        if hovered {
            btn_color = ctx.theme.colors.accent
            if ctx.input.mouse_pressed {
                state.page += 1
                result.page_changed = true
            }
        }
        v2.push_rounded_rect(ctx, next_rect, btn_size / 2, btn_color)
        // Right arrow
        v2.push_text(ctx, next_rect, ">", style.font_id, style.font_size, style.fg_color, {.Center, .Center})
    }
    
    // Keyboard nav
    if ctx.input.nav_left && state.page > 0 {
        state.page -= 1
        result.page_changed = true
    }
    if ctx.input.nav_right && state.page < total_pages - 1 {
        state.page += 1
        result.page_changed = true
    }
    
    v2.ui_input_scope_pop(ctx)
    
    return result
}

// Full-screen CG viewer
cg_viewer :: proc(ctx: ^v2.UI_Context, bounds: v2.Rect, items: []CG_Item, state: ^CG_Gallery_State) -> bool {
    close := false
    
    // Black background
    v2.push_rect(ctx, bounds, v2.color(0, 0, 0, 1))
    
    v2.ui_input_scope_push(ctx, bounds)
    
    if state.selected_index < 0 || state.selected_index >= len(items) {
        close = true
        state.viewing = false
    } else {
        item := items[state.selected_index]
        
        // Draw full image
        img_rect := bounds
        // Apply zoom/pan would go here
        v2.push_image(ctx, img_rect, item.image_id, v2.color(1, 1, 1, 1))
        
        // Title overlay
        if item.title != "" {
            title_rect := v2.Rect{bounds.x, bounds.y + bounds.h - 48, bounds.w, 48}
            v2.push_rect(ctx, title_rect, v2.color_rgba8(0, 0, 0, 180))
            v2.push_text(ctx, title_rect, item.title, 0, ctx.theme.font_size_md, ctx.theme.colors.fg_primary, {.Center, .Center})
        }
    }
    
    // Close on click or ESC
    if ctx.input.mouse_pressed || ctx.input.nav_cancel || ctx.input.key_escape {
        close = true
        state.viewing = false
    }
    
    // Navigate between images with arrow keys
    if ctx.input.nav_left && state.selected_index > 0 {
        state.selected_index -= 1
        // Skip locked
        for state.selected_index > 0 && !items[state.selected_index].unlocked {
            state.selected_index -= 1
        }
    }
    if ctx.input.nav_right && state.selected_index < len(items) - 1 {
        state.selected_index += 1
        // Skip locked
        for state.selected_index < len(items) - 1 && !items[state.selected_index].unlocked {
            state.selected_index += 1
        }
    }
    
    v2.ui_input_scope_pop(ctx)
    
    return close
}

min :: proc(a, b: f32) -> f32 {
    return a < b ? a : b
}
