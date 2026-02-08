# VNEUI V2 - Structure & Components

Advanced UI toolkit for visual novel development in Odin. Renderer-agnostic, data-driven design matching Ren'Py and Naninovel capabilities.

## Directory Structure

```
v2/
├── types.odin           # Core types: Vec2, Rect, Color, Size, Anchor, Input, Widget_State
├── context.odin         # UI_Context, lifecycle, focus, input scopes, toasts
├── draw.odin            # Draw commands: rect, rounded_rect, border, text, image, scissor
├── theme.odin           # Theme system with dark/light variants, typography, spacing
├── constraints.odin     # Constraint-based layout: anchors, flex, grid
├── animation.odin       # Easing (7 types), tweens, transitions, spring physics
│
├── widgets/             # Standard UI widgets
│   ├── button.odin      # Button with states, icons, shadows
│   ├── label.odin       # Labels, headings, separators
│   ├── panel.odin       # Panels, cards, modals
│   ├── slider.odin      # Sliders, progress bars
│   ├── toggle.odin      # Checkboxes, switches
│   ├── text_input.odin  # Text input with cursor, password mode
│   └── advanced.odin    # Tabs, dropdown, radio group, scrollable list
│
└── vn/                  # Visual Novel components
    ├── text_printer.odin   # Typewriter text effect
    ├── dialogue_box.odin   # ADV/NVL dialogue with portraits
    ├── choice_menu.odin    # Branching choices with timer
    ├── backlog.odin        # Dialogue history viewer
    ├── cg_gallery.odin     # Image gallery with unlock states
    └── extras.odin         # Quick menu, confirm dialog, music room
```

## Components Reference

### Core Files
| File | Purpose |
|------|---------|
| `types.odin` | Geometry (Vec2, Rect), Color, Size (px/%), Input, Draw_Command |
| `context.odin` | UI_Context, frame lifecycle, focus management, input scopes |
| `draw.odin` | push_rect, push_text, push_image, color helpers |
| `theme.odin` | Theme struct, dark/light presets, Style per component |
| `constraints.odin` | Anchor2, Size2, flex/grid layout helpers |
| `animation.odin` | ease(), tween_start/update, transition_apply, Spring |

### Standard Widgets (`widgets/`)
| Widget | Proc | Features |
|--------|------|----------|
| **Button** | `button()`, `button_config()` | States, icons, shadows, focus rings |
| **Label** | `label()`, `heading()`, `separator()` | Wrap, muted styles, spacers |
| **Panel** | `panel_begin/end()`, `card()`, `modal()` | Background, border, layout |
| **Slider** | `slider()`, `progress_bar()` | Drag, keyboard, value display |
| **Toggle** | `toggle()`, `switch_toggle()` | Checkbox, iOS switch |
| **Text Input** | `text_input()` | Cursor, placeholder, password |
| **Tabs** | `tabs()` | Tab bar with indicator |
| **Dropdown** | `dropdown()` | Select list, scroll, keyboard nav |
| **Radio** | `radio_group()` | Single selection, row/column |
| **List** | `scrollable_list()` | Virtual scroll, selection |

### VN Components (`vn/`)
| Component | Proc | Features |
|-----------|------|----------|
| **Text Printer** | `text_printer()` | Typewriter, punctuation delay, auto |
| **Dialogue Box** | `dialogue_box()` | ADV/NVL, speaker plate, portraits |
| **Choice Menu** | `choice_menu()` | Timed, conditional, keyboard |
| **Backlog** | `backlog()` | Scroll history, voice replay |
| **CG Gallery** | `cg_gallery()` | Paginated, locked, fullscreen |
| **Quick Menu** | `quick_menu()` | Save/Load/Auto/Skip buttons |
| **Confirm** | `confirm_dialog()` | Confirm/cancel, destructive |
| **Music Room** | `music_room()` | Track list, playback |

## Quick Usage

```odin
import v2 "../v2"
import widgets "../v2/widgets"
import vn "../v2/vn"

// Initialize
ctx: v2.UI_Context
v2.ui_init(&ctx)

// Each frame
v2.ui_begin_frame(&ctx, input)

// Draw widgets
if widgets.button(&ctx, rect, "Click Me").clicked {
    // Handle click
}

widgets.slider(&ctx, slider_rect, &volume)
vn.dialogue_box(&ctx, bounds, &dialogue_state)

// Get draw commands
commands := v2.ui_end_frame(&ctx)

// Render with your backend (SDL, Raylib, etc.)
for cmd in commands {
    switch cmd.kind {
    case .Rect:         render_rect(cmd)
    case .Rounded_Rect: render_rounded_rect(cmd)
    case .Text:         render_text(cmd)
    case .Image:        render_image(cmd)
    // ...
    }
}
```

## Verification

```bash
odin check v2        # ✓ Compiles (no main = library)
odin check demo_v2   # ✓ Compiles
```