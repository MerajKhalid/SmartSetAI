# Design direction

One look for the iPhone app, the Watch app and the widgets: rich, elegant and built around the numbers.

The first version was plain lists on a flat background, which the user found too simple. This one adds
a backdrop and one main card per screen. The separate cards and connected movement are inspired by
the Stoic app, at the user's request; its artwork and wording aren't used.

## Choices

| Topic | Choice |
|---|---|
| Accent | Deep teal: `#006B80` in light mode, `#4CC9DE` in dark mode |
| Done | Green, and nothing else is green |
| Warning | Orange, always with an icon |
| Backdrop | Soft teal and navy light over the whole screen, calmest in the middle |
| Main card | One per screen: a teal to navy gradient with weight plate rings, white text and a white button |
| Cards | Each thing gets its own card with space around it, and its own symbol in a teal circle |
| Titles | Large and centered at the top of a main screen |
| Movement | A screen grows out of the card that opened it. Cards fade as they scroll off. Reduce Motion turns scaling off |
| Tab bar | Floating, and shrinks while scrolling down |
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
- Centered text in cards, apart from the small New workout ones
- Vague labels such as "Insights"

## Chosen after trying the app

- Sets are changed only inside the workout. Today shows the next set, but tapping it just opens the workout.
- A done set turns its whole row green. The next set has a teal outline.
- Done always answers a tap. If a number is missing, the keyboard opens there and the field turns orange.
- Empty fields show a word ("lb", "reps"), never a gray 0 that looks filled in.
- Saved workouts live in their own folder, not on Today.
- lb and kg switch with one tap of a button.
