# Bridgeplay design standard

Read this before touching any UI. It records the UI as built (version 2, 2026-11), with the
value and owner of each rule. See it rendered in
[design/ui-design-standard.html](design/ui-design-standard.html).

Our users are Mac players who know Steam and do not know Wine. Reuse what is here. If
nothing fits, say so in the PR; do not add a colour, size or control.

## Principles

1. **Answer "can I play?" first.** One headline, then the details.
2. **When unsure, do what macOS does.** Standard controls, dialogs, menus and wording.
3. **Black canvas, near-white type, hairlines.** No shadows, except on things that float.
4. **The gradient marks emphasis only:** progress, a value's extent, on, done. Never a
   button. Never removed.
5. **One white button** per row or step.
6. **Say what is kept** whenever something installs, repairs or removes.
7. **Stay quiet.** News waits in a banner. Motion stops under Reduce Motion.

## Leave to macOS

| Need | Use | Not |
|---|---|---|
| A choice with a cost | `.confirmationDialog`, title visible | A custom modal |
| Page actions | Toolbar items with a symbol and `.help` | Buttons in the page |
| Commands | The menu bar, with ⌘ shortcuts | A hamburger or gear menu |
| A list with columns | `Table` | A hand-built grid |
| Nothing to show | `ContentUnavailableView` | "No data" |
| Choosing a file | `NSOpenPanel` | A path field |
| Updates, About | Sparkle's window, the standard About panel | Our own |

## Colour

Tokens: `BP.*` in `app/Sources/BridgeplayUI/BridgeplayTheme.swift`. The app is dark only.

| Token | Value | Use |
|---|---|---|
| `bg` | `#000000` | Window, sidebar, page |
| `raise` | `#0D0D0F` | Cards, banners, hover |
| `raise2` | `#161618` | Selected, tracks, badges |
| `fg` | `#F5F5F7` | Titles |
| `fg2` | `#A1A1A6` | Descriptions, values |
| `fg3` | `#86868B` | Captions, inactive |
| `line` | white 8% | Borders, dividers |
| `lineStrong` | white 18% | Secondary button, floating card |
| `iridescent` | `#8B7BFF` → `#4FB3FF` → `#FF7AC6` | Progress, switch on, emphasis |
| `green` `orange` `red` | `#30D158` `#FF9F0A` `#FF453A` | Ready · needs attention · failed |
| `blue` | `#4FB3FF` | `.tint` for system controls, banner icons |

- Status is a dot plus words (`StatusTone`): filled green, orange or red; a hollow ring for
  info (`fg2`) and neutral (`fg3`).
- Selection is `raise2`, never the system accent.
- `perfhud.m` repeats these as hex (`ph_style`). Change both together.

## Type

Geist via `BP.sans(size, weight)`; default 13. Unbounded (`BP.display`) is the wordmark only.

| Role | Size / weight / tracking | Colour |
|---|---|---|
| Page headline | 30 semibold, −1 | `fg` |
| Step title | 28 semibold, −0.9 | `fg` |
| Hero headline | 24 semibold, −0.7 | `fg`; gradient when ready |
| Section title | 20 semibold, −0.5 | `fg` |
| Sheet title | 17 semibold | `fg` |
| Lead | 14 regular | `fg2` |
| Row title | 13 semibold, −0.1 (wizard: 14, −0.2) | `fg` |
| Body, value | 13 regular | `fg2` |
| Caption | 12 regular | `fg2` or `fg3` |
| Section header | 12 semibold, +0.2 | `fg2` |
| Chip | 11 semibold | `fg` |
| Eyebrow | 11 semibold, +0.9, uppercase | `fg3` |
| Small | 11 regular or medium | `fg3` |

- Weights: regular, medium, semibold.
- Changing numbers use `.monospacedDigit()`.
- In the game (`ph_font`): title 17/600, row 13/600, value 13/500, big value 22/600, label
  10.5/500 +0.5, small 11/400.

## Space, radius, size

There are no spacing tokens. Pick from the values in use.

| Space | Where |
|---|---|
| 2 | Title to caption |
| 6 · 8 | Between chips · between buttons |
| 12 | Icon to text |
| 16 | Row and banner side padding |
| 20 | Page gutter, sheet padding |
| 24 · 28 | Hero padding · wizard gutter |

