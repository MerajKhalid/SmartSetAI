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
}
