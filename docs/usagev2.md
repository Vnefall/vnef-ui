# VNEUI V2 Usage Guide

Complete guide for using the V2 advanced UI toolkit.

## Setup

```odin
import v2 "../v2"
import widgets "../v2/widgets"
import vn "../v2/vn"

// Create context
ctx: v2.UI_Context
v2.ui_init(&ctx)

// Optional: set text measurement callback
ctx.measure_text = my_measure_text_proc

// Optional: switch theme
ctx.theme = v2.theme_light()
```

## Frame Loop

```odin
// Build input struct each frame
input := v2.Input{
    mouse_pos     = {mx, my},
    mouse_down    = mouse_button_down,
    mouse_pressed = mouse_just_pressed,
    mouse_released= mouse_just_released,
    scroll        = {scroll_x, scroll_y},
    delta_time    = dt,
    
    // Keyboard
    key_escape    = is_key_pressed(.ESCAPE),
    key_enter     = is_key_pressed(.ENTER),
    key_backspace = is_key_pressed(.BACKSPACE),
    text_input    = get_text_input(),
    
    // Navigation (keyboard/gamepad)
    nav_up        = is_key_pressed(.UP),
    nav_down      = is_key_pressed(.DOWN),
    nav_confirm   = is_key_pressed(.ENTER),
    nav_cancel    = is_key_pressed(.ESCAPE),
}

v2.ui_begin_frame(&ctx, input)
// ... draw UI ...
commands := v2.ui_end_frame(&ctx)
```

---

## Widgets

### Button

```odin
// Simple button
if widgets.button(&ctx, rect, "Click Me").clicked {
    do_something()
}

// Configured button
result := widgets.button_config(&ctx, rect, {
    label = "Delete",
    style = my_danger_style,
    disabled = is_locked,
})
```

### Slider

```odin
// Basic 0-1 slider
result := widgets.slider(&ctx, rect, current_value)
volume = result.value

// Ranged slider with step
result := widgets.slider_config(&ctx, rect, brightness, {
    min = 0,
    max = 100,
    step = 5,
    show_value = true,
})

// Progress bar (read-only)
widgets.progress_bar(&ctx, rect, download_percent)
```

### Toggle / Switch

```odin
// Checkbox style
result := widgets.toggle(&ctx, rect, is_enabled, "Enable Feature")
is_enabled = result.value

// iOS switch style
result := widgets.switch_toggle(&ctx, rect, is_on)
```

### Text Input

```odin
input_state: widgets.Text_Input_State

result := widgets.text_input(&ctx, rect, "username", &username_text, &input_state, {
    placeholder = "Enter username...",
    max_length = 20,
})

if result.submitted {
    login(result.text)
}

// Password field
widgets.text_input(&ctx, rect, "password", &password, &pw_state, {
    placeholder = "Password",
    password = true,
})
```

### Tabs

```odin
tab_items := []widgets.Tab_Item{
    {id = "general", label = "General"},
    {id = "audio", label = "Audio"},
    {id = "controls", label = "Controls"},
}

result := widgets.tabs(&ctx, tab_rect, tab_items, selected_tab)
if result.changed {
    selected_tab = result.selected_index
}
```

### Dropdown

```odin
dropdown_state: widgets.Dropdown_State

options := []string{"Low", "Medium", "High", "Ultra"}
result := widgets.dropdown(&ctx, rect, options, selected_quality, &dropdown_state)

if result.changed {
    selected_quality = result.selected_index
    apply_quality(options[selected_quality])
}
```

### Radio Group

```odin
languages := []string{"English", "日本語", "한국어", "中文"}
result := widgets.radio_group(&ctx, rect, languages, selected_lang, {
    layout = .Column,
})
selected_lang = result.selected_index
```

### Scrollable List

```odin
list_state: widgets.List_State

items := []string{"Save 1", "Save 2", "Save 3", ...}
result := widgets.scrollable_list(&ctx, rect, items, &list_state, {
    selectable = true,
    item_height = 40,
})

if result.clicked_index >= 0 {
    load_save(result.clicked_index)
}
```

---

## VN Components

### Text Printer (Typewriter)

```odin
printer_state: vn.Text_Printer_State

// Set new text
vn.text_printer_set(&printer_state, "Hello, this text will appear character by character...")

// Each frame
complete, advance := vn.text_printer(&ctx, text_rect, &printer_state, {
    char_speed = 0.03,           // 30ms per char
    punctuation_delay = 0.15,    // Extra delay for . ! ?
    auto_delay = 2.0,            // Auto-advance after 2s
})

if advance {
    show_next_dialogue()
}

// Controls
vn.text_printer_skip(&printer_state)      // Skip to end
vn.text_printer_set_auto(&printer_state, true)  // Enable auto-advance
```

### Dialogue Box

```odin
dialogue_state: vn.Dialogue_Box_State

// Set dialogue
vn.dialogue_set(&dialogue_state, "Character Name", "This is what they say...", portrait_id)

// Render
complete, advance := vn.dialogue_box(&ctx, screen_rect, &dialogue_state, {
    mode = .ADV,           // or .NVL for novel style
    height = 200,
    show_portrait = true,
})

if advance {
    next_line()
}
```