| Radius | Where |
|---|---|
| 12 (`BP.radius`) | Cards, heroes |
| 8 | Sidebar item, in-game surfaces |
| 7 | 24 pt badge, 32 pt game icon |
| Capsule | Buttons, chips, switches, progress |

- Rounded rectangles are `.continuous`. Borders are 1 pt, inside.

| Thing | Size |
|---|---|
| Main window | 900 × 760, minimum 800 × 600 |
| Sidebar | 180 to 260 wide; item 32 high |
| Hero | 148 high |
| Settings column · Guide column | at most 680 · 820 wide |
| Wizard, installer | 780 × 580; art rail 240 |
| Sheets | 440 or 460 wide |
| Quick settings | 320 wide, side padding 22 |
| Performance overlay | 28 high; Detailed 240 wide; 12 from the corner |

## Motion

| What | Timing | Code |
|---|---|---|
| Press (scale 0.97), switch, slider knob | ease-out 0.18 s | `PillButtonStyle`, `BrandSwitch`, `BrandSlider` |
| Step labels | ease-out 0.2 s | `StepBar` |
| Row highlight | ease-in-out 0.3 s | `StatusView.engineRow` |
| Wizard page | spring 0.42 / 0.86 | `pageSpring` |
| Wizard rows | spring 0.32 / 0.8; 260 ms, then every 210 ms | `rowSpring`, `wave()` |
| Corner card | spring 0.45 s, bounce 0.18 | `RootView` |
| Aurora | ease-in-out 0.9 s, 30 fps | `Aurora` |
| Skeleton shimmer | linear 1.4 s | `Skeleton.swift` |

- Under `accessibilityReduceMotion`: fades only; shimmer and aurora stop.
- Ambient motion pauses when `appearsActive` is false.
- Nothing animates in the game.

## Icons

- SF Symbols only. No emoji.
- Sidebar: 13 pt medium in an 18 pt column. Small glyphs: 11 semibold. Badge glyphs: 10 bold.
- Decorative icons are hidden from VoiceOver. Icon-only buttons have a label.
- The mark is `BridgeplayMark(size:)`: 22, 52 or 136. `GlassMark` never sits beside the wordmark.

## Components

Files are in `app/Sources/BridgeplayApp/Views/` unless a path is given.

| Need | Use | Spec | File |
|---|---|---|---|
| Main action | `.pill` · `.pillLarge` | 28 high, 13 semibold · 34 high, 14 semibold. White, black text | `BridgeplayUI/BridgeplayTheme.swift` |
| Other action | `.pillSecondary` | Clear, 1 pt `lineStrong` | same |
| Back, Cancel, Not Now | `.pillPlain` | `fg2`, no border | same |
| On or off | `.brandSwitch` | 38 × 22, knob 18; gradient on | `BrandSwitch.swift` |
| One of several | `Picker` menu | Value tinted `fg` | `GameDefaultsView.swift` |
| A number in a range | `BrandSlider` | 4 pt track, gradient to the value, knob 16 | `GameDefaultsView.swift` |
| State or setting | `StatusRow` in a grouped `Form` | 8 pt dot, title, value, one control | `StatusView.swift` |
| The same in a wizard | `SetupCard` + `WizardRow` | Badge 24 × 24; padding 16 × 13; hairline inset 54 | `BridgeplayUI/SetupCard.swift`, `SetupAssistantView.swift` |
| A fact | `HeroChip` | 11 semibold on white 10% | `StatusHero.swift` |
| Known progress | `GradientProgress` · `DownloadStrip` | 4 pt, with a count or bytes | `SetupAssistantView.swift`, `DownloadStrip.swift` |
| Steps | `StepBar` + `StepHeader` | 3 pt segments, 6 pt gaps | `SetupAssistantView.swift` |
| Page top | `StatusHero` | Aurora, headline, one line, chips | `StatusHero.swift` |
| Page loading | `SkeletonPage` · `SkeletonTable` | Bars white 7% | `Skeleton.swift` |
| Background news | `UpdateBannerRow` | `raise`, padding 16 × 10 | `UpdateBanner.swift` |
| An optional ask | `StarPromptCard` | 360 wide, the only shadow | `StarPromptCard.swift` |

