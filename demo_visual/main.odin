package demo_visual

import v2 "../v2"
import widgets "../v2/widgets"
import vn "../v2/vn"

import "core:fmt"
import "core:strings"
import "core:c"
import "core:math"
import "core:os"
import sdl "vendor:sdl2"
import gl "vendor:OpenGL"

//
// VNEUI V2 Visual Demo - SDL2 + OpenGL
// No font loading - text shown as colored boxes
//

WINDOW_W :: 1280
WINDOW_H :: 720

// Shader sources
VS_SRC : cstring : `#version 330 core
layout (location = 0) in vec2 aPos;
layout (location = 1) in vec2 aTexCoord;
layout (location = 2) in vec4 aColor;
out vec2 TexCoord;
out vec4 VertColor;
uniform mat4 uProjection;
void main() {
    gl_Position = uProjection * vec4(aPos, 0.0, 1.0);
    TexCoord = aTexCoord;
    VertColor = aColor;
}
`

FS_SRC : cstring : `#version 330 core
in vec2 TexCoord;
in vec4 VertColor;
out vec4 FragColor;
void main() {
    FragColor = VertColor;
}
`

Renderer :: struct {
    shader:     u32,
    vao, vbo:   u32,
    u_proj:     i32,
}

Demo_State :: struct {
    ctx:            v2.UI_Context,
    
    // Current view
    current_view:   int,
    
    // VN state
    dialogue:       vn.Dialogue_Box_State,
    choice_state:   vn.Choice_Menu_State,
    backlog:        vn.Backlog_State,
    quick_menu:     vn.Quick_Menu_State,
    
    // Widget state
    slider_value:   f32,
    toggle_value:   bool,
    switch_value:   bool,
    text_input:     string,
    input_state:    widgets.Text_Input_State,
    selected_tab:   int,
    dropdown_state: widgets.Dropdown_State,
    dropdown_sel:   int,
    radio_sel:      int,
    list_state:     widgets.List_State,
    
    // Scene state
    scene_index:    int,
    show_choices:   bool,
}

g_renderer: Renderer

main :: proc() {
    // Initialize SDL
    if sdl.Init({.VIDEO}) != 0 {
        fmt.eprintln("SDL Init failed:", sdl.GetError())
        return
    }
    defer sdl.Quit()
    
    // OpenGL 3.3 Core
    sdl.GL_SetAttribute(.CONTEXT_MAJOR_VERSION, 3)
    sdl.GL_SetAttribute(.CONTEXT_MINOR_VERSION, 3)
    sdl.GL_SetAttribute(.CONTEXT_PROFILE_MASK, c.int(sdl.GLprofile.CORE))
    
    window := sdl.CreateWindow(
        "VNEUI V2 Visual Demo",
        sdl.WINDOWPOS_CENTERED, sdl.WINDOWPOS_CENTERED,
        WINDOW_W, WINDOW_H,
        {.OPENGL, .SHOWN},
    )
    if window == nil {
        fmt.eprintln("Window creation failed:", sdl.GetError())
        return
    }
    defer sdl.DestroyWindow(window)
    
    gl_ctx := sdl.GL_CreateContext(window)
    if gl_ctx == nil {
        fmt.eprintln("GL context failed:", sdl.GetError())
        return
    }
    defer sdl.GL_DeleteContext(gl_ctx)
    
    // Load OpenGL functions
    gl.load_up_to(3, 3, sdl.gl_set_proc_address)
    
    // Initialize renderer
    if !renderer_init(&g_renderer) {
        fmt.eprintln("Renderer init failed")
        return
    }
    defer renderer_cleanup(&g_renderer)
    
    // Initialize demo state
    state: Demo_State
    v2.ui_init(&state.ctx)
    defer v2.ui_shutdown(&state.ctx)
    
    vn.backlog_init(&state.backlog)
    defer vn.backlog_destroy(&state.backlog)
    
    state.slider_value = 0.5
    state.quick_menu.visible = true
    state.text_input = strings.clone("Player")
    defer delete(state.text_input)
    
    // Set text measurement callback
    state.ctx.measure_text = measure_text_callback
    
    // Start dialogue
    vn.dialogue_set(&state.dialogue, "System", "Welcome to VNEUI V2! Click to advance text.")
    
    sdl.StartTextInput()
    defer sdl.StopTextInput()
    
    last_time := sdl.GetTicks()
    running := true
    
    fmt.println("VNEUI V2 Visual Demo running...")
    fmt.println("Click text to advance dialogue")
    fmt.println("Use tabs to switch views")
    
    for running {
        // Calculate delta time
        now := sdl.GetTicks()
        dt := f32(now - last_time) / 1000.0
        last_time = now
        
        // Poll events and build input
        input := poll_input(&running)
        input.delta_time = dt
        
        // Build UI frame
        bounds := v2.Rect{0, 0, WINDOW_W, WINDOW_H}
        commands := build_frame(&state, input, bounds)
        
        // Render
        renderer_begin(&g_renderer, WINDOW_W, WINDOW_H)
        render_commands(&g_renderer, commands)
        sdl.GL_SwapWindow(window)
        
        // Frame limit
        sdl.Delay(16)
    }
    
    fmt.println("Demo ended.")
}

