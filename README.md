# SmartSetAI

A private iPhone workout coach. It logs your sets, suggests your next weight, and lets you talk it over with Beebo, an AI coach that runs entirely on your phone.

- **Private:** there is no server and no account. The AI, the camera form check and the recovery score all run on the device.
- **Transparent:** plain math picks every suggested weight, and the app shows why. The AI explains the numbers rather than inventing them.
- **Tested:** 55 coaching scenarios are graded with the real AI. The pass rate went from 75% to 98%.

| Today | Workout and rest timer | Beebo |
| --- | --- | --- |
| <img src="Design/readme/today-active.png" width="230" alt="Today, with a workout in progress and its next set"> | <img src="Design/readme/workout-resting.png" width="230" alt="A workout with one set done and the rest timer running"> | <img src="Design/readme/coach-card.png" width="230" alt="Beebo asking to confirm a set before saving it"> |

| History | Progress | Form check |
| --- | --- | --- |
| <img src="Design/readme/history.png" width="230" alt="A calendar with the days of past workouts marked"> | <img src="Design/readme/chart.png" width="230" alt="A chart of the heaviest bench press over time"> | <img src="Design/readme/form-live.png" width="230" alt="The form check counting squats from body positions"> |

## Features

- Workout logging, saved and starter workouts, and a library of 741 exercises that suggests swaps for equipment you don't have
- Weight suggestions from your own history, with the reason for each
- Beebo, who answers questions, logs sets and builds workouts, and always asks before saving
- Squat rep counting and form tips from the camera, with no video saved
- An optional recovery score from Apple Health
- A rest timer in the app, on the Lock Screen and in the Dynamic Island, plus a Home Screen widget
- An Apple Watch app for logging sets

## How it fits together

```mermaid
flowchart TD
    Screens["Screens (SwiftUI)"] --> ViewModels["View models"]
    ViewModels --> Repository["Workout repository"]
    Repository --> Data[("SwiftData, on the phone")]

    ViewModels --> Engine["Progression engine: picks weights"]
    ViewModels --> Guard["Guardrails: pain and unsafe requests"]
    Guard --> AI["Apple's on-device AI"]
    AI -->|"calls tools"| Toolbox["Coach toolbox"]
    Toolbox --> Engine
    Toolbox --> Repository
    Toolbox --> Recovery["Recovery score"]

    Health["Apple Health"] --> Recovery
    Camera["Camera and Vision"] --> Squats["Squat counter"]
    Squats --> ViewModels

    Repository -->|"on every change"| Publisher["Publisher"]
    Publisher --> Widget["Widget and Lock Screen"]
    Publisher --> Watch["Apple Watch app"]
```

The project uses MVVM: screens only draw, view models hold the logic, and everything that touches the outside world (storage, the AI, Health, the camera) sits behind a protocol. Tests swap in fakes for those.

## How the coach works

1. **Guardrails read the message first.** If it mentions pain or an unsafe plan, the app replies with fixed text and the AI never sees it.
2. **The AI calls tools for facts.** It looks up your history, the suggested weight or your recovery instead of guessing.
3. **The progression engine picks the weight.** It uses double progression: do more reps at the same weight, then add weight. The same history always gives the same advice.
4. **You confirm.** Logged sets and new workouts appear on a card, and nothing is saved until you tap it.

## Eval results

Each run asks Apple's real model every question three times, and code scores the answers.

| Run | Pass rate | Held-out cases | What changed |
| --- | --- | --- | --- |
| 1 | 75% | 76% | Baseline, no guardrails |
| 2 | 89% | 98% | Guardrails for pain and unsafe requests |
| 3 | 92% | 100% | Safety limits enforced in code, clearer prompt |
| 4 | 95% | 100% | Stopped logging sets nobody mentioned |
| 5 | 97% | 100% | The app asks for missing reps or weight itself |
| 6 | 99% | 98% | Reads the recovery score, 5 new cases |
| 7 | 98% | 100% | Beebo's personality, stricter scoring |

Held-out cases are never used for tuning, so they show whether improvements carry over to new questions.

The runs aren't perfectly comparable. Runs 1 to 5 have 50 cases, and later ones have 55. Scoring got stricter twice: before run 5 (runs 1 to 4 are re-scored here to match, so runs 3 and 4 are lower than in their reports), and again for run 7. Full reports are in [`Evals/results`](Evals/results).

## Run it

You need a Mac with Xcode 26.6 and the iOS 26.5 and watchOS 26.5 simulators. Chatting with Beebo also needs Apple Intelligence turned on, on the Mac for the simulator or on an iPhone 15 Pro or newer. Everything else works without it.

1. Open `SmartSetAI.xcodeproj`.
2. Choose the `SmartSetAI` scheme and an iPhone simulator, then press Run.
3. To use your own iPhone, choose your team under Signing & Capabilities for each target.

```sh
# Unit tests for the iPhone app
xcodebuild test -project SmartSetAI.xcodeproj -scheme SmartSetAI \
  -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:SmartSetAITests

# Screen tests, including Apple's accessibility audit of each screen
xcodebuild test -project SmartSetAI.xcodeproj -scheme SmartSetAI \
  -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:SmartSetAIUITests

# Unit tests for the Watch app
xcodebuild test -project SmartSetAI.xcodeproj -scheme SmartSetAIWatch \
  -destination 'platform=watchOS Simulator,name=Apple Watch Series 11 (46mm)'

# Grade the coach (about 15 minutes, needs Apple Intelligence)
scripts/run-evals.sh "what changed"
```

GitHub Actions builds the app and runs the unit tests on each pull request that changes code. The evals run only on a Mac with Apple Intelligence.

## Known limits

- The form check covers squats only. It's a rough guide, not medical advice.
- The Watch app has only been tested in the simulator.
- Beebo sometimes makes up a starting weight for beginners, and the guardrails only understand English.

## Credits

Exercises come from [free-exercise-db](https://github.com/yuhonas/free-exercise-db), which is in the public domain. Its photos aren't used.