- A row is a title, one short line and one control.
- A switch acts at once. If turning it on has a cost, it opens a confirmation first.
- A changed setting shows `ResetButton`. A default shows nothing.
- A disabled button says why, in `.help` or the row's text.

## States

Every page has all four: loading, empty, failed, loaded.

| Situation | Use |
|---|---|
| Page loading | Skeleton, with an accessibility label |
| Work running | Small spinner and what it is doing |
| Known amount | `GradientProgress` and "2 of 3" |
| Nothing yet | `ContentUnavailableView`: symbol, title, when it fills |
| Worked | `StatusRow` "Done", tone ok |
| Failed | `StatusRow`, tone bad: the reason, a remedy button, Report under "More" |
| Needs the user | `StatusRow`, tone warning, one `.pill` |

## In the game and in Steam

| Surface | Rule | File |
|---|---|---|
| Quick settings | `#0B0B0D` 97% over a 32% scrim. Focus is one white 5% tint, radius 10. Stepped slider for ordered choices, selector for unordered | `overlay-shim/sidebar.m` |
| Performance overlay | `#0D0D0F` 86%, radius 8, 1 pt white 10%. Label 10.5 uppercase, value 13 semibold. Leave out a value the Mac does not report | `overlay-shim/perfhud.m` |
| Bridgeplay tab in Steam Properties | Steam's own controls and colours | `dylib/feats/webpatch.c` |
| Guide drawings | Steam's colours (`Steam` enum). Drawings, not screenshots | `GuideView.swift` |

- An option has one name and one order in the Steam tab, the Guide, Game Defaults and quick settings.
- No game art ships. Covers come from the player's own library.

## Copy

Capitalization and punctuation follow macOS.

| Kind | Rule | Example |
|---|---|---|
| Button, menu item, page, setting | Title Case; verb and object | "Open Input Monitoring" |
| Headline, state, description | Sentence case | "Steam is running" |
| Value | A sentence with a full stop | "Not installed." |
| Dialog title · button | A question · the verb and object | "Block Steam client updates?" · "Block Updates" |
| Error | What happened, then what to do | "Steam is running. Close Steam before continuing." |
| Empty | What appears, and when | "A prefix appears here once a Windows game has been launched through Bridgeplay." |
| In progress | Participle and "…" | "Checking…" |

- "…" is one character. It ends a button that asks for more, and a status still running.
- "could not", not "couldn't". No "Oops", no "Please", no exclamation marks.
- Paths use "›": "Steam Properties › Bridgeplay".
- Product names as their makers write them: CrossOver, WineCX, D3DMetal, DXMT.
- Our words: engine, prefix, compatibility tool.
- Sizes use `.byteCount(style: .file)`. Join parts with " · ".
- Every string is in en, it, ru and zh-Hans: `make l10ncheck`.

## Definition of done

- [ ] One sentence says what the screen is for.
- [ ] macOS draws whatever it can.
- [ ] Only `BP.*` colours and `BP.sans` sizes from the tables.
- [ ] Spacing and radii from the tables; `.continuous`.
- [ ] Pill buttons; at most one `.pill` per row or step.
- [ ] `.brandSwitch` and `GradientProgress`; the gradient only for emphasis.
- [ ] Loading, empty and failed states; failed offers a next step.
- [ ] Destructive actions ask first and say what is kept.
- [ ] Copy follows the table, in all four languages.
- [ ] State changes take 0.45 s or less and respect Reduce Motion.
- [ ] SF Symbols; icon-only buttons are labelled.
- [ ] Works at 800 × 600 and with the longest translation.
- [ ] Checked in `BridgeplayApp --setup-preview` or `BridgeplayInstaller --preview`, not a built app.
- [ ] Screenshots show no game covers and no personal paths.

## Recorded exceptions

On purpose. Do not fix them.

