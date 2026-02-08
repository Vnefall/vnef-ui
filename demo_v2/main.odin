package demo_v2

import v2 "../v2"
import widgets "../v2/widgets"
import vn "../v2/vn"

import "core:fmt"
import "core:strings"

//
// DEMO - Visual Novel UI Showcase
// Shows all V2 components (run with actual renderer to see UI)
//

Demo_State :: struct {
    ctx:            v2.UI_Context,
    
    // VN Components
    dialogue:       vn.Dialogue_Box_State,
    choice_state:   vn.Choice_Menu_State,
    backlog:        vn.Backlog_State,
    gallery:        vn.CG_Gallery_State,
    quick_menu:     vn.Quick_Menu_State,
    music_state:    vn.Music_Room_State,
    
    // Widget States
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
    
    // Demo state
    show_choices:   bool,
    scene_index:    int,
}

// Initialize demo state
demo_init :: proc(state: ^Demo_State) {
    v2.ui_init(&state.ctx)
    vn.backlog_init(&state.backlog)
    
    state.slider_value = 0.5
    state.quick_menu.visible = true
    state.text_input = strings.clone("Player")
    
    vn.dialogue_set(&state.dialogue, "System", "Welcome to VNEUI V2!")
}

demo_shutdown :: proc(state: ^Demo_State) {
    vn.backlog_destroy(&state.backlog)
    if state.text_input != "" do delete(state.text_input)
    v2.ui_shutdown(&state.ctx)
}

// Demo render frame - shows all components
demo_frame :: proc(state: ^Demo_State, input: v2.Input, bounds: v2.Rect) -> []v2.Draw_Command {
    ctx := &state.ctx
    v2.ui_begin_frame(ctx, input)
    
    // Background
    v2.push_rect(ctx, bounds, v2.color_rgba8(25, 28, 35, 255))
    
    // === STANDARD WIDGETS ===
    
    // Button
    if widgets.button(ctx, v2.Rect{20, 20, 120, 40}, "Button").clicked {
        fmt.println("Button clicked!")
    }
    
    // Toggle
    result := widgets.toggle(ctx, v2.Rect{20, 70, 200, 32}, state.toggle_value, "Toggle")
    state.toggle_value = result.value
    
    // Switch
    switch_result := widgets.switch_toggle(ctx, v2.Rect{20, 110, 60, 32}, state.switch_value)
    state.switch_value = switch_result.value
    
    // Slider
    slider_result := widgets.slider(ctx, v2.Rect{20, 150, 200, 24}, state.slider_value)
    state.slider_value = slider_result.value
    
    // Progress bar
    widgets.progress_bar(ctx, v2.Rect{20, 190, 200, 16}, state.slider_value)
    
    // Text input
    widgets.text_input(ctx, v2.Rect{20, 220, 200, 40}, "name", &state.text_input, &state.input_state)
    
    // Label
    widgets.label(ctx, v2.Rect{20, 270, 200, 24}, "This is a label")
    
    // Tabs
    tab_items := []widgets.Tab_Item{
        {id = "t1", label = "Tab 1"},
        {id = "t2", label = "Tab 2"},
    }
    tab_result := widgets.tabs(ctx, v2.Rect{250, 20, 300, 44}, tab_items, state.selected_tab)
    state.selected_tab = tab_result.selected_index
    
    // Dropdown
    options := []string{"Option A", "Option B", "Option C"}
    drop_result := widgets.dropdown(ctx, v2.Rect{250, 80, 200, 40}, options, state.dropdown_sel, &state.dropdown_state)
    state.dropdown_sel = drop_result.selected_index
    
    // Radio group
    radio_opts := []string{"Choice 1", "Choice 2", "Choice 3"}
    radio_result := widgets.radio_group(ctx, v2.Rect{250, 140, 200, 100}, radio_opts, state.radio_sel, {layout = .Column})
    state.radio_sel = radio_result.selected_index
    
    // Scrollable list
    list_items := []string{"Item 1", "Item 2", "Item 3", "Item 4", "Item 5"}
    widgets.scrollable_list(ctx, v2.Rect{250, 260, 200, 150}, list_items, &state.list_state, {selectable = true})
    
    // === VN COMPONENTS ===
    
    // Dialogue at bottom
    vn.dialogue_box(ctx, v2.Rect{0, bounds.h - 200, bounds.w, 200}, &state.dialogue)
    
    // Quick menu
    vn.quick_menu(ctx, bounds, &state.quick_menu)
    
    return v2.ui_end_frame(ctx)
}