poll_input :: proc(running: ^bool) -> v2.Input {
    input: v2.Input
    
    event: sdl.Event
    for sdl.PollEvent(&event) {
        #partial switch event.type {
        case .QUIT:
            running^ = false
        case .MOUSEBUTTONDOWN:
            if event.button.button == sdl.BUTTON_LEFT {
                input.mouse_pressed = true
            }
        case .MOUSEBUTTONUP:
            if event.button.button == sdl.BUTTON_LEFT {
                input.mouse_released = true
            }
        case .MOUSEWHEEL:
            input.scroll.y = f32(event.wheel.y) * 3
        case .KEYDOWN:
            #partial switch event.key.keysym.scancode {
            case .ESCAPE: input.key_escape = true; input.nav_cancel = true
            case .RETURN: input.key_enter = true; input.nav_confirm = true
            case .UP:     input.nav_up = true; input.key_up = true
            case .DOWN:   input.nav_down = true; input.key_down = true
            case .LEFT:   input.nav_left = true; input.key_left = true
            case .RIGHT:  input.nav_right = true; input.key_right = true
            case .BACKSPACE: input.key_backspace = true
            case .TAB:    input.key_tab = true
            }
        case .TEXTINPUT:
            input.text_input = string(cstring(&event.text.text[0]))
        }
    }
    
    mx, my: c.int
    buttons := sdl.GetMouseState(&mx, &my)
    input.mouse_pos = {f32(mx), f32(my)}
    input.mouse_down = (buttons & 1) != 0
    
    return input
}

measure_text_callback :: proc(text: string, font_id: int, size: f32) -> f32 {
    // Simple estimate: 0.5 character width per size unit
    return f32(len(text)) * size * 0.5
}

// Dialogues
DIALOGUES := [?][2]string{
    {"System", "Welcome to VNEUI V2! Click to advance."},
    {"Guide", "This shows V2 components working together."},
    {"Guide", "Text has typewriter effect (see boxes)."},
    {"Guide", "Try tabs above for widgets/settings."},
}

build_frame :: proc(state: ^Demo_State, input: v2.Input, bounds: v2.Rect) -> []v2.Draw_Command {
    ctx := &state.ctx
    v2.ui_begin_frame(ctx, input)
    
    // Background
    v2.push_rect(ctx, bounds, v2.color_rgba8(20, 22, 28, 255))
    
    // Header
    header_rect := v2.Rect{0, 0, bounds.w, 60}
    v2.push_rect(ctx, header_rect, v2.color_rgba8(30, 32, 40, 255))
    v2.push_text(ctx, v2.Rect{20, 15, 300, 30}, "VNEUI V2 Demo", ctx.theme.font_id, 24, v2.color_rgba8(240, 240, 250, 255), {.Start, .Center})
    
    // View tabs
    tab_items := []widgets.Tab_Item{
        {id = "vn", label = "VN Demo"},
        {id = "widgets", label = "Widgets"},
        {id = "settings", label = "Settings"},
    }
    tab_result := widgets.tabs(ctx, v2.Rect{bounds.w - 400, 10, 380, 40}, tab_items, state.current_view)
    state.current_view = tab_result.selected_index
    
    // Content area
    content_rect := v2.Rect{0, 70, bounds.w, bounds.h - 70}
    
    switch state.current_view {
    case 0: build_vn_view(state, ctx, content_rect)
    case 1: build_widgets_view(state, ctx, content_rect)
    case 2: build_settings_view(state, ctx, content_rect)
    }
    
    return v2.ui_end_frame(ctx)
}