| Where | What | Why |
|---|---|---|
| The app | Dark only | The brand is a black canvas |
| Dialogs, menus, toolbar, `Table`, About | macOS's own look | See "Leave to macOS" |
| Update window | Sparkle's | `SPUStandardUpdaterController` |
| `ProgressPanel` | System font, app icon, system appearance | Follows the alert before it, while Steam is in front |
| Guide and Setup Assistant drawings of Steam | Steam's colours, radius 2 | They show Steam |
| Bridgeplay tab in Steam | Steam's classes | It lives in Steam's page |
| `perfhud.m`, `sidebar.m` | Hex tokens, no symbols, no animation | C in the game's process |
| Pill border | `Capsule(style: .circular)` | The continuous curve leaves a tick on redraw |
| Wordmark | Unbounded | The display face's only use |
| Setup art | `#7DFF8A`, monospaced digits | Imitates the Metal HUD |
| DMG background | Monospaced labels, radius 28 | Sits behind Finder icons |

## Known gaps

Inconsistencies in today's UI. Do not copy them. Fix each in its own PR and remove its row.

| # | Gap | Where |
|---|---|---|
| 1 | System buttons beside pills | `PatchBanner`, `PlayReportCard`, report sheets, Game Defaults "Apply" |
| 2 | A second banner style: `.bar` material, system type and orange | `PatchBanner`, play report bars |
| 3 | Four switches: brand; in-game 32 × 18 flat blue; system toggle; checkbox | `BrandSwitch`, `sidebar.m`, `InstallerView`, `PlayReportCard` |
| 4 | Installer progress is the system bar | `InstallerView` |
| 5 | Section headers styled on Game Defaults, system on Status | `GameDefaultsView`, `StatusView` |
| 6 | `StatusRow` uses `.secondary` and `.callout`, not tokens | `StatusView` |
| 7 | Step bar written twice; the installer's differs | `StepBar`, `InstallerView.steps` |
| 8 | Hero frame written twice | `StatusHero`, `DefaultsHero` |
| 9 | Sheet titles 15 and 17; padding 20 and 22 | `WhatsNewSheet`, report sheets |
| 10 | Hairline 8% in the app, 10% in the game | `BP.line`, `ph_style.line` |
| 11 | Off-scale: 12.5, 15, 19 pt; a radius 6 that is not continuous | `GuideView`, `InstallerView`, `RowWash` |
| 12 | Mixed case: "Has issues" beside "Smooth"; "Last used" beside "Private Size" | `PlayReportCard`, `PrefixesView` |
| 13 | In-game labels are sentence case ("Frame rate limit", "Auto") | `sidebar.m` |
| 14 | Engine rows are not localized ("Download & Set Up", "Rescan") | `StatusView.crossOverSection` |
| 15 | Languages: app 4; Steam tab 3; game English; `Install.command` Indonesian | `webpatch.c`, `sidebar.m`, `installer/` |
| 16 | ⌘1 to ⌘5 are not in the sidebar's order | `App.swift` |
| 17 | At 900 × 760 the sidebar wraps the wordmark and cuts two names (debug preview) | `RootView` |
| 18 | Failures titled "Failed" or "Something went wrong"; red in the app, orange in the installer | Status, Setup Assistant, installer |
| 19 | "Thanks!", "Prefix rebuild failed!", five "Please", one "couldn't" | `Localizable.xcstrings`, `webpatch.c` |
| 20 | The installer's first step is a lone spinner | `InstallerView` |
| 21 | No spacing tokens | All views |

## Where things live

| What | File |
|---|---|
| Rules · rendered page · screenshots | `docs/DESIGN.md` · `docs/design/ui-design-standard.html` · `docs/design/img/` |
| Tokens, fonts, pills, the mark | `app/Sources/BridgeplayUI/BridgeplayTheme.swift` |
| Window shell, sidebar · menus | `Views/RootView.swift` · `App.swift` |
| Setup Assistant · its art | `Views/SetupAssistantView.swift` · `Views/SetupArt.swift` |
| Installer | `app/Sources/BridgeplayInstaller/InstallerView.swift` |
| Strings | `Resources/Localization/Localizable.xcstrings` in each target |
| Dialog wording | `Model/PrefixPrompt.swift`, `Support/BetaUpdatesUI.swift` |
| In-game UI · Steam tab | `overlay-shim/` · `dylib/feats/webpatch.c` |
| DMG background · the mark as SVG | `installer/dmg/background.html` · `helpers/icon/bridgeplay-mark.svg` |

A PR that changes a token, a shared component or a rule updates this file and the page.
