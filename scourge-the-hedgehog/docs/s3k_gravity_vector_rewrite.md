# Gravity-vector rewrite

The prototype now has a physics boundary that treats gravity as a world-space
vector instead of a Y-velocity inversion.

## Player context

The player object keeps the context in its currently unused player bytes:

| Offset | Meaning |
| --- | --- |
| `$29` | gravity direction: down, right, up, left (`0..3`) |
| `$2A` | gravity mode: surface, zero-gravity, free-flight (`0..2`) |
| `$2B` | initialized, affected-by-gravity, free-move, super, flyer flags |
| `$2C` | transition timer/reserved for quarter-turn transitions |
| `$2E` | character physics profile |

The current candidate keeps velocity in native world X/Y fields. Surface mode
adds the selected gravity vector; zero-gravity and free-flight integrate the
existing velocity without acceleration.

## Monitor requests

The existing four-bit monitor content field now reserves the unused upper
range:

| Content | Request |
| --- | --- |
| `$0A` | gravity down |
| `$0B` | gravity right |
| `$0C` | gravity up |
| `$0D` | gravity left |
| `$0E` | zero gravity |
| `$0F` | restore down gravity |

The native S-monitor frame is used as a temporary visual placeholder. The
physics request is preserved separately so adding arrow art later will not
change monitor behavior.

## Character profiles

Standard, super, and flyer profiles share the same gravity kernel. Super and
flyer profiles remain gravity-capable when a directional field is active, but
their free-move permission lets them travel through zero-gravity fields
without being snapped to a surface. The profile entry point is deliberately
separate from form selection so future character packages can call it without
duplicating movement code.

## Current boundary

This candidate reuses the measured S1 cardinal collision and slope routines
through the active surface angle. Quarter-turn transition smoothing, rotated
wall artwork, gravity volumes, and a complete flying-input package remain
follow-up work. The ROM is statically validated; all monitor directions and
profiles still require visible emulator playtesting.
