import SwiftData
import XCTest
@testable import SmartSetAI

/// The models exactly as the first version of the app saved them.
private enum FirstVersion {
    @Model
    final class Exercise {
        var name: String
        var createdAt: Date
        @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.exercise)
        var sets: [ExerciseSet] = []
        init(name: String) {
            self.name = name
            createdAt = .now
        }
    }

    @Model
    final class WorkoutSession {
        var date: Date
        @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.session)
        var sets: [ExerciseSet] = []
        init(date: Date) { self.date = date }
    }

    @Model
    final class ExerciseSet {
        var weightKg: Double
        var reps: Int
        var lastRepDifficulty: Int?
        var date: Date
        var exercise: Exercise?
        var session: WorkoutSession?
        init(weightKg: Double, reps: Int, date: Date) {
            self.weightKg = weightKg
            self.reps = reps
            lastRepDifficulty = 8
            self.date = date
        }
    }
}

/// The models as the second version saved them: named workouts, still with difficulty.
private enum SecondVersion {
    @Model
    final class Exercise {
        var name: String
        var createdAt: Date
        @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.exercise)
        var sets: [ExerciseSet] = []
        @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.exercise)
        var entries: [WorkoutExercise] = []
        init(name: String) {
            self.name = name
            createdAt = .now
        }
    }

    @Model
    final class WorkoutExercise {
        var order: Int
        var exercise: Exercise?
        var session: WorkoutSession?
        init(order: Int) { self.order = order }
    }

    @Model
    final class WorkoutSession {
        var name: String = "Workout"
        var date: Date
        var endedAt: Date?
        var isActive: Bool = false
        @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.session)
        var sets: [ExerciseSet] = []
        @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.session)
        var entries: [WorkoutExercise] = []
        init(name: String, date: Date) {
            self.name = name
            self.date = date
        }
    }

    @Model
    final class ExerciseSet {
        var weightKg: Double
        var reps: Int
        var lastRepDifficulty: Int?
        var date: Date
        var order: Int = 0
        var isCompleted: Bool = true
        var exercise: Exercise?
        var session: WorkoutSession?
        init(weightKg: Double, reps: Int, date: Date) {
            self.weightKg = weightKg
            self.reps = reps
            lastRepDifficulty = 8
            self.date = date
        }
    }
}

/// The models as they were before the form check: with saved workouts and without difficulty.
private enum ThirdVersion {
    @Model
    final class Exercise {
        var name: String
        var createdAt: Date
        @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.exercise)
        var sets: [ExerciseSet] = []
        @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.exercise)
        var entries: [WorkoutExercise] = []
        @Relationship(deleteRule: .cascade, inverse: \SavedWorkoutExercise.exercise)
        var savedItems: [SavedWorkoutExercise] = []
        init(name: String) {
            self.name = name
            createdAt = .now
        }
    }

    @Model
    final class WorkoutExercise {
        var order: Int
        var exercise: Exercise?
        var session: WorkoutSession?
        init(order: Int) { self.order = order }
    }

    @Model
    final class WorkoutSession {
        var name: String = "Workout"
        var date: Date
        var endedAt: Date?
        var isActive: Bool = false
        var savedWorkout: SavedWorkout?
        @Relationship(deleteRule: .cascade, inverse: \ExerciseSet.session)
        var sets: [ExerciseSet] = []
        @Relationship(deleteRule: .cascade, inverse: \WorkoutExercise.session)
        var entries: [WorkoutExercise] = []
        init(name: String, date: Date) {
            self.name = name
            self.date = date
        }
    }

    @Model
    final class ExerciseSet {
        var weightKg: Double
        var reps: Int
        var date: Date
        var order: Int = 0
        var isCompleted: Bool = true
        var exercise: Exercise?
        var session: WorkoutSession?
        init(weightKg: Double, reps: Int, date: Date) {
            self.weightKg = weightKg
            self.reps = reps
            self.date = date
        }
    }

    @Model
    final class SavedWorkout {
        var name: String
        @Relationship(deleteRule: .cascade, inverse: \SavedWorkoutExercise.savedWorkout)
        var items: [SavedWorkoutExercise] = []
        @Relationship(deleteRule: .nullify, inverse: \WorkoutSession.savedWorkout)
        var sessions: [WorkoutSession] = []
        init(name: String) { self.name = name }
    }

    @Model
    final class SavedWorkoutExercise {
        var order: Int
        var setCount: Int
        var exercise: Exercise?
        var savedWorkout: SavedWorkout?
        init(order: Int, setCount: Int) {
            self.order = order
            self.setCount = setCount
        }
    }
}