### Choice Menu

```odin
choice_state: vn.Choice_Menu_State

choices := []vn.Choice_Item{
    vn.make_choice("Go left"),
    vn.make_choice("Go right"),
    vn.make_choice_conditional("Secret path", has_key),  // Only if has_key is true
}

result := vn.choice_menu(&ctx, bounds, choices, &choice_state, {
    timed = true,
    time_limit = 10,      // 10 second limit
    default_index = 0,    // Select first if time runs out
})

if result.confirmed {
    switch result.selected_index {
    case 0: go_left()
    case 1: go_right()
    case 2: secret_path()
    }
}
```

### Backlog

```odin
backlog_state: vn.Backlog_State
vn.backlog_init(&backlog_state)

// Add entries as dialogue plays
vn.backlog_push(&backlog_state, "Speaker", "Dialogue text...", voice_id)

// Show backlog overlay
if show_backlog {
    voice_replay, close := vn.backlog(&ctx, bounds, &backlog_state)
    if voice_replay > 0 {
        play_voice(voice_replay)
    }
    if close {
        show_backlog = false
    }
}
```

### CG Gallery

```odin
gallery_state: vn.CG_Gallery_State

cg_items := []vn.CG_Item{
    {id = 1, image_id = 1, thumbnail_id = 1, unlocked = true, title = "Scene 1"},
    {id = 2, image_id = 2, thumbnail_id = 2, unlocked = false, title = "???"},
}

result := vn.cg_gallery(&ctx, bounds, cg_items, &gallery_state, {
    cols = 4,
    rows = 3,
})

if result.close_requested {
    hide_gallery()
}
```

### Quick Menu

```odin
quick_state: vn.Quick_Menu_State
quick_state.visible = true

result := vn.quick_menu(&ctx, bounds, &quick_state)

if result.was_clicked {
    switch result.clicked {
    case .Save:   open_save_menu()
    case .Load:   open_load_menu()
    case .Auto:   // Automatically toggled
    case .Skip:   // Automatically toggled
    case .Log:    show_backlog = true
    case .Config: open_settings()
    }
}
```

### Confirmation Dialog

```odin
if show_confirm {
    result := vn.confirm_dialog(&ctx, bounds, {
        title = "Quit Game?",
        message = "Unsaved progress will be lost.",
        confirm_text = "Quit",
        cancel_text = "Cancel",
        destructive = true,
    })
    
    if result == .Confirmed {
        quit_game()
    } else if result == .Cancelled {
        show_confirm = false
    }
}
```

### Music Room

```odin
music_state: vn.Music_Room_State

tracks := []vn.Music_Track{
    {id = 1, title = "Main Theme", artist = "Composer", unlocked = true},
    {id = 2, title = "Battle", artist = "Composer", unlocked = true},
    {id = 3, title = "???", unlocked = false},
}

result := vn.music_room(&ctx, bounds, tracks, &music_state)

if result.play_track >= 0 {
    play_music(tracks[result.play_track].id)
}
if result.close {
    hide_music_room()
}
```

---

## Theming

```odin
// Switch to light theme
ctx.theme = v2.theme_light()

// Customize colors
ctx.theme.colors.accent = v2.color_rgba8(255, 100, 100, 255)
ctx.theme.colors.bg_primary = v2.color_rgba8(20, 20, 25, 255)

// Custom component style
my_button_style := ctx.theme.button
my_button_style.corner_radius = 20
my_button_style.bg_color = v2.color_rgba8(100, 50, 200, 255)
```

---

## Animation

```odin
// Start a tween
v2.tween_start(&ctx, widget_id, 0, 1, 0.5, .Ease_Out)

// Update and get value
value, active := v2.tween_update(&ctx, widget_id, dt)

// Easing functions: Linear, Ease_In, Ease_Out, Ease_In_Out, Bounce, Elastic, Back
alpha := v2.ease(progress, .Elastic)

// Spring animation
spring := v2.spring_default(0)
v2.spring_set_target(&spring, 100)
v2.spring_update(&spring, dt)
current := spring.value
```

---

## Rendering Commands

After `ui_end_frame()`, process the draw commands with your renderer:

```odin
for cmd in commands {
    switch cmd.kind {
    case .Rect:
        draw_filled_rect(cmd.rect, cmd.color)
        
    case .Rounded_Rect:
        draw_rounded_rect(cmd.rect, cmd.radius, cmd.color)
        
    case .Border:
        draw_border(cmd.rect, cmd.radius, cmd.border_width, cmd.color)
        
    case .Text:
        draw_text(cmd.text, cmd.rect, cmd.font_id, cmd.font_size, cmd.color, cmd.align)
        
    case .Image:
        draw_image(cmd.image_id, cmd.rect, cmd.color)
        
    case .Scissor_Push:
        push_scissor(cmd.rect)
        
    case .Scissor_Pop:
        pop_scissor()
        
    case .Line:
        draw_line(cmd.p1, cmd.p2, cmd.thickness, cmd.color)
    }
}
```
