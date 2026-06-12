# macOS Liquid Glass Design

## Product Intent

BTV HD Live is a native macOS streaming utility. It should feel like a quiet system tool: fast to enter, clear while playing, and out of the way once the stream is running.

## Core Principles

- Use a sidebar for channel navigation and a single focused playback surface for content.
- Keep global controls in the top toolbar, above the video, inside the window drag zone.
- Use Liquid Glass for controls and panels, not as decoration everywhere.
- Preserve the black video stage so the stream remains the visual priority.
- Reveal secondary controls only on hover or when state requires attention.
- Every primary action needs keyboard access and visible feedback.

## Layout

- Window: hidden title bar, transparent title area, native traffic lights retained by the system.
- Sidebar: 260 pt ideal width, compact channel rows, low-contrast material background.
- Detail: top toolbar, video surface, optional developer console.
- Overlay controls: bottom glass shelf shown on hover, with only stream metadata and immediate actions.

## Liquid Glass Usage

- macOS 26 and newer: use SwiftUI `glassEffect(_:in:)` and `GlassEffectContainer` for custom glass controls.
- macOS 13 through 25: fall back to `.ultraThinMaterial`, subtle white highlights, and hairline strokes.
- Glass shapes use continuous corners: 8 pt for small buttons, 13 to 16 pt for cards, capsules for compact status/action pills.
- Tints are reserved for active state, live state, and reload feedback.

## Reload Interaction

- `Command-R` reloads the active stream.
- Toolbar reload and overlay reload call the same action.
- Error retry also uses the same reload path.
- Reload feedback includes a spinning glyph, a transient glass toast, and updated status copy.
- Reload never changes channel selection or console state.

## Product Must-Haves

- Native video controls: play, pause, scrub/live timeline, volume, fullscreen, and system media behavior.
- Picture in Picture: enabled through the native player control surface on macOS.
- Reload stream: always reachable from the toolbar and `Command-R`.
- One sidebar trigger: use the system `NavigationSplitView` sidebar toggle, not a custom duplicate.
- Aspect handling: fit, fill, and stretch for different stream formats.
- Always-on-top: useful for live TV while working in other apps.
- Developer console: secondary, hidden by default, and never competing with playback.
- Clear recovery: loading, failure, and retry states must be obvious without exposing technical details first.

## Motion

- Sidebar and channel changes use spring animations with high damping.
- Reload uses a continuous clockwise rotation only while active.
- Toasts use move plus opacity transitions.
- Hover feedback is short and subtle, under 0.25 seconds.

## Accessibility

- Controls have help labels.
- The reload feature has a keyboard shortcut.
- Status indicators use text plus color, never color alone.
- Typography uses SF system rounded for UI labels and monospaced text only for technical console data.

## Implementation Notes

- Keep all streaming and AVFoundation behavior unchanged.
- Avoid web-style chrome. Use native AppKit window configuration and SwiftUI materials.
- Keep glass components reusable through `GlassModifiers.swift`.
- Prefer native AVKit controls for media behavior instead of recreating every playback affordance in SwiftUI.
