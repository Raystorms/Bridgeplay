# Bridgeplay design standard

Read this before you add or change any user-facing UI. It describes the UI as it is built
today (version 1, 2026-11), with the file that owns each value. The visual version, with
swatches, live components and screenshots, is [design/ui-design-standard.html](design/ui-design-standard.html): open
it straight from the file.

New screens reuse what is listed here. If nothing fits, say so in the PR instead of adding
a new colour, size or control.

## Who it is for

- **The people using it:** players on an Apple Silicon Mac who know Steam and do not know
  Wine. They want one answer, "can I play?", and then to be left alone.
- **The people reading this:** contributors and coding agents. Every rule has a value and a
  code location so it can be checked.

## Surfaces

| Surface | Built with | Owner |
|---|---|---|
| Main window: Status, Game Defaults, Prefixes, Prefix Backups, Guide | SwiftUI | `app/Sources/BridgeplayApp/Views/` |
| Setup Assistant (780 × 580) | SwiftUI | `Views/SetupAssistantView.swift`, `Views/SetupArt.swift` |
| Installer (780 × 580) | SwiftUI | `app/Sources/BridgeplayInstaller/InstallerView.swift` |
| Banners, sheets, the star card | SwiftUI | `Views/UpdateBanner.swift`, `PlayReportCard.swift`, `StarPromptCard.swift` |
| Quick settings sidebar and performance overlay, in the game | CoreGraphics on a CALayer | `overlay-shim/sidebar.m`, `overlay-shim/perfhud.m` |
| Bridgeplay tab in a game's Steam Properties | JavaScript and CSS patched into Steam | `dylib/feats/webpatch.c` |
| Rebuild and launch progress panel | AppKit | `Support/RebuildProgressWindow.swift` |
| Confirmations, alerts, file panels, menus, toolbar, tables, the update window, About | macOS and Sparkle draw them | see [Recorded exceptions](#recorded-exceptions) |
| DMG window background | HTML rendered to TIFF | `installer/dmg/background.html` |

The website (bridgeplay.dev) is not in this repository. The app's theme follows its
`styles.css`.

## Principles

1. **Black canvas, near-white type, hairlines.** Depth comes from three surface tones and a
   1 pt line. Shadows are only for things that float.
2. **The gradient is for emphasis only.** Violet to blue to pink marks progress, a value's
   extent, a switch that is on, the last step and one line of a headline. It is never a
   button fill or body text. Do not remove it from a surface that has it.
3. **One white button.** A row or a wizard step has at most one primary pill. The rest are
   hairline pills.
4. **Check first, ask second.** A row shows what Bridgeplay found. A button appears only for
   what the check could not do on its own.
5. **A row is a title, one short line and one control.**
6. **Loading has the shape of the content.** Skeletons for a page, a small spinner only next
   to work in progress.
7. **Never guess a value.** If the Mac does not report it, leave it out.
8. **Say what is kept.** Any text about installing, updating, repairing or removing says
   what happens to games, saves and settings.
9. **Do not interrupt.** Background news is a banner or a corner card, not an alert.
10. **Motion is quiet.** Ambient motion stops when the window is in the background or
    Reduce Motion is on.

## Foundations

### Colour

Tokens are `BP.*` in `app/Sources/BridgeplayUI/BridgeplayTheme.swift`. Use the token, not a
hex value.

| Token | Value | Use |
|---|---|---|
| `BP.bg` | `#000000` | Window, sidebar, page |
| `BP.raise` | `#0D0D0F` | Cards, banners, hover |
| `BP.raise2` | `#161618` | Selected row, tracks, badges, pressed secondary button |
| `BP.fg` | `#F5F5F7` | Titles, primary text |
| `BP.fg2` | `#A1A1A6` | Descriptions, values |
| `BP.fg3` | `#86868B` | Captions, footers, inactive |
| `BP.line` | white 8% | Card borders, dividers |
| `BP.lineStrong` | white 18% | Secondary button border, floating cards |
| `BP.violet` `BP.blue` `BP.pink` | `#8B7BFF` `#4FB3FF` `#FF7AC6` | The gradient's three stops |
| `BP.iridescent` | violet → blue → pink, left to right | Progress, switch on, emphasis text |
| `BP.iridescentDiagonal` | the same, top-left to bottom-right | Step numbers, the star |
| `BP.green` | `#30D158` | Ready, done |
| `BP.orange` | `#FF9F0A` | Needs attention |
| `BP.red` | `#FF453A` | Failed, missing |
| `BP.blue` as `.tint` | `#4FB3FF` | System controls, banner icons |

Rules:

- **Dark only.** `RootView`, the Setup Assistant and the installer force the dark scheme.
  There is no light theme to design for.
- **Status is a dot plus words.** `StatusTone` (`Views/StatusView.swift`): ok is a filled
  green dot, warning filled orange, bad filled red, info a hollow `fg2` ring, neutral a
  hollow `fg3` ring. The text next to it always says the state.
- **The gradient at 7% opacity** washes the CrossOver rows (`RowWash.crossOver`). That is the
  only tinted row.
- **In the game**, `perfhud.m` repeats the same values as hex (`ph_style`, `PH_RGB`), because
  C cannot import the Swift tokens. Change both files together.

### Type

`BP.sans(size, weight)` is Geist. `BP.display(size)` is Unbounded and is used for the
"Bridgeplay" wordmark only. Both are registered from
`app/Sources/BridgeplayUI/Resources/Fonts/`. `RootView` sets `BP.sans(13)` as the default.

| Role | Size / weight / tracking | Colour | Example |
|---|---|---|---|
| Page headline | 30 semibold, −1 | `fg` | Guide: "Bridgeplay lives in Steam" |
| Step title | 28 semibold, −0.9 | `fg` | "Check your Mac" |
| Hero headline | 24 semibold, −0.7 | `fg`, gradient when ready | "Ready to play" |
| Section title | 20 semibold, −0.5 | `fg` | "Good to know" |
| Sheet title | 17 semibold | `fg` | "Report Your Games" |
| Lead | 14 regular, line spacing 2 | `fg2` | Text under a step title |
| Row title (wizard) | 14 semibold, −0.2 | `fg` | "Rosetta 2" |
| Row title | 13 semibold, −0.1 | `fg` | "Block Steam client updates" |
| Body, value | 13 regular | `fg2` | "Close Steam before continuing." |
| Caption | 12 regular | `fg2` or `fg3` | Banner detail, card notes |
| Section header | 12 semibold, +0.2 | `fg2` | "Graphics" |
| Chip | 11 semibold | `fg` | "WineCX 11.17" |
| Eyebrow | 11 semibold, +0.9, uppercase | `fg3` | "STEP 2 OF 5" |
| Small | 11 regular or medium | `fg3` | Footers, credits, step labels, version |
| Wordmark | Unbounded 13 semibold | gradient | "Bridgeplay" |

Rules:

- Three weights: regular, medium, semibold. Bold appears only inside 24 pt badges.
- Numbers that change use `.monospacedDigit()`.
- Uppercase is for the eyebrow only.
- In the game, `perfhud.m` and `sidebar.m` use Geist through `ph_font`: title 17/600, row
  13/600, value 13/500 or 13/600, big number 22/600, label 10.5/500 with +0.5 tracking,
  small 11/400. The selected stop or segment is weight 650.

### Space and radius

There are no spacing tokens. These are the values in use; pick from them.

| Value | Where |
|---|---|
| 2 | Title to its caption |
| 6 | Between chips, between step segments |
| 8 | Between buttons, between a hero's lines |
| 12 | Icon to text, banner contents |
| 14 | Between wizard cards, star card padding |
| 16 | Banner side padding, row side padding |
| 20 | Page gutter (Status, Game Defaults), sheet padding |
| 24 | Hero inner padding, wizard footer |
| 28 | Wizard and installer content gutter |
| 32 / 40 | Guide gutter / gap between Guide sections |

| Radius | Where | Code |
|---|---|---|
| 12 | Cards, heroes, drawings | `BP.radius` |
| 8 | Sidebar item; overlay surfaces | `SidebarItem`, `ph_surface` |
| 7 | 24 pt badges, 32 pt game icon | `ToneBadge`, `gameIcon` |
| 6 | 22 pt step number | `GuideStep` |
| Capsule | Buttons, chips, switches, progress, skeleton bars | `PillButtonStyle` |
| 25% of size | The mark's tile | `BridgeplayMark` |

Rules:

- Rounded rectangles use `style: .continuous`.
- Borders are 1 pt, drawn inside (`strokeBorder`).
- Shadows only on floating things: the star card (black 55%, radius 18, y 8) and the Guide's
  drawings (black 50%, radius 18, y 10).

Sizes that repeat:

| Thing | Value |
|---|---|
| Main window | default 900 × 760, minimum 800 × 600 |
| Sidebar | 180 to 260 wide, ideal 200; item 32 high |
| Hero | 148 high, 20 from the sides |
| Game Defaults column | at most 680 wide |
| Guide column | at most 820 wide |
| Wizard and installer | 780 × 580, art rail 240 |
| Sheets | 440 or 460 wide; Report Your Games is 640 × 520 |
| Star card | 360 wide, 16 from the corner |
| Quick settings | 320 wide, full height of the game |
| Performance overlay | 28 high (FPS, Summary), 240 wide (Detailed), 12 from the corner |

### Motion

| What | Timing | Code |
|---|---|---|
| Button press: scale 0.97 | ease-out 0.18 s | `PillButtonStyle` |
| Switch, slider knob | ease-out 0.18 s | `BrandSwitch`, `BrandSlider` |
| Step labels | ease-out 0.2 s | `StepBar` |
| Row highlight | ease-in-out 0.3 s | `StatusView.engineRow` |
| Wizard page change | spring, response 0.42, damping 0.86 | `SetupAssistantView.pageSpring` |
| Wizard row resolving | spring, response 0.32, damping 0.8; first after 260 ms, then every 210 ms | `rowSpring`, `wave()` |
| Star card in and out | spring 0.45 s, bounce 0.18, from the bottom | `RootView` |
| Aurora shifting | ease-in-out 0.9 s; redraws at 30 fps | `Aurora` |
| Skeleton shimmer | linear 1.4 s, repeating | `Skeleton.swift` |

Rules:

- Read `accessibilityReduceMotion`. Slides become fades, the wizard shows all rows at once,
  shimmer and aurora stop.
- Ambient motion pauses when `appearsActive` is false.
- The in-game sidebar and overlay do not animate. The overlay redraws twice a second.

### Icons

- SF Symbols only, in the app and installer. No emoji, no custom icon set.
- Sidebar: `checklist`, `slider.horizontal.3`, `externaldrive`,
  `externaldrive.badge.timemachine`, `book`, at 13 pt medium in an 18 pt column.
- Small glyphs are 11 pt semibold (`xmark`, `arrow.counterclockwise`). Badge glyphs are 10 pt
  bold (`checkmark`, `exclamationmark`, `xmark`, `arrow.right`).
- Toolbar buttons are a title plus a symbol, with `.help` text: `arrow.clockwise`, `folder`,
  `trash`, `wrench.and.screwdriver`.
- A decorative icon gets `.accessibilityHidden(true)`. An icon-only button gets a label.
- The mark is `BridgeplayMark(size:)`: 22 in the lockup, 52 in the hero, 136 on the installer
  rail. The lockup is the mark, a 4.4 pt gap, then the wordmark. `GlassMark` is shown alone,
  never next to the wordmark.
- The in-game surfaces have no icons. They use text and key glyphs ("⌥⌘P", "↑↓").

## Components

Use these before building anything new.

| Need | Use | Where |
|---|---|---|
| Main action | `.buttonStyle(.pill)`, or `.pillLarge` in a wizard footer | `BridgeplayTheme.swift` |
| Other action | `.pillSecondary`, `.pillSecondaryLarge` | same |
| Way out (Back, Cancel, Not Now) | `.pillPlain` | same |
| On or off | `.toggleStyle(.brandSwitch)` | `Views/BrandSwitch.swift` |
| One of several | `Picker` in a menu, value tinted `BP.fg` | `GameDefaultsView.menu` |
| A number in a range | `BrandSlider` | `Views/GameDefaultsView.swift` |
| A check or a setting with its state | `StatusRow` in a grouped `Form` | `Views/StatusView.swift` |
| The same in a wizard | `SetupCard` + `WizardRow` + `SetupHairline` | `BridgeplayUI/SetupCard.swift`, `SetupAssistantView.swift` |
| A fact | `HeroChip` | `Views/StatusHero.swift` |
| Progress with a known amount | `GradientProgress` | `Views/SetupAssistantView.swift` |
| A download | `DownloadStrip` | `Views/DownloadStrip.swift` |
| Steps | `StepBar` + `StepHeader` | `Views/SetupAssistantView.swift` |
| Page loading | `SkeletonPage`, `SkeletonTable`, `SkeletonRow` + `.shimmer()` | `Views/Skeleton.swift` |
| Nothing to show | `ContentUnavailableView` with the page's symbol | `PrefixesView`, `BackupsView` |
| Background news | `UpdateBannerRow` above the split view | `Views/UpdateBanner.swift` |
| A destructive or costly choice | `.confirmationDialog` with a visible title | `StatusView`, `PrefixesView` |
| A list of items with columns | `Table` | `PrefixesView`, `BackupsView` |

### Buttons

- Pill: 28 high, Geist 13 semibold, 13 side padding. Large: 34 high, 14 semibold, 18 padding.
- Primary is white with black text. Pressed is white 85%. Disabled is `raise2` with `fg3` text.
- Secondary is clear with a 1 pt `lineStrong` border and `fg` text. Pressed fills `raise2`.
- Plain is `fg2` text with no border, for the left side of a wizard footer.
- The label is one line. Add `.fixedSize()` where a translation could squeeze it.
- A disabled button explains itself with `.help`, or the row's text says what to do first.
- Do: one `.pill` per row, primary on the right. Don't: two white pills side by side, or a
  gradient button.

### Switches, menus, sliders

- `BrandSwitch`: 38 × 22, 18 pt white knob, gradient when on, `raise2` with a `lineStrong`
  border when off, 40% opacity when disabled.
- A switch takes effect at once. If turning it on has a cost, the switch only opens a
  confirmation and the dialog's button makes the change (`BetaSwitch`, Block Steam client
  updates).
