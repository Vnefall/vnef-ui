package vneuiv2

//
// THEME SYSTEM - Configurable styling for the entire UI
//

Style :: struct {
    // Colors
    bg_color:           Color,
    fg_color:           Color,
    accent_color:       Color,
    border_color:       Color,
    
    // Borders
    border_width:       f32,
    corner_radius:      f32,
    
    // Typography
    font_id:            int,
    font_size:          f32,
    line_height:        f32,
    text_align:         Align2,
    
    // Spacing
    padding:            Insets,
    
    // Effects
    shadow_enabled:     bool,
    shadow_color:       Color,
    shadow_offset:      Vec2,
    shadow_blur:        f32,
    
    // States
    hover_brightness:   f32,
    press_brightness:   f32,
    disabled_opacity:   f32,
}

Theme :: struct {
    // Base colors
    colors: Theme_Colors,
    
    // Typography scale
    font_id:            int,
    font_size_xs:       f32,
    font_size_sm:       f32,
    font_size_md:       f32,
    font_size_lg:       f32,
    font_size_xl:       f32,
    font_size_2xl:      f32,
    line_height:        f32,
    
    // Spacing scale
    spacing_xs:         f32,
    spacing_sm:         f32,
    spacing_md:         f32,
    spacing_lg:         f32,
    spacing_xl:         f32,
    
    // Borders
    border_width:       f32,
    radius_sm:          f32,
    radius_md:          f32,
    radius_lg:          f32,
    radius_full:        f32,  // For pills/circles
    
    // Shadows
    shadow_sm:          Shadow,
    shadow_md:          Shadow,
    shadow_lg:          Shadow,
    
    // Animation
    anim_fast:          f32,
    anim_normal:        f32,
    anim_slow:          f32,
    
    // Component-specific
    button:             Style,
    panel:              Style,
    input:              Style,
    label:              Style,
    toggle:             Style,
}

Theme_Colors :: struct {
    // Background
    bg_primary:         Color,
    bg_secondary:       Color,
    bg_tertiary:        Color,
    
    // Foreground
    fg_primary:         Color,
    fg_secondary:       Color,
    fg_muted:           Color,
    
    // Accent
    accent:             Color,
    accent_hover:       Color,
    accent_fg:          Color,
    accent_bg:          Color,  // Light background for accent
    
    // Semantic
    success:            Color,
    success_fg:         Color,
    warning:            Color,
    warning_fg:         Color,
    error:              Color,
    error_fg:           Color,
    info:               Color,
    info_fg:            Color,
    
    // Border
    border:             Color,
    border_focus:       Color,
    
    // Overlay
    overlay:            Color,
}

Shadow :: struct {
    color:              Color,
    offset:             Vec2,
    blur:               f32,
}

//
// DEFAULT THEME
//

