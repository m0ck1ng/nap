---
name: "休息一下 · nap"
description: "Original Contexta paper-and-timer identity in a native macOS app."
colors:
  paper: "#FFFDF7"
  ink: "#1F2233"
  muted: "#5B6072"
  line: "#E2E4EE"
  yellow: "#FFD23F"
  blue: "#2F7DFF"
  purple: "#8B5CF6"
  green: "#22C55E"
  blue-soft: "#E3EDFF"
  purple-soft: "#ECE4FF"
  green-soft: "#DCF7E6"
  yellow-soft: "#FFF3C2"
  white: "#fff"
typography:
  body: {fontFamily: "Nunito", fontSize: "14pt", fontWeight: 600}
  title: {fontFamily: "Nunito", fontSize: "32pt", fontWeight: 900}
  card-title: {fontFamily: "Nunito", fontSize: "16pt", fontWeight: 900}
  label: {fontFamily: "Nunito", fontSize: "11pt", fontWeight: 800}
  countdown: {fontFamily: "Nunito", fontSize: "54pt", fontWeight: 900}
  rest-countdown: {fontFamily: "Nunito", fontSize: "72pt", fontWeight: 900}
  reading: {fontFamily: "Songti SC", fontSize: "14pt"}
rounded:
  native-card: "22pt"
  native-control: "11pt"
  native-stat: "14pt"
  native-tip: "18pt"
  native-time-field: "9pt"
  web-card: "22px"
  web-control: "12px"
  web-segment: "11px"
spacing:
  native-page-inset: "24pt"
  native-card-inset: "20pt"
  native-column-gap: "20pt"
  native-stack-gap: "24pt"
  web-card-inset: "22px"
components:
  native-card: {backgroundColor: "{colors.white}", textColor: "{colors.ink}", rounded: "{rounded.native-card}", padding: "{spacing.native-card-inset}"}
  web-button-primary: {backgroundColor: "{colors.yellow}", textColor: "{colors.ink}", rounded: "{rounded.web-control}", padding: "11px 17px"}
  web-button-secondary: {backgroundColor: "{colors.white}", textColor: "{colors.ink}", rounded: "{rounded.web-control}", padding: "11px 17px"}
  web-card: {backgroundColor: "{colors.white}", textColor: "{colors.ink}", rounded: "{rounded.web-card}", padding: "{spacing.web-card-inset}"}
  web-time-field: {backgroundColor: "{colors.paper}", textColor: "{colors.ink}", rounded: "9px", padding: "7px 9px"}
  web-segmented-picker: {backgroundColor: "{colors.white}", textColor: "{colors.ink}", rounded: "{rounded.web-segment}", padding: "4px"}
  web-pill: {backgroundColor: "{colors.green-soft}", textColor: "{colors.ink}", rounded: "999px", padding: "5px 9px"}
---

# Design System: 休息一下 · nap

## Overview

**Creative North Star: "Original Contexta"**

The user-approved reference is `docs/images/reminder.png`: cream paper, candy colors, bold rounded type, dark outlines, hard offset shadows, and a large yellow timer. Preserve this identity when extending the app. The native implementation is SwiftUI/AppKit with shared timer logic through JavaScriptCore; the browser is a separate preview of the same visual language.

**Key Characteristics:**

- Top brand bar and selected yellow tabs, followed by an underlined page heading.
- Yellow timer on the left; the full reminder schedule on the right.
- Pastel statistics, lavender eye tip, and drawn timer/eye/landscape details.
- Native window chrome, menu-bar controls, and real date/time input remain functional.

Sources are `macos/Theme.swift`, `macos/Views/`, `macos/AppDelegate.swift`, and `web/styles.css`. Frontmatter colors are shared literal brand tokens; `native-` metrics use points and `web-` metrics use CSS pixels.

## Colors

### Primary

Yellow carries the timer body, main action, selected navigation, and heading underline. Ink carries text, outlines, ticks, and hard shadows. Preserve their pairing.

### Secondary

Blue marks selected weekdays and focus; green marks enabled sound/status and the rest landscape/progress. Purple belongs to the eye tip and pastel statistics. Soft blue, purple, yellow, and green fills keep these regions distinct.

### Neutral

Paper is the page and timer face; white is the main card surface; muted is supporting text; line separates settings. Native `PaperBackground` retains the reference's faint purple/blue/green radial washes. These are confirmed brand details, not a new palette to simplify.

## Typography

Use Nunito at the implemented 600/800/900 weights. Native body is 14 points, heading 32, card title 16, work countdown 54, and rest countdown 72. Statistics use 31-point black; the resting label uses 32-point black. Keep `.monospacedDigit()` on timer/statistic values. The brand caption has its existing 11-point bold treatment.

