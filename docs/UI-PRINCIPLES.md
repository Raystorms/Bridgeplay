# UI principles

Rules for every screen Bridgeplay draws: the app (`app/Sources/`, SwiftUI), the Bridgeplay
panel in Steam's game properties (`dylib/feats/webpatch.c`) and the in-game quick settings and
overlay (`overlay-shim/sidebar.m`, `perfhud.m`). Each rule is something a reviewer can check on a
screenshot. Colours and fonts come from `app/Sources/BridgeplayUI/BridgeplayTheme.swift` (`BP`).

## Each place keeps its host's look

- **Do** use the host's own controls: SwiftUI `Form`, `Toggle(.switch)`, `Picker`, `Slider` in
  the app; Steam's own components (`XY` section, `m` dropdown, `Yh` toggle, its `SliderField`)
  in the Steam panel; the sidebar's drawn controls in game.
- **Do** follow the host's layout: in Steam a section is a title, an optional grey description
  under it (`.MSCXDetail`, as Steam's "Steam Cloud" section), then its controls. In the app a
  row is title and caption on the left, the control on the right.
- **Don't** invent a control where the host has one, or copy one host's look into another.

## Spacing and padding

- **Don't** let text, a control or a label touch a card's or row's edge. Keep the host's inset
  (app: the `Form` row inset plus `StatusMetrics.textInset`; sidebar: `sb_pad`/`sb_card_pad`).
- **Do** keep controls in one column: every row on a page ends its control at the same x. A
  control that appears or disappears (a reset menu) keeps its slot, so nothing shifts when a
  value changes.
- **Do** group tightly what belongs together (a slider and the switch that applies it, a value
  and its range labels) and separate settings more generously.
- **Don't** add boxes, borders or dividers to make up for weak grouping.

## Labels, descriptions and wording

- **Do** give each setting a short title (2–4 words) and, when needed, one short description
  (one sentence, two at most, about 100 characters). The description says what the title
  can't: when it applies, what it leaves alone, a shortcut.
- **Don't** put the description in brackets after the title, in a section header, or repeat
  what the control already shows (its value, its range, "on"/"off").
- **Do** use the same name for the same setting everywhere: Performance Overlay, Frame Rate
  Limit, Enable Frame Limit, Scaling Filter, MetalFX Upscaling, Frame Generation. Case follows
  the host: Title Case in the app and Steam section titles, sentence case in the sidebar and
  Steam row labels ("Enable frame limit").
- **Do** write the same description in the same words where two places say the same thing
  (app caption, Steam description, Guide drawing).
- **Do** add every new user-facing string in en, it, ru and zh-Hans (`make l10ncheck`); Steam
  panel strings carry en, zh and it through `npL`. Check the longest translation still fits.

## Sliders, switches and selectors

- **Do** use a slider for an ordered range (frame rate), a selector that shows every name for
  unordered choices (scaling filter), a switch for on or off.
- **Do** show a slider's value on its title line (app, sidebar) or under it (Steam), in tabular
  figures with the unit ("60 FPS").
- **Do** name a slider's two ends under the track ends, small and dim (app: caption, tertiary;
  Steam: `showBookendLabels`; sidebar: `sb_draw_range`), never squeezed against the track.
- **Do** dim a control its switch turns off, and keep its value: lower contrast and no accent
  colour on the fill (grey in the sidebar and Steam, the system disabled look in the app). The
  kept value stays readable. Switching back on restores it.
- **Do** keep a switch right under the control it applies, inside the same group.
- **Don't** hide a reset or other action behind a control that is bigger than the control it
  belongs to; a reset is a small borderless menu at the row's end, and also in the context menu.

## Colour and contrast (dark theme)

- **Do** keep body and description text at 4.5:1 or more against its background, and large
  titles and the kept value of a dimmed control at 3:1 or more. Steam's description grey
  `#9DA3A9` on `#1F262F` is about 6:1; the app uses `.secondary` and `.tertiary`, never a
  hand-picked grey.
- **Do** use the accent only for state (on, selected, a value's extent) and the brand gradient
  (`BP.iridescent`) only where it marks a value's extent: a slider fill up to the thumb, progress,
  the frame-time line. Never remove it everywhere; never use it as decoration.
- **Don't** tint range labels or captions with the accent.

## Same settings, three places

The performance controls exist in the sidebar, Game Defaults and Steam's panel. They keep the
same order (Performance Overlay, Frame Rate Limit with Enable Frame Limit, Scaling Filter), the
same names, the same values and the same off-state behaviour. A change to one is checked in
the other two, and in the Guide's drawing of the Steam panel (`GuideView.swift`).

## Design check

A UI change is not done until:

1. Tight before/after crops of just the changed section are captured from the real app,
   Steam and game (never full screen), including the off, disabled and "set by you" states.
2. Each rule above is checked on those crops: edges, one control column, short titles and
   descriptions, range labels, dimmed state keeps its value, contrast, same words elsewhere.
3. The crops and anything that could not be checked go in the PR.