theme_default :: proc() -> Theme {
    colors := Theme_Colors{
        // Dark theme
        bg_primary   = color_rgba8(24, 24, 28, 255),
        bg_secondary = color_rgba8(36, 36, 42, 255),
        bg_tertiary  = color_rgba8(48, 48, 56, 255),
        
        fg_primary   = color_rgba8(240, 240, 245, 255),
        fg_secondary = color_rgba8(180, 180, 190, 255),
        fg_muted     = color_rgba8(120, 120, 130, 255),
        
        accent       = color_rgba8(100, 180, 255, 255),
        accent_hover = color_rgba8(130, 200, 255, 255),
        accent_fg    = color_rgba8(24, 24, 28, 255),
        accent_bg    = color_rgba8(100, 180, 255, 40),
        
        success      = color_rgba8(80, 200, 120, 255),
        success_fg   = color_rgba8(24, 24, 28, 255),
        warning      = color_rgba8(240, 180, 80, 255),
        warning_fg   = color_rgba8(24, 24, 28, 255),
        error        = color_rgba8(240, 80, 80, 255),
        error_fg     = color_rgba8(255, 255, 255, 255),
        info         = color_rgba8(100, 180, 255, 255),
        info_fg      = color_rgba8(24, 24, 28, 255),
        
        border       = color_rgba8(60, 60, 70, 255),
        border_focus = color_rgba8(100, 180, 255, 255),
        
        overlay      = color_rgba8(0, 0, 0, 180),
    }
    
    return Theme{
        colors = colors,
        
        font_id      = 0,
        font_size_xs = 12,
        font_size_sm = 14,
        font_size_md = 16,
        font_size_lg = 20,
        font_size_xl = 24,
        font_size_2xl= 32,
        line_height  = 1.4,
        
        spacing_xs   = 4,
        spacing_sm   = 8,
        spacing_md   = 16,
        spacing_lg   = 24,
        spacing_xl   = 32,
        
        border_width = 1,
        radius_sm    = 4,
        radius_md    = 8,
        radius_lg    = 12,
        radius_full  = 9999,
        
        shadow_sm = Shadow{
            color  = color_rgba8(0, 0, 0, 60),
            offset = {0, 1},
            blur   = 2,
        },
        shadow_md = Shadow{
            color  = color_rgba8(0, 0, 0, 80),
            offset = {0, 2},
            blur   = 4,
        },
        shadow_lg = Shadow{
            color  = color_rgba8(0, 0, 0, 100),
            offset = {0, 4},
            blur   = 8,
        },
        
        anim_fast   = 0.1,
        anim_normal = 0.2,
        anim_slow   = 0.3,
        
        button = Style{
            bg_color         = colors.bg_tertiary,
            fg_color         = colors.fg_primary,
            accent_color     = colors.accent,
            border_color     = colors.border,
            border_width     = 0,
            corner_radius    = 8,
            font_id          = 0,
            font_size        = 16,
            line_height      = 1.4,
            text_align       = {.Center, .Center},
            padding          = {10, 16, 10, 16},
            shadow_enabled   = false,
            shadow_color     = color_rgba8(0, 0, 0, 60),
            shadow_offset    = {0, 2},
            shadow_blur      = 4,
            hover_brightness = 1.1,
            press_brightness = 0.9,
            disabled_opacity = 0.5,
        },
        
        panel = Style{
            bg_color         = colors.bg_secondary,
            fg_color         = colors.fg_primary,
            accent_color     = colors.accent,
            border_color     = colors.border,
            border_width     = 1,
            corner_radius    = 12,
            font_id          = 0,
            font_size        = 16,
            line_height      = 1.4,
            text_align       = {.Start, .Start},
            padding          = {16, 16, 16, 16},
            shadow_enabled   = true,
            shadow_color     = color_rgba8(0, 0, 0, 80),
            shadow_offset    = {0, 4},
            shadow_blur      = 8,
            hover_brightness = 1.0,
            press_brightness = 1.0,
            disabled_opacity = 0.5,
        },
        
        input = Style{
            bg_color         = colors.bg_primary,
            fg_color         = colors.fg_primary,
            accent_color     = colors.accent,
            border_color     = colors.border,
            border_width     = 1,
            corner_radius    = 6,
            font_id          = 0,
            font_size        = 16,
            line_height      = 1.4,
            text_align       = {.Start, .Center},
            padding          = {8, 12, 8, 12},
            shadow_enabled   = false,
            shadow_color     = {},
            shadow_offset    = {},
            shadow_blur      = 0,
            hover_brightness = 1.0,
            press_brightness = 1.0,
            disabled_opacity = 0.5,
        },
        
        label = Style{
            bg_color         = {},
            fg_color         = colors.fg_primary,
            accent_color     = colors.accent,
            border_color     = {},
            border_width     = 0,
            corner_radius    = 0,
            font_id          = 0,
            font_size        = 16,
            line_height      = 1.4,
            text_align       = {.Start, .Center},
            padding          = {},
            shadow_enabled   = false,
            shadow_color     = {},
            shadow_offset    = {},
            shadow_blur      = 0,
            hover_brightness = 1.0,
            press_brightness = 1.0,
            disabled_opacity = 0.5,
        },
        
        toggle = Style{
            bg_color         = colors.bg_tertiary,
            fg_color         = colors.fg_primary,
            accent_color     = colors.accent,
            border_color     = colors.border,
            border_width     = 1,
            corner_radius    = 4,
            font_id          = 0,
            font_size        = 16,
            line_height      = 1.4,
            text_align       = {.Start, .Center},
            padding          = {4, 8, 4, 8},
            shadow_enabled   = false,
            shadow_color     = {},
            shadow_offset    = {},
            shadow_blur      = 0,
            hover_brightness = 1.1,
            press_brightness = 0.9,
            disabled_opacity = 0.5,
        },
    }
}