- A setting the user changed shows `ResetButton` (a small `arrow.counterclockwise`) and a
  context menu item "Reset to Bridgeplay's Default". Defaults show nothing.
- `BrandSlider`: 4 pt track, gradient up to the value, 16 pt white knob, the range's ends in
  11 pt `fg3` on each side. Arrow keys step by one.

### Rows and cards

- `StatusRow`: an 8 pt dot in a 10 pt column, 8 pt gap, title (13 semibold), value, optional
  detail, then trailing text, switch, buttons or a "More" menu (`ellipsis`). Its actions are
  repeated in the row's context menu.
- `WizardRow`: a 24 × 24 badge with radius 7, title (14 semibold), value (13), detail (12).
  The badge is a tone (`ToneBadge`: colour at 14% with its glyph), a step number on the
  diagonal gradient, or a symbol on `raise2`. Padding 16 × 13.
- A card is `BP.raise` with a 1 pt `BP.line` border and radius 12. Rows inside are divided
  by `SetupHairline`, inset 54 so it starts under the text.
- A hero (`StatusHero`, `DefaultsHero`) is the aurora and grid behind a 24 pt headline, one
  13 pt line and chips. One per page, at the top.

### Navigation

- The sidebar is fixed: the lockup, the pages, then credits, the library card and the
  version. Selected is `raise2` with `fg` semibold text. Hover is `raise` with `fg`. Rest is
  `fg3`. It never uses the system accent.
