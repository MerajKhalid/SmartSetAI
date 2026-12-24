# Design direction

One look for the iPhone app, the Watch app and the widgets: gym hardware. Solid color, clear type and big
numbers, with the grooves of a weight plate as the only decoration.

The first version was plain lists on a flat background, which the user found too simple. This one adds
a colored backdrop and one main card per screen. The separate cards and connected movement are inspired by
the Stoic app, at the user's request; its artwork and wording aren't used.

## Choices

| Topic | Choice |
|---|---|
| Accent | Deep teal: `#006B80` in light mode, `#4CC9DE` in dark mode |
| Done | Green, and nothing else is green |
| Warning | Orange, always with an icon |
| Backdrop | One flat, teal-tinted color over the whole screen, with a faint weight plate pressed into it |
| Main card | One per screen: solid deep teal with weight plate rings, white text and a white button |
| Cards | Each thing gets its own card with space around it, and its own symbol in a teal circle |
| Titles | Wide and bold in the top bar, next to the buttons, with the screen's symbol in a teal circle |
| Movement | A screen grows out of the card that opened it. Green sweeps across a finished set. Nothing bounces, pulses or shrinks for show, except Beebo |
| Tab bar | Floating, and shrinks while scrolling down |
| Numbers | Bold and wide, with digits of equal width. Weight, reps and timers are the largest things on a screen |
| Everything else | System text styles, a slightly darker gray than Apple's (`.quiet`) for details |
| Corner radius | 24 for cards, 16 for rows in them, 8 for fields. Main buttons are capsules |
| Spacing | An 8 point grid: 8, 16, 24, and 4 between lines that belong together |
| Rest timer | A slim dark, flat bar floating at the bottom, in light mode too, with the countdown and a line that shrinks. Tapped or slid up, it becomes a large panel with the buttons. Each new rest starts slim |

Text needs a contrast of at least 4.5:1. Apple's standard green and orange are only about 2:1 on
white, so light mode uses darker versions of both.

## Charts

- The most important chart sits on the screen's main card, in white. Others are teal on a plain card.
- The number comes first, large, with what changed below it ("Up 65 lb since Aug 4"). Touch a chart to read another day.
- Bars start at zero. Lines are zoomed in, so small steps can be seen.
- Bars cover a day, a week or a month, depending on how much history there is.
- Exercises done with body weight only count reps, because their weight is always 0.
- The list of sets below the charts has every number, for anyone who can't read the charts.

## Calendar

- History is a calendar: a dropdown for the year, then one card per month, newest first.
- A day with a workout is a solid teal circle, and grows into the workout when tapped. Two dots mean two workouts, and tapping asks which one.
- Other days are plain and can't be tapped. Today has a ring.

## Beebo

- The coach is Beebo, a small robot based on a picture the user made. He's drawn in code (`Shared/Beebo`), so he can move.
- He stays above the chat: he lifts to say hello and when something is saved, holds his chin while thinking, gestures while his reply is typed, and naps when the AI isn't available.
- He's the one thing that moves for show, and only while thinking or talking. Otherwise he just blinks. With Reduce Motion he stands still.
- He's the app icon too. `scripts/make-app-icon.sh` draws it again after a change.
- His colors are his own and the same in light and dark mode.

## Splash screen

- Beebo pulls himself up behind the app's name, based on the user's logo picture. Built in `Features/Splash`.
- Dark in light mode too, with no backdrop or rings, so the logo stands alone.
- It takes about 2 seconds and only shows when the app starts. A tap skips it, and so does opening the app from the widget. With Reduce Motion the finished logo just fades in.
- The system's own launch screen has the same color (`SplashBackground`), so there's no flash.

## Widget and Lock Screen

- The widget is a main card: solid teal, plate rings and Beebo. The workout not done for the longest is the white button.
- The Lock Screen panel and the Dynamic Island look like the app's rest timer: dark, a large teal countdown and a bar that shrinks. Between rests, Beebo stands next to the workout time.
- With tinted or clear icons, iOS removes the colors. Beebo is then his face symbol, and no button is white.

## Watch

- Always dark, so it uses the dark colors. Apple Watch ignores dark mode versions, so each color has its own watch version.
- Tap the weight or reps, then turn the Digital Crown. The heart rate is always at the top.
- While resting, the countdown takes over. Next Set only leaves that view; the rest goes on.

## Rules

- One main button per screen, filled with teal, or white on the main card. Other actions are quieter.
- Color means something: teal can be tapped or is live, green is done, orange is a warning.
- Use Apple's lists, bars and sheets. Liquid Glass appears only where the system adds it.
- Text always follows the user's text size. Only chart labels, symbols and the set table stop growing, where larger ones would overlap.
- Anything tappable is at least 44 × 44 points.
- Vibrate for a logged set, a record and the end of a rest. Nothing else.

## Avoid

- Gradients, glows, heavy shadows and emoji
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
