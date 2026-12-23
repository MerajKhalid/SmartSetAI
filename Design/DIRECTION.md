# Design direction

One look for the iPhone app, the Watch app and the widgets: rich, elegant and built around the numbers.

The first version was plain lists on a flat background, which the user found too simple. This one adds
a backdrop and one main card per screen.

## Choices

| Topic | Choice |
|---|---|
| Accent | Deep teal: `#006B80` in light mode, `#4CC9DE` in dark mode |
| Done | Green, and nothing else is green |
| Warning | Orange, always with an icon |
| Backdrop | Soft teal and navy light at the top of a screen, fading out behind the lists |
| Main card | One per screen: a teal to navy gradient with weight plate rings, white text and a white button |
| Numbers | Bold and wide. Weight, reps and timers are the largest things on a screen |
| Everything else | System text styles, secondary gray for details |
| Corner radius | 26 for cards, 12 for small shapes. Main buttons are capsules |
| Spacing | 4, 8, 12, 16, 24 |
| Rest timer | A large dark panel floating at the bottom, in light mode too, with a bar that shrinks |

Text needs a contrast of at least 4.5:1. Apple's standard green and orange are only about 2:1 on
white, so light mode uses darker versions of both.

## Rules

- One main button per screen, filled with teal, or white on the main card. Other actions are quieter.
- Color means something: teal can be tapped or is live, green is done, orange is a warning.
- Use Apple's lists, bars and sheets. Liquid Glass appears only where the system adds it.
- Text always follows the user's text size. Anything tappable is at least 44 × 44 points.
- Vibrate for a logged set, a record and the end of a rest. Nothing else.

## Avoid

- Gradients anywhere but the backdrop and the main card, and emoji
- Backgrounds that keep moving, which distract and use battery
- A card around everything, or icons in colored circles
- Centered text in lists
- Vague labels such as "Insights"