`AppDelegate` registers bundled Nunito and Literata TTF files with `CTFontManagerRegisterFontsForURL(..., .process, ...)`; this registration is local to the process. Native reading copy uses `NapTheme.reading` with Songti SC. The browser uses Nunito with PingFang SC/Microsoft YaHei fallbacks, and Literata with Noto Serif SC/Songti SC/serif fallbacks. Preserve the actual platform fallbacks.

## Layout

The native window opens at 1120 × 860 points, with a 600 × 520 minimum, transparent titlebar, and light Aqua appearance. Layout responds to the available content size after window chrome and navigation. Reminder columns use a 20-point gap; the schedule column takes 34 percent of the width, bounded between 340 and 400 points. Page insets are 24 points, reducing to 16 below 760 points wide. Navigation becomes labeled icon tabs at that width.

The reminder uses two columns when its content region is at least 880 points wide and 560 points tall. Smaller regions keep the timer, actions, statistics and a native rhythm popover in one focused pane. There is no page ScrollView. Short regions below 480 points remove the large page heading and place statistics on one line; a timer card below 300 points tall puts the dial beside its actions. The dial and countdown adapt to both available dimensions, with decorations shown only when they have room.

Settings rearrange their reminder values and schedule fields using native layouts. Short settings panes place the timing/sound controls beside the weekly schedule; custom inputs can scroll locally when they actually exceed available space. History keeps its heading fixed and scrolls only the record list. Rest sheets use a smaller landscape and countdown in short windows.

Keep grouping on the established 4-point spacing rhythm where applicable; small control and illustration offsets retain their source values. Only overflowing settings and the history record list scroll. Browser layout shares the composition, with platform-specific metrics and breakpoints recorded in the sidecar.

## Elevation & Depth

`StickerSurface` draws a filled rounded surface, an ink outline (3 points), and a solid ink shape offset downward (6 points), with no blur. Controls use a 4-point offset and a 2.5-point outline; pills and weekdays use 2-point outlines. Statistics use 4-point depth; the eye tip uses 5. Retain these hard shadows and border weights.

`PressButtonStyle` moves the label down and removes the shadow on press or selection. Enabled hover adds slight brightness; keyboard focus adds a blue 3-point ring. Its 0.1-second ease-out press animation is disabled when Reduce Motion is enabled.

## Shapes

Cards use 22-point corners; native action buttons 11; statistics 14; the eye tip 18; date-field frames 9. `RoundCapsule` constructs explicit rounded curves with radius equal to half the height for status pills, the sound switch, and landscape clipping, avoiding capsule edge artifacts.

The yellow timer adapts its diameter to the available width and height, up to 280 points (246 in compact layouts). Its paper face, dark ticks, 3-point outer outline, and 6-point offset base stay consistent. Keep the timer application logo and its matching outline language. SF Symbols carry control meanings; the eye, sparkle, arrow, and landscape drawings remain part of the approved composition.

## Components

- **Brand and navigation:** names remain “休息一下” and `nap`; custom top tabs replace the rejected sidebar. Keep one “收起到菜单栏” action in the native toolbar, without duplicating it in the brand bar.
- **Timer:** yellow primary rest action, white pause/resume action, status pill, and schedule footer. Rest-start and pause controls are disabled while resting.
- **Schedule:** outlined preset segments, custom numeric field/Stepper when selected, real AppKit `NSDatePicker` controls through `NativeTimePicker`, selected blue weekdays, sound switch, and notification control remain together in `RhythmCard`. The complete outlined time-field surface requests native focus; target/action callbacks save edits. Equal dates are not reassigned while typing, and the settings panel keeps one editor tree when content grows. Time inputs use 14-point native monospaced numerals and visible stepper arrows.
- **Statistics and tip:** real counts sit in blue/purple/yellow pastel tiles; the lavender eye-tip card retains its illustration and reading copy.
- **Rest sheet:** native sheet presentation with a white outlined surface, green top strip, capsule landscape, large countdown, progress, finish/snooze actions, and sound-aware supporting copy. Finish is the default keyboard action.
- **Menu bar:** the native monochrome timer status item restores the window or controls reminders. Minimize, close, and ⌘M keep reminders running; quit stops the app. Interval changes preserve elapsed work; duration changes apply to the next rest.

## Do's and Don'ts

### Do:

- **Do** match the approved Contexta reference and shared literal palette, Nunito weights, outlines, and hard shadows.
- **Do** preserve native window/menu behavior and real date/time controls within the custom visual identity.
- **Do** use unslop as light polish for spacing, shape edges, and interaction feedback while keeping the pinned design.

### Don't:

- **Don't** restore plain gray system surfaces or sidebar navigation; retain the approved top tabs and paper composition.
- **Don't** replace the pinned colors, heavy type, radial washes, or hard shadows with generic unslop defaults.

Workflow credit: unslop by Damir Sokolovsky / [@heydamir](https://x.com/heydamir), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). This credit belongs in documentation, not the product interface.
