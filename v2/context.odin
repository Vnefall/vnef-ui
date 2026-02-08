package vneuiv2

import "core:strings"

//
// UI CONTEXT - Central state for the UI system
//

UI_Context :: struct {
    // Input state
    input:          Input,
    
    // Rendering
    commands:       [dynamic]Draw_Command,
    layers:         [dynamic]Layer,
    current_layer:  int,
    
    // Layout
    layout_stack:   [dynamic]Layout_Frame,
    
    // Interaction
    hot_id:         u64,
    active_id:      u64,
    focus_id:       u64,
    last_id:        u64,
    focus_order:    [dynamic]u64,
    
    // Theming
    theme:          Theme,
    style_stack:    [dynamic]Style,
    
    // Text measurement
    measure_text:   Text_Measure_Proc,
    
    // Animation
    time:           f32,
    tweens:         map[u64]Tween,
    transitions:    map[u64]Transition,
    
    // Input scope (for modals)
    input_scopes:   [dynamic]Rect,
    
    // Overlays
    tooltip:        Tooltip_State,
    toasts:         [dynamic]Toast,
    
    // Localization
    locale:         string,
    get_localized:  proc(key: Locale_Key, locale: string) -> string,
}

// --- Layout Frame ---

Layout_Mode :: enum {
    Free,       // Absolute positioning
    Row,        // Horizontal flow
    Column,     // Vertical flow
    Flex,       // Flexbox
    Grid,       // Grid layout
}

Flex_Justify :: enum {
    Start,
    Center,
    End,
    Space_Between,
    Space_Around,
    Space_Evenly,
}

Flex_Align :: enum {
    Start,
    Center,
    End,
    Stretch,
}

Layout_Frame :: struct {
    rect:           Rect,
    mode:           Layout_Mode,
    cursor:         Vec2,
    gap:            Vec2,
    padding:        Insets,
    scroll_offset:  Vec2,
    content_size:   Vec2,
    
    // Flex options
    justify:        Flex_Justify,
    align_items:    Flex_Align,
    wrap:           bool,
    
    // Grid options
    cols:           int,
    rows:           int,
    cell_size:      Vec2,
    grid_index:     int,
}

// --- Tooltip State ---

Tooltip_State :: struct {
    text:       string,
    pos:        Vec2,
    visible:    bool,
    delay:      f32,
    timer:      f32,
}

// --- Toast ---

Toast_Kind :: enum {
    Info,
    Success,
    Warning,
    Error,
}

Toast :: struct {
    text:       string,
    kind:       Toast_Kind,
    duration:   f32,
    timer:      f32,
}

//
// CONTEXT LIFECYCLE
//

ui_init :: proc(ctx: ^UI_Context) {
    ctx.commands = make([dynamic]Draw_Command)
    ctx.layers = make([dynamic]Layer)
    ctx.layout_stack = make([dynamic]Layout_Frame)
    ctx.focus_order = make([dynamic]u64)
    ctx.style_stack = make([dynamic]Style)
    ctx.input_scopes = make([dynamic]Rect)
    ctx.toasts = make([dynamic]Toast)
    ctx.tweens = make(map[u64]Tween)
    ctx.transitions = make(map[u64]Transition)
    ctx.theme = theme_default()
}

ui_shutdown :: proc(ctx: ^UI_Context) {
    // Free text in commands
    for &cmd in ctx.commands {
        if cmd.kind == .Text && cmd.text != "" {
            delete(cmd.text)
        }
    }
    delete(ctx.commands)
    delete(ctx.layers)
    delete(ctx.layout_stack)
    delete(ctx.focus_order)
    delete(ctx.style_stack)
    delete(ctx.input_scopes)
    
    for &t in ctx.toasts {
        if t.text != "" do delete(t.text)
    }
    delete(ctx.toasts)
    delete(ctx.tweens)
    delete(ctx.transitions)
    
    if ctx.tooltip.text != "" do delete(ctx.tooltip.text)
}

ui_begin_frame :: proc(ctx: ^UI_Context, input: Input) {
    // Clear previous frame
    for &cmd in ctx.commands {
        if cmd.kind == .Text && cmd.text != "" {
            delete(cmd.text)
        }
    }
    clear(&ctx.commands)
    clear(&ctx.layout_stack)
    clear(&ctx.input_scopes)
    clear(&ctx.focus_order)
    
    // Update state
    ctx.input = input
    ctx.hot_id = 0
    ctx.last_id = 0
    ctx.time += input.delta_time
    
    // Update toasts
    ui_update_toasts(ctx, input.delta_time)
}