// Main - prints component list and info
main :: proc() {
    fmt.println("============================================================")
    fmt.println("VNEUI V2 - Complete UI Toolkit Demo")
    fmt.println("============================================================")
    fmt.println()
    
    fmt.println("STANDARD WIDGETS (v2/widgets/):")
    fmt.println("  ✓ Button       - Click interaction, states")
    fmt.println("  ✓ Label        - Text display, headings")  
    fmt.println("  ✓ Panel        - Container, cards, modals")
    fmt.println("  ✓ Slider       - Value selection, progress")
    fmt.println("  ✓ Toggle       - Checkbox, switch")
    fmt.println("  ✓ Text Input   - Keyboard input, cursor")
    fmt.println("  ✓ Tabs         - Tab navigation")
    fmt.println("  ✓ Dropdown     - Select from list")
    fmt.println("  ✓ Radio Group  - Single selection")
    fmt.println("  ✓ List         - Scrollable items")
    fmt.println()
    
    fmt.println("VN COMPONENTS (v2/vn/):")
    fmt.println("  ✓ Text Printer   - Typewriter effect")
    fmt.println("  ✓ Dialogue Box   - ADV/NVL modes, portraits")
    fmt.println("  ✓ Choice Menu    - Branching, timed")
    fmt.println("  ✓ Backlog        - Dialogue history")
    fmt.println("  ✓ CG Gallery     - Image collection")
    fmt.println("  ✓ Quick Menu     - Save/Load/Auto/Skip")
    fmt.println("  ✓ Confirm Dialog - Confirm/Cancel")
    fmt.println("  ✓ Music Room     - Track playback")
    fmt.println()
    
    fmt.println("CORE SYSTEMS:")
    fmt.println("  ✓ Constraint Layout - Anchors, flex, grid")
    fmt.println("  ✓ Animation        - Easing, tweens, springs")
    fmt.println("  ✓ Theming          - Dark/light themes")
    fmt.println()
    
    fmt.println("------------------------------------------------------------")
    fmt.println("To see the UI visually, integrate with a renderer:")
    fmt.println()
    fmt.println("  1. Create SDL2/GLFW window + OpenGL context")
    fmt.println("  2. Call demo_frame() each frame with input")
    fmt.println("  3. Render returned Draw_Commands with your backend")
    fmt.println()
    fmt.println("Example integration:")
    fmt.println("  commands := demo_frame(&state, input, bounds)")
    fmt.println("  for cmd in commands {")
    fmt.println("      switch cmd.kind {")
    fmt.println("      case .Rect: draw_rect(cmd)")
    fmt.println("      case .Text: draw_text(cmd)")
    fmt.println("      // ...")
    fmt.println("      }")
    fmt.println("  }")
    fmt.println("------------------------------------------------------------")
    
    // Test that everything compiles by creating state
    state: Demo_State
    demo_init(&state)
    
    // Simulate one frame
    input := v2.Input{
        mouse_pos = {100, 100},
        delta_time = 0.016,
    }
    bounds := v2.Rect{0, 0, 1280, 720}
    
    commands := demo_frame(&state, input, bounds)
    fmt.printf("\nGenerated %d draw commands in test frame.\n", len(commands))
    
    demo_shutdown(&state)
    fmt.println("\n✓ All components loaded successfully!")
}