build_vn_view :: proc(state: ^Demo_State, ctx: ^v2.UI_Context, bounds: v2.Rect) {
    // Scene background
    scene_rect := v2.Rect{bounds.x, bounds.y, bounds.w, bounds.h - 200}
    v2.push_rect(ctx, scene_rect, v2.color_rgba8(15, 18, 25, 255))
    v2.push_text(ctx, scene_rect, "[Scene Background]", ctx.theme.font_id, 18, v2.color_rgba8(80, 80, 90, 255), {.Center, .Center})
    
    // Quick menu
    vn.quick_menu(ctx, bounds, &state.quick_menu)
    
    // Choice menu or dialogue
    if state.show_choices {
        choices := []vn.Choice_Item{
            vn.make_choice("Continue the story"),
            vn.make_choice("View settings"),
            vn.make_choice("Restart demo"),
        }
        
        result := vn.choice_menu(ctx, bounds, choices, &state.choice_state)
        if result.confirmed {
            switch result.selected_index {
            case 0:
                state.show_choices = false
                state.scene_index = 0
                vn.dialogue_set(&state.dialogue, DIALOGUES[0][0], DIALOGUES[0][1])
            case 1:
                state.current_view = 2
                state.show_choices = false
            case 2:
                state.scene_index = 0
                state.show_choices = false
                vn.dialogue_set(&state.dialogue, DIALOGUES[0][0], DIALOGUES[0][1])
            }
            vn.choice_menu_reset(&state.choice_state)
        }
    } else {
        // Dialogue box at bottom
        dialogue_rect := v2.Rect{bounds.x, bounds.y + bounds.h - 200, bounds.w, 200}
        _, advance := vn.dialogue_box(ctx, dialogue_rect, &state.dialogue)
        
        if advance {
            state.scene_index += 1
            if state.scene_index >= len(DIALOGUES) {
                state.show_choices = true
            } else {
                speaker := DIALOGUES[state.scene_index][0]
                text := DIALOGUES[state.scene_index][1]
                vn.dialogue_set(&state.dialogue, speaker, text)
                vn.backlog_push(&state.backlog, speaker, text)
            }
        }
    }
}