ui_end_frame :: proc(ctx: ^UI_Context) -> []Draw_Command {
    if ctx.input.mouse_released {
        ctx.active_id = 0
    }
    return ctx.commands[:]
}

//
// ID GENERATION
//

ui_id :: proc(label: string) -> u64 {
    // FNV-1a 64-bit
    hash: u64 = 14695981039346656037
    for c in label {
        hash ~= u64(c)
        hash *= 1099511628211
    }
    return hash
}

ui_gen_id :: proc(ctx: ^UI_Context) -> u64 {
    ctx.last_id += 1
    return ctx.last_id
}

//
// INPUT HANDLING
//

ui_input_allowed :: proc(ctx: ^UI_Context, rect: Rect) -> bool {
    if len(ctx.input_scopes) == 0 do return true
    scope := ctx.input_scopes[len(ctx.input_scopes) - 1]
    return rect_overlaps(rect, scope)
}

ui_input_scope_push :: proc(ctx: ^UI_Context, rect: Rect) {
    append(&ctx.input_scopes, rect)
}

ui_input_scope_pop :: proc(ctx: ^UI_Context) {
    if len(ctx.input_scopes) > 0 {
        pop(&ctx.input_scopes)
    }
}

//
// FOCUS MANAGEMENT
//

ui_focus_register :: proc(ctx: ^UI_Context, id: u64) -> bool {
    append(&ctx.focus_order, id)
    return ctx.focus_id == id
}

ui_focus_next :: proc(ctx: ^UI_Context) {
    if len(ctx.focus_order) == 0 do return
    
    idx := -1
    for i := 0; i < len(ctx.focus_order); i += 1 {
        if ctx.focus_order[i] == ctx.focus_id {
            idx = i
            break
        }
    }
    
    next_idx := (idx + 1) % len(ctx.focus_order)
    ctx.focus_id = ctx.focus_order[next_idx]
}

ui_focus_prev :: proc(ctx: ^UI_Context) {
    if len(ctx.focus_order) == 0 do return
    
    idx := 0
    for i := 0; i < len(ctx.focus_order); i += 1 {
        if ctx.focus_order[i] == ctx.focus_id {
            idx = i
            break
        }
    }
    
    prev_idx := idx - 1
    if prev_idx < 0 do prev_idx = len(ctx.focus_order) - 1
    ctx.focus_id = ctx.focus_order[prev_idx]
}

//
// TOAST MANAGEMENT
//

ui_toast_push :: proc(ctx: ^UI_Context, text: string, kind: Toast_Kind, duration: f32) {
    toast := Toast{
        text = strings.clone(text),
        kind = kind,
        duration = duration,
        timer = duration,
    }
    append(&ctx.toasts, toast)
}

ui_update_toasts :: proc(ctx: ^UI_Context, dt: f32) {
    i := 0
    for i < len(ctx.toasts) {
        ctx.toasts[i].timer -= dt
        if ctx.toasts[i].timer <= 0 {
            if ctx.toasts[i].text != "" {
                delete(ctx.toasts[i].text)
            }
            ordered_remove(&ctx.toasts, i)
        } else {
            i += 1
        }
    }
}

//
// GEOMETRY HELPERS
//

rect_contains :: proc(r: Rect, p: Vec2) -> bool {
    return p.x >= r.x && p.x < r.x + r.w && p.y >= r.y && p.y < r.y + r.h
}

rect_overlaps :: proc(a, b: Rect) -> bool {
    return a.x < b.x + b.w && a.x + a.w > b.x && a.y < b.y + b.h && a.y + a.h > b.y
}

rect_inset :: proc(r: Rect, insets: Insets) -> Rect {
    return Rect{
        x = r.x + insets.left,
        y = r.y + insets.top,
        w = r.w - insets.left - insets.right,
        h = r.h - insets.top - insets.bottom,
    }
}

rect_expand :: proc(r: Rect, amount: f32) -> Rect {
    return Rect{
        x = r.x - amount,
        y = r.y - amount,
        w = r.w + amount * 2,
        h = r.h + amount * 2,
    }
}

clamp :: proc(v, lo, hi: f32) -> f32 {
    if v < lo do return lo
    if v > hi do return hi
    return v
}

lerp :: proc(a, b, t: f32) -> f32 {
    return a + (b - a) * t
}