- A page sets `.navigationTitle` and puts its actions in the toolbar as `.primaryAction`.
- A flow is a `StepBar`: 3 pt segments, the gradient revealed up to the current step, and
  11 pt labels (current `fg` semibold, done `fg2`, to come `fg3`).

### Feedback and states

| Situation | Use | Example |
|---|---|---|
| A page is loading | Skeleton in the page's shape, with an accessibility label | "Checking", "Looking for prefixes" |
| Work is running | `ProgressView().controlSize(.small)` and what it is doing | "Downloading from …" |
| A known amount | `GradientProgress`, with "2 of 3" or bytes, speed and time left | Set Up step, `DownloadStrip` |
| Nothing yet | `ContentUnavailableView`: symbol, title, one sentence on when it fills | "No Prefixes" |
| It worked | `StatusRow` titled "Done", tone ok | Status, Prefixes |
| It failed | `StatusRow`, tone bad, the reason as its value, a remedy button, report actions in "More" | "Failed" |
| Needs the user | `StatusRow`, tone warning, one `.pill` | "Update available." |
| Background news | Banner: icon, 13 semibold title, 12 detail, `.pillSecondary` | "Bridgeplay <version> is ready to install" |
| A choice with a cost | `.confirmationDialog`: question as title, consequence as message | "Remove everything Bridgeplay has created?" |
| An optional ask | The corner card (`StarPromptCard`) | "Enjoying Bridgeplay?" |