build_widgets_view :: proc(state: ^Demo_State, ctx: ^v2.UI_Context, bounds: v2.Rect) {
    margin: f32 = 24
    content := v2.Rect{bounds.x + margin, bounds.y + margin, bounds.w - margin*2, bounds.h - margin*2}
    
    // Two column layout
    col_w := (content.w - 24) / 2
    left := v2.Rect{content.x, content.y, col_w, content.h}
    right := v2.Rect{content.x + col_w + 24, content.y, col_w, content.h}
    
    // Left column
    y := left.y
    
    widgets.label(ctx, v2.Rect{left.x, y, col_w, 30}, "Buttons")
    y += 36
    
    if widgets.button(ctx, v2.Rect{left.x, y, 120, 40}, "Primary").clicked {
        fmt.println("Primary clicked!")
    }
    if widgets.button(ctx, v2.Rect{left.x + 130, y, 120, 40}, "Secondary").clicked {
        fmt.println("Secondary clicked!")
    }
    y += 56
    
    widgets.label(ctx, v2.Rect{left.x, y, col_w, 30}, "Toggle & Switch")
    y += 36
    
    toggle_result := widgets.toggle(ctx, v2.Rect{left.x, y, 200, 28}, state.toggle_value, "Checkbox")
    state.toggle_value = toggle_result.value
    y += 36
    
    switch_result := widgets.switch_toggle(ctx, v2.Rect{left.x, y, 50, 28}, state.switch_value)
    state.switch_value = switch_result.value
    widgets.label(ctx, v2.Rect{left.x + 60, y, 100, 28}, "Switch")
    y += 44
    
    widgets.label(ctx, v2.Rect{left.x, y, col_w, 30}, "Slider")
    y += 36
    
    slider_result := widgets.slider(ctx, v2.Rect{left.x, y, col_w - 80, 20}, state.slider_value)
    state.slider_value = slider_result.value
    y += 32
    
    widgets.label(ctx, v2.Rect{left.x, y, col_w, 30}, "Progress")
    y += 36
    widgets.progress_bar(ctx, v2.Rect{left.x, y, col_w - 20, 16}, state.slider_value)
    
    // Right column - Input widgets
    y = right.y
    
    widgets.label(ctx, v2.Rect{right.x, y, col_w, 30}, "Text Input")
    y += 36
    widgets.text_input(ctx, v2.Rect{right.x, y, col_w - 20, 40}, "player_name", &state.text_input, &state.input_state)
    y += 56
    
    widgets.label(ctx, v2.Rect{right.x, y, col_w, 30}, "Dropdown")
    y += 36
    options := []string{"Option A", "Option B", "Option C", "Option D"}
    drop_result := widgets.dropdown(ctx, v2.Rect{right.x, y, 200, 40}, options, state.dropdown_sel, &state.dropdown_state)
    state.dropdown_sel = drop_result.selected_index
    y += 56
    
    widgets.label(ctx, v2.Rect{right.x, y, col_w, 30}, "Radio Group")
    y += 36
    radio_opts := []string{"Low", "Medium", "High"}
    radio_result := widgets.radio_group(ctx, v2.Rect{right.x, y, 200, 100}, radio_opts, state.radio_sel, {layout = .Column})
    state.radio_sel = radio_result.selected_index
}

build_settings_view :: proc(state: ^Demo_State, ctx: ^v2.UI_Context, bounds: v2.Rect) {
    // Centered panel
    panel_w: f32 = 450
    panel_h: f32 = 400
    panel_rect := v2.Rect{
        bounds.x + (bounds.w - panel_w) / 2,
        bounds.y + (bounds.h - panel_h) / 2,
        panel_w,
        panel_h,
    }
    
    widgets.panel_begin(ctx, panel_rect, {layout = .Column, padding = 24, gap = 16})
    
    widgets.label(ctx, v2.layout_next(ctx, 0, 30), "Settings")
    
    row := v2.layout_next(ctx, 0, 40)
    widgets.label(ctx, v2.Rect{row.x, row.y, 100, row.h}, "Volume")
    slider_result := widgets.slider(ctx, v2.Rect{row.x + 110, row.y + 8, row.w - 120, 24}, state.slider_value)
    state.slider_value = slider_result.value
    
    row = v2.layout_next(ctx, 0, 40)
    toggle_result := widgets.toggle(ctx, row, state.toggle_value, "Fullscreen")
    state.toggle_value = toggle_result.value
    
    row = v2.layout_next(ctx, 0, 40)
    switch_result := widgets.switch_toggle(ctx, v2.Rect{row.x, row.y + 6, 50, 28}, state.switch_value)
    state.switch_value = switch_result.value
    widgets.label(ctx, v2.Rect{row.x + 60, row.y, 200, 40}, "Auto-Advance")
    
    widgets.label(ctx, v2.layout_next(ctx, 0, 28), "Player Name")
    widgets.text_input(ctx, v2.layout_next(ctx, 0, 40), "settings_name", &state.text_input, &state.input_state)
    
    v2.layout_space(ctx, 16)
    if widgets.button(ctx, v2.layout_next(ctx, 0, 44), "Back to VN").clicked {
        state.current_view = 0
    }
    
    widgets.panel_end(ctx)
}

