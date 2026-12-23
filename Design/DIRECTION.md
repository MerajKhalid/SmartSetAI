# Design direction

One look for the iPhone app, the Watch app and the widgets: calm, native and built around the numbers.

## Choices

| Topic | Choice |
|---|---|
| Accent | Deep teal: `#006B80` in light mode, `#4CC9DE` in dark mode |
| Done | Green, and nothing else is green |
| Warning | Orange, always with an icon |
| Numbers | Bold and rounded. Weight, reps and timers are the largest things on a screen |
| Everything else | System text styles, secondary gray for details |
| Corner radius | 12, for anything the app draws itself |
| Spacing | 4, 8, 12, 16, 24 |
| Rest timer | A large panel at the bottom, with a bar that shrinks |

Text needs a contrast of at least 4.5:1. Apple's standard green and orange are only about 2:1 on
white, so light mode uses darker versions of both.

## Rules

- One main button per screen, filled with teal. Other actions are quieter.
- Color means something: teal can be tapped or is live, green is done, orange is a warning.
- Use Apple's lists, bars and sheets. Liquid Glass appears only where the system adds it.
- Text always follows the user's text size. Anything tappable is at least 44 × 44 points.
- Vibrate for a logged set, a record and the end of a rest. Nothing else.

## Avoid

- Gradients, decorative shadows and emoji
- A card around everything, or icons in colored circles
- Centered text in lists
- Vague labels such as "Insights"