//
// LIGHT THEME
//

theme_light :: proc() -> Theme {
    colors := Theme_Colors{
        bg_primary   = color_rgba8(255, 255, 255, 255),
        bg_secondary = color_rgba8(245, 245, 248, 255),
        bg_tertiary  = color_rgba8(235, 235, 240, 255),
        
        fg_primary   = color_rgba8(24, 24, 28, 255),
        fg_secondary = color_rgba8(80, 80, 90, 255),
        fg_muted     = color_rgba8(140, 140, 150, 255),
        
        accent       = color_rgba8(60, 140, 255, 255),
        accent_hover = color_rgba8(80, 160, 255, 255),
        accent_fg    = color_rgba8(255, 255, 255, 255),
        accent_bg    = color_rgba8(60, 140, 255, 40),
        
        success      = color_rgba8(50, 180, 100, 255),
        success_fg   = color_rgba8(255, 255, 255, 255),
        warning      = color_rgba8(230, 160, 50, 255),
        warning_fg   = color_rgba8(24, 24, 28, 255),
        error        = color_rgba8(220, 60, 60, 255),
        error_fg     = color_rgba8(255, 255, 255, 255),
        info         = color_rgba8(60, 140, 255, 255),
        info_fg      = color_rgba8(255, 255, 255, 255),
        
        border       = color_rgba8(210, 210, 220, 255),
        border_focus = color_rgba8(60, 140, 255, 255),
        
        overlay      = color_rgba8(0, 0, 0, 120),
    }
    
    theme := theme_default()
    theme.colors = colors
    
    // Update component styles
    theme.button.bg_color = colors.bg_tertiary
    theme.button.fg_color = colors.fg_primary
    theme.button.border_color = colors.border
    
    theme.panel.bg_color = colors.bg_secondary
    theme.panel.fg_color = colors.fg_primary
    theme.panel.border_color = colors.border
    
    theme.input.bg_color = colors.bg_primary
    theme.input.fg_color = colors.fg_primary
    theme.input.border_color = colors.border
    
    theme.label.fg_color = colors.fg_primary
    
    return theme
}

//
// STYLE HELPERS
//

style_push :: proc(ctx: ^UI_Context, style: Style) {
    append(&ctx.style_stack, style)
}

style_pop :: proc(ctx: ^UI_Context) {
    if len(ctx.style_stack) > 0 {
        pop(&ctx.style_stack)
    }
}

style_current :: proc(ctx: ^UI_Context, default: Style) -> Style {
    if len(ctx.style_stack) > 0 {
        return ctx.style_stack[len(ctx.style_stack) - 1]
    }
    return default
}

style_for_state :: proc(style: Style, state: Widget_State) -> Style {
    result := style
    
    switch state {
    case .Hovered:
        result.bg_color = color_scale(style.bg_color, style.hover_brightness)
    case .Pressed:
        result.bg_color = color_scale(style.bg_color, style.press_brightness)
    case .Disabled:
        result.bg_color = color_alpha(style.bg_color, style.bg_color.a * style.disabled_opacity)
        result.fg_color = color_alpha(style.fg_color, style.fg_color.a * style.disabled_opacity)
    case .Focused:
        result.border_color = style.accent_color
    case .Normal:
        // No changes
    }
    
    return result
}