// Render commands
render_commands :: proc(r: ^Renderer, commands: []v2.Draw_Command) {
    for cmd in commands {
        switch cmd.kind {
        case .Rect, .Rounded_Rect:
            draw_rect(r, cmd.rect, cmd.color)
        case .Text:
            // Draw text as colored rectangle (no font)
            text_w := f32(len(cmd.text)) * cmd.font_size * 0.5
            text_h := cmd.font_size
            x := cmd.rect.x
            y := cmd.rect.y + (cmd.rect.h - text_h) / 2
            if cmd.align.h == .Center {
                x = cmd.rect.x + (cmd.rect.w - text_w) / 2
            } else if cmd.align.h == .End {
                x = cmd.rect.x + cmd.rect.w - text_w
            }
            // Semi-transparent bar to represent text
            draw_rect(r, v2.Rect{x, y, text_w, text_h}, v2.Color{cmd.color.r, cmd.color.g, cmd.color.b, cmd.color.a * 0.3})
        case .Border:
            draw_border(r, cmd.rect, cmd.color, 1)
        case .Image:
            draw_rect(r, cmd.rect, v2.color_rgba8(60, 65, 80, 255))
        case .Line:
            draw_line(r, cmd.p0, cmd.p1, cmd.thickness, cmd.color)
        case .Scissor_Push:
            gl.Enable(gl.SCISSOR_TEST)
            gl.Scissor(
                i32(cmd.rect.x),
                i32(WINDOW_H - cmd.rect.y - cmd.rect.h),
                i32(cmd.rect.w),
                i32(cmd.rect.h),
            )
        case .Scissor_Pop:
            gl.Disable(gl.SCISSOR_TEST)
        }
    }
}

draw_rect :: proc(r: ^Renderer, rect: v2.Rect, color: v2.Color) {
    x, y := rect.x, rect.y
    w, h := rect.w, rect.h
    
    verts := [6][8]f32{
        {x,     y,     0, 0, color.r, color.g, color.b, color.a},
        {x + w, y,     1, 0, color.r, color.g, color.b, color.a},
        {x + w, y + h, 1, 1, color.r, color.g, color.b, color.a},
        {x,     y,     0, 0, color.r, color.g, color.b, color.a},
        {x + w, y + h, 1, 1, color.r, color.g, color.b, color.a},
        {x,     y + h, 0, 1, color.r, color.g, color.b, color.a},
    }
    
    gl.BindBuffer(gl.ARRAY_BUFFER, r.vbo)
    gl.BufferSubData(gl.ARRAY_BUFFER, 0, size_of(verts), &verts[0][0])
    gl.DrawArrays(gl.TRIANGLES, 0, 6)
}

draw_border :: proc(r: ^Renderer, rect: v2.Rect, color: v2.Color, width: f32) {
    draw_rect(r, v2.Rect{rect.x, rect.y, rect.w, width}, color)
    draw_rect(r, v2.Rect{rect.x, rect.y + rect.h - width, rect.w, width}, color)
    draw_rect(r, v2.Rect{rect.x, rect.y, width, rect.h}, color)
    draw_rect(r, v2.Rect{rect.x + rect.w - width, rect.y, width, rect.h}, color)
}

draw_line :: proc(r: ^Renderer, p0, p1: v2.Vec2, thickness: f32, color: v2.Color) {
    dx := p1.x - p0.x
    dy := p1.y - p0.y
    length := math.sqrt(dx*dx + dy*dy)
    if length < 0.001 do return
    
    nx := -dy / length * thickness * 0.5
    ny := dx / length * thickness * 0.5
    
    verts := [6][8]f32{
        {p0.x - nx, p0.y - ny, 0, 0, color.r, color.g, color.b, color.a},
        {p0.x + nx, p0.y + ny, 0, 0, color.r, color.g, color.b, color.a},
        {p1.x + nx, p1.y + ny, 0, 0, color.r, color.g, color.b, color.a},
        {p0.x - nx, p0.y - ny, 0, 0, color.r, color.g, color.b, color.a},
        {p1.x + nx, p1.y + ny, 0, 0, color.r, color.g, color.b, color.a},
        {p1.x - nx, p1.y - ny, 0, 0, color.r, color.g, color.b, color.a},
    }
    
    gl.BindBuffer(gl.ARRAY_BUFFER, r.vbo)
    gl.BufferSubData(gl.ARRAY_BUFFER, 0, size_of(verts), &verts[0][0])
    gl.DrawArrays(gl.TRIANGLES, 0, 6)
}

