# Current MVP designs

Use the images below for the original MVP. The selected expandable question list replaces the earlier two-column Questions design. The menu bar and weekly performance references match that MVP. The newer [four-week activity mock-ups](../specs/FOUR_WEEK_ACTIVITY.md#further-notes) extend Analytics.

- Show one Monday–Friday week at a time in performance reports.
- No desktop Today screen. Answer questions in the menu bar only.
- Archive questions and retain their history. Never delete them.
- Editing question wording updates labels in all reports without changing saved answers.
- Saved answers are read-only, including today's answers.
- Use a solid desktop sidebar one step off the main content: a little darker in light mode, a little lighter in dark mode. The question list and the page beside it share one background, separated by a thin vertical line. The list's header and the page's action buttons sit in the window's title bar, level with the window controls, as in Claude. A single horizontal line runs under both at the bottom of the title bar; there are no other horizontal lines on the page.

Keep copy short and factual. No motivational text or streaks. Red is for app errors only, with explanatory text. Archive, No, missing answers, and saved states use neutral styling. Native macOS window controls retain system colors.

These are concept images edited with built-in imagegen, not native runtime screenshots. The [exact revision prompts](MVP_REFINEMENT_PROMPTS.md) are saved. The feature specs define behavior, including states not pictured here.

## Logo

Use the approved [question-mark character](daily-questions-logo-concept.png): an off-white character with two dark eyes and a separate dot on charcoal. Use it in the sidebar, Dock, and menu bar status icon. The menu panel has no branding header.

## Palette

Use the neutral light palette shown in the [Mononote app preview](https://www.digitalminimalist.com/tools/mononote): off-white surfaces, dark text, gray borders, and near-black primary buttons. The following values are project approximations based on the preview, not official Mononote design tokens or sampled exact values. Generated mockups illustrate the palette; use these values when implementing it.

| Role | Color | Use |
| --- | --- | --- |
| App background | `#F5F5F5` (dark `#1A1A1A`) | Main content, including the question list and the page beside it, and the menu bar panel. |
| Sidebar | `#EDEDED` (dark `#262626`) | Solid desktop sidebar. |
| Surface | `#FAFAFA` | Cards and fields. |
| Primary text and accent | `#1A1A1A` | Headings, body text, primary buttons, selected answers, chart marks, and app icon background. |
| Text on accent | `#FFFFFF` | Labels and glyphs on charcoal fills. |
| Secondary text | `#666666` | Supporting labels and inactive icons. |
| Border and track | `#DEDEDE` | Dividers, subtle borders, and progress tracks. |
| Selection background | `#E5E5E5` | Neutral badges and the selected question in the list. |
| Error | System red | App errors only, with explanatory text. |

Use this palette throughout app-owned controls, charts, badges, and the app icon. Do not use blue or green as app accents. Selected Yes and No controls use the same charcoal treatment; labels identify the answer. The desktop sidebar is solid, not translucent, so its colour does not shift with the wallpaper. Main content is opaque and neutral. Colours go one way from left to right: the sidebar stands apart and everything to its right shares the app background. Every colour has a dark mode value in the asset catalog; the [design canvas](https://claude.ai/artifact/TKpvJFaZQAizGwbWAPBuaP) shows each board in light and dark. The wallpaper, other apps' Dock icons, and native macOS window controls retain their system colors.

## Menu bar

Start with Today and the date. No branding or settings header. Use small circular `y` and `n` controls with accessible names Yes and No. After saving, both controls are disabled, with a lock and an accessible saved-state label. A failed save leaves the question available to retry.

This example has two Yes answers, one No, and two unanswered questions: 3 of 5 answered, or 60%. That is answer completion, not Yes rate.

![Menu bar with three read-only saved answers and two unanswered questions](menu-bar-mvp.png)

## Questions

Use Questions and Analytics navigation. Active and Archived lists keep archived question history accessible. Save Changes updates wording; Cancel discards the edit; Archive stops future prompts and preserves data. No Delete control. View performance opens the selected question's report. Archived records are viewable; restore is outside the MVP.

The desktop Questions page uses Option A, the writing surface, from the ["How will I know I'm done?" design canvas](https://claude.ai/artifact/TKpvJFaZQAizGwbWAPBuaP): a question list on the left with each finish line underneath, and the selected question on the right as a large editable title with "How will I know I'm done?" below it. The finish line is not shown in the menu bar. The image below is the earlier expand-in-place design, kept for history; the [question-selection concepts](question-selection/README.md) are superseded on the Mac.

![Questions with an editor inside the selected row](question-selection/expand-in-place.png)

## Performance

The detailed report shows one week with previous/next controls and a date range. It defaults to the current week and disables next at that week. Use Yes/No marks and a separate missing-answer label. The [four-week activity overview](../specs/FOUR_WEEK_ACTIVITY.md) sits above it. No editable answers, scores, or ranking cards. Use current question wording for active and archived questions.

![Read-only single-week performance graph with Liquid Glass sidebar](performance-mvp.png)

## Historical references

The [earlier glass previews](LIQUID_GLASS_PREVIEWS.md), [logo edits](LOGO_APPLICATION_PROMPTS.md), [palette edits](MONOCHROME_PROMPTS.md), and [initial edits](PROMPTS.md) are retained as design history. Their Today screens, Delete controls, and aggregate charts are superseded. The three images above document the original MVP; the four-week mock-ups document the newer Analytics overview.