Rules:

- Every page has all four states: loading, empty, failed, loaded.
- A failure never leaves the user without a next step: a button, a setting to open, or
  "Report".
- A confirmation's action button repeats the verb and the object ("Replace Steam", "Delete
  Prefix"). The other button is "Cancel". Destructive actions use `role: .destructive`.

## In the game and in Steam

- **Quick settings** (`sidebar.m`): a 320 pt panel on the right edge, `#0B0B0D` at 97%, with
  a 32% black scrim behind it. Side padding 22. A focused row gets one white 5% tint with
  radius 10. Ordered choices are a stepped slider, a number is a continuous slider, unordered
  choices are a segmented selector, on or off is a switch. The footer says what a change
  does and lists the keys.
- **Performance overlay** (`perfhud.m`): `#0D0D0F` at 86%, radius 8, 1 pt white 10% border,
  12 from the corner. Labels are 10.5 pt uppercase `fg2`, values 13 pt semibold `fg`. The
  frame-time line uses the gradient. Frames over budget are orange.
- **Bridgeplay tab in Steam Properties** (`webpatch.c`): uses Steam's own classes, so it
  looks like Steam, not like the app. Buttons are `#3D4450`, the main one `#1A9FFF`, radius
  2. Option names here must match the Guide page and `GameDefaultsView`.