// Renderer
renderer_init :: proc(r: ^Renderer) -> bool {
    vs := compile_shader(gl.VERTEX_SHADER, VS_SRC)
    fs := compile_shader(gl.FRAGMENT_SHADER, FS_SRC)
    if vs == 0 || fs == 0 do return false
    
    r.shader = gl.CreateProgram()
    gl.AttachShader(r.shader, vs)
    gl.AttachShader(r.shader, fs)
    gl.LinkProgram(r.shader)
    
    status: i32
    gl.GetProgramiv(r.shader, gl.LINK_STATUS, &status)
    if status == 0 {
        fmt.eprintln("Shader link failed")
        return false
    }
    
    gl.DeleteShader(vs)
    gl.DeleteShader(fs)
    
    r.u_proj = gl.GetUniformLocation(r.shader, "uProjection")
    
    gl.GenVertexArrays(1, &r.vao)
    gl.GenBuffers(1, &r.vbo)
    
    gl.BindVertexArray(r.vao)
    gl.BindBuffer(gl.ARRAY_BUFFER, r.vbo)
    gl.BufferData(gl.ARRAY_BUFFER, 64 * 1024, nil, gl.DYNAMIC_DRAW)
    
    stride := i32(8 * size_of(f32))
    
    gl.EnableVertexAttribArray(0)
    gl.VertexAttribPointer(0, 2, gl.FLOAT, false, stride, uintptr(0))
    
    gl.EnableVertexAttribArray(1)
    gl.VertexAttribPointer(1, 2, gl.FLOAT, false, stride, uintptr(2 * size_of(f32)))
    
    gl.EnableVertexAttribArray(2)
    gl.VertexAttribPointer(2, 4, gl.FLOAT, false, stride, uintptr(4 * size_of(f32)))
    
    gl.Enable(gl.BLEND)
    gl.BlendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA)
    
    return true
}

renderer_cleanup :: proc(r: ^Renderer) {
    gl.DeleteProgram(r.shader)
    gl.DeleteVertexArrays(1, &r.vao)
    gl.DeleteBuffers(1, &r.vbo)
}

renderer_begin :: proc(r: ^Renderer, w, h: i32) {
    gl.Viewport(0, 0, w, h)
    gl.ClearColor(0.08, 0.08, 0.1, 1.0)
    gl.Clear(gl.COLOR_BUFFER_BIT)
    
    gl.UseProgram(r.shader)
    proj := ortho(0, f32(w), f32(h), 0, -1, 1)
    gl.UniformMatrix4fv(r.u_proj, 1, false, &proj[0, 0])
    
    gl.BindVertexArray(r.vao)
}

ortho :: proc(left, right, bottom, top, near, far: f32) -> matrix[4, 4]f32 {
    return matrix[4, 4]f32{
        2 / (right - left), 0, 0, 0,
        0, 2 / (top - bottom), 0, 0,
        0, 0, -2 / (far - near), 0,
        -(right + left) / (right - left), -(top + bottom) / (top - bottom), -(far + near) / (far - near), 1,
    }
}

compile_shader :: proc(kind: u32, src: cstring) -> u32 {
    shader := gl.CreateShader(kind)
    src_copy := src
    gl.ShaderSource(shader, 1, &src_copy, nil)
    gl.CompileShader(shader)
    
    status: i32
    gl.GetShaderiv(shader, gl.COMPILE_STATUS, &status)
    if status == 0 {
        buf: [512]u8
        gl.GetShaderInfoLog(shader, 512, nil, &buf[0])
        fmt.eprintln("Shader error:", string(cstring(&buf[0])))
        return 0
    }
    
    return shader
}