@MainActor
final class MigrationTests: XCTestCase {
    func testWorkoutsFromTheFirstVersionAreKept() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "old.store")
        let day = Date(timeIntervalSince1970: 1_750_000_000)

        try autoreleasepool {
            let old = try ModelContainer(
                for: FirstVersion.Exercise.self, FirstVersion.WorkoutSession.self,
                FirstVersion.ExerciseSet.self, configurations: ModelConfiguration(url: url)
            )
            let context = old.mainContext
            let session = FirstVersion.WorkoutSession(date: day)
            context.insert(session)
            for (index, name) in ["Squat", "Bench"].enumerated() {
                let exercise = FirstVersion.Exercise(name: name)
                context.insert(exercise)
                for number in 0..<2 {
                    let set = FirstVersion.ExerciseSet(
                        weightKg: Double(100 - index * 40 + number), reps: 5,
                        date: day.addingTimeInterval(Double(index * 10 + number))
                    )
                    context.insert(set)
                    set.exercise = exercise
                    set.session = session
                }
            }
            try context.save()
        }

        let repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(url: url)
        )
        let workout = try XCTUnwrap(repository.workouts().first)
        XCTAssertEqual(workout.name, "Workout")
        XCTAssertFalse(workout.isActive)
        XCTAssertNil(workout.endedAt)
        XCTAssertEqual(workout.sortedEntries.map { $0.exercise?.name }, ["Squat", "Bench"])
        XCTAssertEqual(workout.sortedEntries[0].sortedSets.map(\.weightKg), [100, 101])
        XCTAssertTrue(workout.sets.allSatisfy(\.isCompleted))
    }

    func testWorkoutsFromTheSecondVersionAreKept() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "old.store")
        let day = Date(timeIntervalSince1970: 1_750_000_000)

        try autoreleasepool {
            let old = try ModelContainer(
                for: SecondVersion.Exercise.self, SecondVersion.WorkoutExercise.self,
                SecondVersion.WorkoutSession.self, SecondVersion.ExerciseSet.self,
                configurations: ModelConfiguration(url: url)
            )
            let context = old.mainContext
            let session = SecondVersion.WorkoutSession(name: "Push Day", date: day)
            let exercise = SecondVersion.Exercise(name: "Bench")
            let entry = SecondVersion.WorkoutExercise(order: 0)
            let set = SecondVersion.ExerciseSet(weightKg: 60, reps: 8, date: day)
            context.insert(session)
            context.insert(exercise)
            context.insert(entry)
            context.insert(set)
            session.endedAt = day.addingTimeInterval(1800)
            entry.exercise = exercise
            entry.session = session
            set.exercise = exercise
            set.session = session
            try context.save()
        }

        let repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(url: url)
        )
        let workout = try XCTUnwrap(repository.workouts().first)
        XCTAssertEqual(workout.name, "Push Day")
        XCTAssertEqual(workout.endedAt, day.addingTimeInterval(1800))
        XCTAssertEqual(workout.sortedEntries.map { $0.exercise?.name }, ["Bench"])
        XCTAssertEqual(workout.sets.map(\.weightKg), [60])
        XCTAssertEqual(workout.sets.map(\.reps), [8])
    }

    func testWorkoutsFromTheThirdVersionAreKept() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "old.store")
        let day = Date(timeIntervalSince1970: 1_750_000_000)

        try autoreleasepool {
            let old = try ModelContainer(
                for: ThirdVersion.Exercise.self, ThirdVersion.WorkoutSession.self,
                ThirdVersion.WorkoutExercise.self, ThirdVersion.ExerciseSet.self,
                ThirdVersion.SavedWorkout.self, ThirdVersion.SavedWorkoutExercise.self,
                configurations: ModelConfiguration(url: url)
            )
            let context = old.mainContext
            let session = ThirdVersion.WorkoutSession(name: "Leg Day", date: day)
            let exercise = ThirdVersion.Exercise(name: "Squat")
            let entry = ThirdVersion.WorkoutExercise(order: 0)
            let set = ThirdVersion.ExerciseSet(weightKg: 80, reps: 6, date: day)
            let saved = ThirdVersion.SavedWorkout(name: "Leg Day")
            let item = ThirdVersion.SavedWorkoutExercise(order: 0, setCount: 3)
            context.insert(session)
            context.insert(exercise)
            context.insert(entry)
            context.insert(set)
            context.insert(saved)
            context.insert(item)
            entry.exercise = exercise
            entry.session = session
            set.exercise = exercise
            set.session = session
            session.savedWorkout = saved
            item.exercise = exercise
            item.savedWorkout = saved
            try context.save()
        }

        let repository = SwiftDataWorkoutRepository(
            container: try SwiftDataWorkoutRepository.makeContainer(url: url)
        )
        let workout = try XCTUnwrap(repository.workouts().first)
        XCTAssertEqual(workout.savedWorkout?.sortedItems.map(\.setCount), [3])
        let set = try XCTUnwrap(workout.sortedEntries.first?.sortedSets.first)
        XCTAssertEqual(set.weightKg, 80)
        XCTAssertEqual(set.reps, 6)
        XCTAssertNil(set.formText)
        try repository.saveFormResult(FormResult(reps: 7), forSet: set.persistentModelID)
        XCTAssertEqual(set.formScore, 100)
    }
}