- The Guide page and the Setup Assistant's art draw Steam in Steam's colours (`Steam` enum
  in `GuideView.swift`). They are drawings, not screenshots. No game art ships with
  Bridgeplay: covers come from the player's own Steam library cache.

## Copy and voice

Plain, short and specific. Say what happened, what happens next and what is kept.

| Kind | Rule | Example |
|---|---|---|
| Button, menu item, toolbar item | Title Case, verb first, names its object | "Install Steam", "Open Input Monitoring" |
| Page name, section header, setting name | Title Case | "Game Defaults", "Frame Rate Limit" |
| Headline, step title | Sentence case, no full stop | "Ready to play", "Check your Mac" |
| Row title for a state | Sentence case | "Steam is running" |
| Value or description | Full sentence with a full stop | "Not installed.", "Sharper, but slower." |
| Dialog title | A question, sentence case | "Block Steam client updates?" |
| Dialog button | The verb and the object, Title Case | "Block Updates", "Remove Everything" |
| Error | What happened, then what to do | "macOS kept Steam's old controller permission. In Input Monitoring, turn Steam off and on again, then restart Steam." |
| Empty | What will appear and when | "A prefix appears here once a Windows game has been launched through Bridgeplay." |
| Progress | Present participle and "…" | "Checking…", "Copying your files…" |

Rules:

