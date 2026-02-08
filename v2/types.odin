package vneuiv2

//
// CORE TYPES - Renderer-agnostic, data-driven UI system
//

// --- Basic Geometry ---

Vec2 :: struct {
    x, y: f32,
}

Rect :: struct {
    x, y, w, h: f32,
}

Color :: struct {
    r, g, b, a: f32,
}

Insets :: struct {
    top, right, bottom, left: f32,
}

// --- Sizing System ---

Size_Unit :: enum {
    Pixels,
    Percent,
    Auto,
    Fill,      // Fill remaining space
    Aspect,    // Maintain aspect ratio
}

Size :: struct {
    value: f32,
    unit:  Size_Unit,
}

Size2 :: struct {
    w, h: Size,
}

// Helpers
size_px :: proc(v: f32) -> Size { return Size{v, .Pixels} }
size_pct :: proc(v: f32) -> Size { return Size{v, .Percent} }
size_auto :: proc() -> Size { return Size{0, .Auto} }
size_fill :: proc() -> Size { return Size{0, .Fill} }

// --- Anchor System ---

Anchor :: enum {
    None,
    Start,
    Center,
    End,
    Stretch,
}

Anchor2 :: struct {
    h, v: Anchor,
}

// Constraint-based positioning
Constraints :: struct {
    anchor:     Anchor2,
    offset:     Vec2,       // Pixel offset from anchor
    size:       Size2,
    min_size:   Vec2,
    max_size:   Vec2,       // 0 = no max
    margin:     Insets,
    padding:    Insets,
}

constraints_default :: proc() -> Constraints {
    return Constraints{
        anchor   = {.Start, .Start},
        offset   = {0, 0},
        size     = {size_auto(), size_auto()},
        min_size = {0, 0},
        max_size = {0, 0},
        margin   = {0, 0, 0, 0},
        padding  = {0, 0, 0, 0},
    }
}

// --- Alignment ---

Align :: enum {
    Start,
    Center,
    End,
}

Align2 :: struct {
    h, v: Align,
}

// --- Draw Commands ---

Draw_Command_Kind :: enum {
    Rect,
    Rounded_Rect,
    Border,
    Line,
    Text,
    Image,
    Scissor_Push,
    Scissor_Pop,
}

Draw_Command :: struct {
    kind:       Draw_Command_Kind,
    rect:       Rect,
    radius:     f32,
    color:      Color,
    p0, p1:     Vec2,
    thickness:  f32,
    text:       string,
    font_id:    int,
    font_size:  f32,
    align:      Align2,
    image_id:   int,
    uv0, uv1:   Vec2,
    opacity:    f32,
}

// --- Input ---

Input_Mode :: enum {
    Mouse,
    Keyboard,
    Gamepad,
}

Input :: struct {
    mouse_pos:       Vec2,
    mouse_down:      bool,
    mouse_pressed:   bool,
    mouse_released:  bool,
    scroll:          Vec2,
    delta_time:      f32,
    text_input:      string,
    
    // Keyboard
    key_backspace:   bool,
    key_delete:      bool,
    key_enter:       bool,
    key_escape:      bool,
    key_left:        bool,
    key_right:       bool,
    key_up:          bool,
    key_down:        bool,
    key_home:        bool,
    key_end:         bool,
    key_tab:         bool,
    key_shift:       bool,
    
    // Navigation (works with keyboard/gamepad)
    nav_up:          bool,
    nav_down:        bool,
    nav_left:        bool,
    nav_right:       bool,
    nav_confirm:     bool,
    nav_cancel:      bool,
    
    input_mode:      Input_Mode,
}

// --- Text Measurement Callback ---

Text_Measure_Proc :: proc(text: string, font_id: int, font_size: f32) -> f32

// --- Rich Text ---

Rich_Text_Tag :: enum {
    Bold,
    Italic,
    Color,
    Size,
    Wait,    // Pause typewriter
    Speed,   // Change typewriter speed
}

Rich_Text_Span :: struct {
    text:   string,
    tag:    Rich_Text_Tag,
    value:  string,  // For color="#FF0000", size="24", wait="0.5", speed="0.02"
}

// --- Localization ---

Locale_Key :: distinct string

// --- Animation ---

Ease_Kind :: enum {
    Linear,
    Ease_In,
    Ease_Out,
    Ease_In_Out,
    Bounce,
    Elastic,
    Back,
}

Tween :: struct {
    from:       f32,
    to:         f32,
    duration:   f32,
    elapsed:    f32,
    ease:       Ease_Kind,
    active:     bool,
}

Transition_Kind :: enum {
    None,
    Fade,
    Slide_Left,
    Slide_Right,
    Slide_Up,
    Slide_Down,
    Scale,
}

Transition :: struct {
    kind:       Transition_Kind,
    duration:   f32,
    progress:   f32,
    active:     bool,
    reversing:  bool,
}

// --- Layer/Z-Order ---

Layer :: struct {
    id:         u64,
    z_order:    int,
    visible:    bool,
    modal:      bool,
}

// --- Widget State ---

Widget_State :: enum {
    Normal,
    Hovered,
    Pressed,
    Focused,
    Disabled,
}

// --- Common Result Types ---

Button_Result :: struct {
    clicked:    bool,
    hovered:    bool,
    focused:    bool,
}

Slider_Result :: struct {
    value:      f32,
    changed:    bool,
    dragging:   bool,
}

Toggle_Result :: struct {
    value:      bool,
    changed:    bool,
}

Text_Input_Result :: struct {
    text:       string,
    changed:    bool,
    submitted:  bool,
}
