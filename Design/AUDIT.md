# Audit of the current screens

Made before the redesign, from the pictures in `before/`, the code and the SwiftUI Pro checklist.

The app isn't overdecorated. It has the opposite problem: it looks like an unstyled template.

## Everywhere

- The accent is Apple's default blue, so nothing looks like it belongs to this app.
- Weights, reps and times are the same size as their labels.
- Every action is a plain list row, so no screen has an obvious main button.
- Green and orange text is too faint in light mode (about 2:1, and 4.5:1 is the minimum).
- Colors, corner sizes (4, 8, 10, 16) and spacing are typed in by hand on each screen.

## iPhone

| Screen | Change | Why |
|---|---|---|
| Today | Show the next set with a Done button. Put saved workouts first | Logging a set takes several taps, and rarely used actions get the most space |
| Rest timer | Large teal countdown with a shrinking bar | It looks like part of the tab bar and is easy to miss |
| Workout | Larger numbers and Done buttons (now 36 points high). Fade finished sets | The next set doesn't stand out, and buttons are under Apple's 44 point minimum |
| Coach | Quieter bubbles. Large numbers on cards | The number to confirm is ordinary body text |
| History | Name and date first, then sets and time as figures | Four lines of similar gray text are hard to scan |
| Exercise charts | Teal, with a larger headline number | The number is the point of the chart |
| Library | Stronger names, clearer warnings | Hundreds of rows need to scan quickly |
| Saved and starter workouts | A filled Start button | Start looks the same as Customize |
| Form check | Solid dark backing instead of a shadow | "Good rep" is drawn over the skeleton and is hard to read |
| Form result | Reps and score as large numbers | The result is small gray text |
| Settings, Recovery | Shared colors and headers only | Apple's own form is right here |

## Watch

| Screen | Change | Why |
|---|---|---|
| Exercise | Large weight and reps, turned with the Digital Crown. Full-width Done | Steppers are small targets in the middle of a set |
| Rest | The countdown becomes the main view | It's a small number in the corner |
| Workout list | Clearer progress for each exercise | Text such as "1 of 3 sets done" is slow to read |

## Widgets

Swap the hand-typed blue for the shared teal. The layout already works.