- "…" (one character) ends a button that asks for more before acting ("Choose…", "Remove
  Copy…") and a status that is still running. Never three full stops.
- "could not", not "couldn't", in errors. No "Oops", no "Sorry", no exclamation marks.
- A path through the UI uses "›": "Steam Properties › Bridgeplay".
- Product names are written as their makers write them: Steam, CrossOver, WineCX, WineHQ,
  D3DMetal, DXMT, DXVK, Game Porting Toolkit, Rosetta 2, Metal HUD.
- Bridgeplay's own words: engine, prefix, compatibility tool, Game Defaults. Explain a Wine
  term the first time it is shown, in one clause.
- Sizes use the file byte style (`.byteCount(style: .file)`). Parts of a line are joined
  with " · ". Counts read "2 of 3".
- Apostrophes are straight in source strings.
- Every app and installer string is in `Localizable.xcstrings` in en, it, ru and zh-Hans.
  Run `make l10ncheck`.

## Definition of done

A new or changed screen is ready when every line is true.

- [ ] A player can say what the screen is for in one sentence.
- [ ] Colours are `BP.*` tokens. No new hex values.
- [ ] Type is `BP.sans` at a size and weight from the type table. No new sizes.
- [ ] Spacing and radii come from the tables above. Rounded rectangles are `.continuous`.
- [ ] Buttons are pill styles, with at most one `.pill` per row or step.
- [ ] Switches are `.brandSwitch`. Progress with a known amount is `GradientProgress`.
- [ ] The gradient is used for emphasis only, and was not removed from anything.
- [ ] Loading, empty and failed states exist. Failed offers a next step.
- [ ] Anything destructive asks first, and its text says what is kept.
- [ ] Copy follows the case and punctuation rules. No exclamation marks.
- [ ] Every new string is in en, it, ru and zh-Hans (`make l10ncheck`).
- [ ] A change of state animates for 0.45 s or less, and stops or fades under Reduce Motion.
- [ ] Icons are SF Symbols. Decorative ones are hidden from VoiceOver, icon-only buttons
      have a label, and combined rows read as one element.
- [ ] It works at the window's minimum size (800 × 600) and with the longest translation.
- [ ] Checked in the debug previews: `BridgeplayApp --setup-preview [--main] [--pane <name>]`
      and `BridgeplayInstaller --preview <state>` ([DEVELOPING.md](DEVELOPING.md)). Do not
      launch a built app only to look at UI.
- [ ] An option that also exists in Steam Properties › Bridgeplay, the Guide or the in-game
      sidebar has the same name and order in all of them.
- [ ] Screenshots in a PR or in docs show no game covers and no personal paths.

## Recorded exceptions

These differ from the rules on purpose. Do not "fix" them.

| Where | What | Why |
|---|---|---|
| The whole app | Dark only, no light theme | The brand is a black canvas (`BridgeplayTheme.swift`) |
| Confirmations, alerts, open panels, menus, toolbar, `Table`, About | Drawn by macOS in its own style | Standard behaviour, keyboard and VoiceOver for free |
| Update window | Drawn by Sparkle | `SPUStandardUpdaterController` |
| `ProgressPanel` (rebuild and launch progress) | System font, app icon at 64, follows the system appearance | Laid out like the alert that precedes it; shown by a helper while Steam is in front |
| Guide drawings, Setup Assistant's Steam art | Steam's colours, system font, radius 2 | They show what Steam looks like |
| Bridgeplay tab in Steam Properties | Steam's classes and colours | It lives inside Steam's page |
| `perfhud.m`, `sidebar.m` | Tokens repeated as hex; no SF Symbols; no animation | C in the game's process, without AppKit |
| `PillButtonStyle` border | `Capsule(style: .circular)` | The continuous curve leaves a tick at each end when AppKit redraws it |
| Wordmark | Unbounded | The only use of the display face |
| Setup art | Extra colours (`#7DFF8A` frame-rate green), monospaced digits | Imitates the Metal HUD |
| DMG background | Monospaced eyebrow and footer, radius 28 slots | Sits behind Finder icons |

## Known gaps

Found while writing version 1. They are inconsistencies, not rules. Do not copy them into
new UI. Fix them in their own PRs.

| # | Gap | Where |
|---|---|---|
| 1 | System buttons next to pill buttons: `.borderedProminent` (blue) and plain bordered | `PatchBanner`, `PlayReportCard`, `PlayReportConsent`, `BulkReportSheet`, Game Defaults "Apply" and "Open in Steam" |
| 2 | Two banner styles: `BP.raise` with a `BP.line` rule, and `.bar` material with a system `Divider`, `.headline` and system `.orange` | `UpdateBannerRow` against `PatchBanner`, `PlayReportCard`, `PlayReportThanks`, the report bar under the tables |
| 3 | Four switches: the brand switch (38 × 22, gradient), the in-game one (32 × 18, flat `#4FB3FF`), system toggles in the installer's last step, checkboxes in the play report | `BrandSwitch.swift`, `sidebar.m`, `InstallerView.swift`, `PlayReportCard.swift` |
| 4 | Installer downloads use the system `ProgressView` tinted blue, not `GradientProgress` | `InstallerView.swift` |
| 5 | Section headers: Game Defaults styles them (12 semibold, `fg2`); Status uses the system header | `GameDefaultsView.header`, `StatusView` |
| 6 | `StatusRow` uses `.secondary` and `.callout`; Game Defaults rows use `BP.fg2` and `BP.sans(12)` | `StatusView.swift`, `GameDefaultsView.swift` |
| 7 | The step bar and step header are written twice; the installer's copy colours finished steps `fg3` instead of `fg2` and does not animate | `SetupAssistantView.StepBar`, `InstallerView.steps` |
| 8 | The hero frame is written twice | `StatusHero`, `DefaultsHero` |
| 9 | Sheet titles are 15 in one sheet and 17 in the others; padding 20 and 22 | `WhatsNewSheet`, `PlayReportConsent`, `BulkReportSheet` |
| 10 | Hairline opacity: 8% in the app, 10% in the game, 10% and 13% in art | `BP.line`, `ph_style.line`, `SetupArt`, `GlassMark` |
| 11 | Sizes off the scale: 12.5, 15, 19 pt text; radius 6 without `.continuous` | `GuideView.SteamRow`, `WhatsNewSheet`, `InstallerView.rail`, `RowWash` |
| 12 | Case differs for the same kind of label: "Has issues" and "Didn't run" next to "Smooth"; "Don't show again" and "Don't Ask About This Game"; columns "Last used" and "Backed up" next to "Private Size" | `PlayReportCard`, `StarPromptCard`, `PrefixesView`, `BackupsView` |
| 13 | The in-game sidebar is sentence case ("Frame rate limit", "Auto"); the app is Title Case ("Frame Rate Limit", "Automatic") | `sidebar.m`, `GameDefaultsView` |
| 14 | Strings that are not localized: the engine rows on Status ("Free Wine Engine", "Download & Set Up", "Update & Set Up", "Rescan", the Game Porting Toolkit rows) | `StatusView.crossOverSection` |
| 15 | Languages differ by surface: app and installer have en, it, ru, zh-Hans; the Steam tab has en, zh, it; the in-game surfaces are English only; `Install.command` prints Indonesian | `webpatch.c` `NP_WEB_TEXT`, `sidebar.m`, `installer/Install.command` |
| 16 | The View menu's ⌘1 to ⌘5 order (Status, Prefixes, Prefix Backups, Guide, Game Defaults) is not the sidebar's order | `App.swift` |
| 17 | At the default window size the sidebar wraps the wordmark and cuts "Game Defaults" and "Prefix Backups" short. Seen in the debug preview at 900 × 760; check the release app | `RootView` |
| 18 | A failure is titled "Failed" in some places and "Something went wrong" in others; the installer marks it with an orange `exclamationmark.circle`, the app with red | `StatusView`, `GameDefaultsView`, `SetupAssistantView`, `InstallerView` |
| 19 | Copy that breaks the voice rules: "Thanks! Your report is on its way.", "Prefix rebuild failed!", five strings with "Please", one "couldn't" among twenty "could not" | `PlayReportCard`, `webpatch.c`, `Localizable.xcstrings` |
| 20 | The installer's first step is a lone spinner, not a skeleton | `InstallerView` `.checking` |
| 21 | No spacing tokens: values are literals in each view | all views |

## Where things live

| What | File |
|---|---|
| These rules | `docs/DESIGN.md` |
| The visual page and its screenshots | `docs/design/ui-design-standard.html`, `docs/design/img/` |
| Colours, fonts, pill buttons, the mark | `app/Sources/BridgeplayUI/BridgeplayTheme.swift` |
| Card and hairline | `app/Sources/BridgeplayUI/SetupCard.swift` |
| Font files | `app/Sources/BridgeplayUI/Resources/Fonts/` |
| Switch | `app/Sources/BridgeplayApp/Views/BrandSwitch.swift` |
| Status row, tones, patch banner | `Views/StatusView.swift` |
| Hero and chip | `Views/StatusHero.swift` |
| Skeletons | `Views/Skeleton.swift` |
| Banners | `Views/UpdateBanner.swift` |
| Slider, reset button, settings rows | `Views/GameDefaultsView.swift` |
| Step bar, wizard row, tone badge, gradient progress | `Views/SetupAssistantView.swift` |
| Aurora, grid, wizard art | `Views/SetupArt.swift` |
| Sidebar and window shell | `Views/RootView.swift` |
| Menus | `app/Sources/BridgeplayApp/App.swift` |
| Installer | `app/Sources/BridgeplayInstaller/InstallerView.swift` |
| App and installer strings | `Resources/Localization/Localizable.xcstrings` in each target |
| Dialog wording for prefixes and betas | `Model/PrefixPrompt.swift`, `Support/BetaUpdatesUI.swift` |
| In-game sidebar and overlay | `overlay-shim/sidebar.m`, `overlay-shim/perfhud.m` |
| Steam Properties tab | `dylib/feats/webpatch.c` |
| DMG background | `installer/dmg/background.html` |
| The mark as SVG | `helpers/icon/bridgeplay-mark.svg` |

## Keeping this current

A PR that changes a token, a shared component or a rule updates this file and
`docs/design/ui-design-standard.html` in the same PR. A PR that closes a known gap removes its row.
Screenshots in `docs/design/img/` come from the debug previews and from the overlay's own
drawing code, cropped tight. They must not show game covers or personal paths.
