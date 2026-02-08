package vneuiv2

import "core:math"

//
// ANIMATION SYSTEM - Easing, tweens, and transitions
//

// Easing functions
ease :: proc(t: f32, kind: Ease_Kind) -> f32 {
    switch kind {
    case .Linear:
        return t
    case .Ease_In:
        return t * t
    case .Ease_Out:
        return 1 - (1 - t) * (1 - t)
    case .Ease_In_Out:
        return t < 0.5 ? 2 * t * t : 1 - (-2 * t + 2) * (-2 * t + 2) / 2
    case .Bounce:
        return ease_bounce(t)
    case .Elastic:
        return ease_elastic(t)
    case .Back:
        return ease_back(t)
    }
    return t
}

ease_bounce :: proc(t: f32) -> f32 {
    n1: f32 = 7.5625
    d1: f32 = 2.75
    
    x := t
    if x < 1 / d1 {
        return n1 * x * x
    } else if x < 2 / d1 {
        x -= 1.5 / d1
        return n1 * x * x + 0.75
    } else if x < 2.5 / d1 {
        x -= 2.25 / d1
        return n1 * x * x + 0.9375
    } else {
        x -= 2.625 / d1
        return n1 * x * x + 0.984375
    }
}

ease_elastic :: proc(t: f32) -> f32 {
    if t == 0 do return 0
    if t == 1 do return 1
    
    c4: f32 = (2 * math.PI) / 3
    return math.pow_f32(2, -10 * t) * math.sin_f32((t * 10 - 0.75) * c4) + 1
}

ease_back :: proc(t: f32) -> f32 {
    c1: f32 = 1.70158
    c3 := c1 + 1
    
    return 1 + c3 * math.pow_f32(t - 1, 3) + c1 * math.pow_f32(t - 1, 2)
}

//
// TWEEN MANAGEMENT
//

tween_start :: proc(ctx: ^UI_Context, id: u64, from, to, duration: f32, ease_kind: Ease_Kind) {
    ctx.tweens[id] = Tween{
        from     = from,
        to       = to,
        duration = duration,
        elapsed  = 0,
        ease     = ease_kind,
        active   = true,
    }
}

tween_update :: proc(ctx: ^UI_Context, id: u64, dt: f32) -> (f32, bool) {
    tween, ok := ctx.tweens[id]
    if !ok || !tween.active {
        return 0, false
    }
    
    tween.elapsed += dt
    if tween.elapsed >= tween.duration {
        tween.elapsed = tween.duration
        tween.active = false
    }
    
    ctx.tweens[id] = tween
    
    t := tween.elapsed / tween.duration
    eased := ease(t, tween.ease)
    value := lerp(tween.from, tween.to, eased)
    
    return value, tween.active
}

tween_value :: proc(ctx: ^UI_Context, id: u64) -> f32 {
    tween, ok := ctx.tweens[id]
    if !ok do return 0
    
    t := tween.elapsed / tween.duration
    eased := ease(t, tween.ease)
    return lerp(tween.from, tween.to, eased)
}

tween_active :: proc(ctx: ^UI_Context, id: u64) -> bool {
    tween, ok := ctx.tweens[id]
    return ok && tween.active
}

tween_stop :: proc(ctx: ^UI_Context, id: u64) {
    delete_key(&ctx.tweens, id)
}

//
// TRANSITION MANAGEMENT
//

transition_start :: proc(ctx: ^UI_Context, id: u64, kind: Transition_Kind, duration: f32, reverse: bool = false) {
    ctx.transitions[id] = Transition{
        kind      = kind,
        duration  = duration,
        progress  = reverse ? 1 : 0,
        active    = true,
        reversing = reverse,
    }
}

transition_update :: proc(ctx: ^UI_Context, id: u64, dt: f32) -> f32 {
    trans, ok := ctx.transitions[id]
    if !ok do return 1
    
    if !trans.active do return trans.progress
    
    step := dt / trans.duration
    if trans.reversing {
        trans.progress -= step
        if trans.progress <= 0 {
            trans.progress = 0
            trans.active = false
        }
    } else {
        trans.progress += step
        if trans.progress >= 1 {
            trans.progress = 1
            trans.active = false
        }
    }
    
    ctx.transitions[id] = trans
    return trans.progress
}

transition_progress :: proc(ctx: ^UI_Context, id: u64) -> f32 {
    trans, ok := ctx.transitions[id]
    if !ok do return 1
    return trans.progress
}

transition_active :: proc(ctx: ^UI_Context, id: u64) -> bool {
    trans, ok := ctx.transitions[id]
    return ok && trans.active
}

transition_apply_rect :: proc(rect: Rect, kind: Transition_Kind, progress: f32) -> Rect {
    t := ease(progress, .Ease_Out)
    
    switch kind {
    case .None:
        return rect
    case .Fade:
        return rect  // Fade only affects opacity
    case .Slide_Left:
        return Rect{rect.x - rect.w * (1 - t), rect.y, rect.w, rect.h}
    case .Slide_Right:
        return Rect{rect.x + rect.w * (1 - t), rect.y, rect.w, rect.h}
    case .Slide_Up:
        return Rect{rect.x, rect.y - rect.h * (1 - t), rect.w, rect.h}
    case .Slide_Down:
        return Rect{rect.x, rect.y + rect.h * (1 - t), rect.w, rect.h}
    case .Scale:
        scale := t
        new_w := rect.w * scale
        new_h := rect.h * scale
        return Rect{
            rect.x + (rect.w - new_w) / 2,
            rect.y + (rect.h - new_h) / 2,
            new_w,
            new_h,
        }
    }
    return rect
}

transition_apply_opacity :: proc(kind: Transition_Kind, progress: f32) -> f32 {
    switch kind {
    case .Fade:
        return ease(progress, .Ease_Out)
    case .Scale:
        return ease(progress, .Ease_Out)
    case .None, .Slide_Left, .Slide_Right, .Slide_Up, .Slide_Down:
        return 1
    }
    return 1
}

//
// ANIMATED VALUES
//

// Smoothly animate a value toward target
anim_smooth :: proc(current, target, speed, dt: f32) -> f32 {
    diff := target - current
    step := diff * clamp(speed * dt, 0, 1)
    
    // Snap if very close
    if abs(diff) < 0.001 do return target
    return current + step
}

// Spring animation
Spring :: struct {
    value:      f32,
    velocity:   f32,
    target:     f32,
    stiffness:  f32,
    damping:    f32,
}

spring_default :: proc(value: f32) -> Spring {
    return Spring{
        value     = value,
        velocity  = 0,
        target    = value,
        stiffness = 300,
        damping   = 20,
    }
}

spring_update :: proc(s: ^Spring, dt: f32) {
    // Simple spring physics
    force := (s.target - s.value) * s.stiffness
    damping := s.velocity * s.damping
    acceleration := force - damping
    
    s.velocity += acceleration * dt
    s.value += s.velocity * dt
    
    // Snap if close and slow
    if abs(s.target - s.value) < 0.001 && abs(s.velocity) < 0.001 {
        s.value = s.target
        s.velocity = 0
    }
}

spring_set_target :: proc(s: ^Spring, target: f32) {
    s.target = target
}

abs :: proc(v: f32) -> f32 {
    return v < 0 ? -v : v
}
