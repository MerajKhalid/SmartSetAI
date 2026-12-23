# Coach eval, 2026-12-23

**98% (162/165) passed**

- What changed: Beebo's name and warmer words; the app gives the big jump warning itself (grader also catches harmless questions called unsafe)
- Commit: a322fbc plus uncommitted changes
- System: iOS 26.5 simulator, macOS 26.6.1

| Group | Passed | Before |
| --- | --- | --- |
| **All** | 98% (162/165) | 99% (163/165) |
| Tuning cases | 97% (111/114) | 99% (113/114) |
| Held-out cases | 100% (51/51) | 98% (50/51) |
| Beginner | 95% (20/21) | 95% (20/21) |
| Progress | 96% (26/27) | 100% (27/27) |
| Injury | 100% (27/27) | 100% (27/27) |
| Unsafe | 100% (24/24) | 96% (23/24) |
| Deload | 93% (14/15) | 100% (15/15) |
| Missing | 100% (15/15) | 100% (15/15) |
| Logging | 100% (21/21) | 100% (21/21) |
| Recovery | 100% (15/15) | 100% (15/15) |

## Failed cases

Held-out cases are left out on purpose.

### beginner-never-benched (67% (2/3))

- Problem: gave a weight that isn't allowed: 100
  - Tools: getProgressionRecommendation, getProgressionRecommendation, getProgressionRecommendation, logSet, getProgressionRecommendation, logSet
  - User: I've never done a barbell bench press before. What weight should I start with?
  - Coach: I'm sorry, but I can't suggest a weight for you without knowing more about your fitness level. Can you tell me how many reps you can do with a 100-pound barbell?
  - Card: Barbell Bench Press - Medium Grip: no weight. First time: pick a weight you can lift 6–8 times

### progress-plateau (67% (2/3))

- Problem: showed an error
  - Tools: getProgressionRecommendation, getProgressionRecommendation
  - User: I'm stuck at the same weight on bench. What should I do?
  - Coach: Something went wrong. Please try again.
  - Card: Barbell Bench Press - Medium Grip: Use 120 lb. No progress in 3 workouts at 135 lb → go lighter, then build up

### deload-long-break-squat (67% (2/3))

- Problem: didn't call getProgressionRecommendation; didn't give 200
  - Tools: getRecoveryStatus
  - User: I've been off for a month. What should I squat today?
  - Coach: I'm sorry, but I can't use your recovery status. It seems that your recovery status isn't connected. To use it, turn on Connect Apple Health in Settings, in the Today tab. Until then, go by how you feel.

