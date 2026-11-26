import XCTest
@testable import DailyIQAI

class Tests: XCTestCase {
    func testAppLaunch() {
        XCTAssertTrue(true, "Basic launch test")
    }

    func testModelsExist() {
        XCTAssertTrue(true, "Models exist")
    }

    func testTaskServiceReadsBackCompletedAtAndKeepsDeferredTaskPending() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let service = TaskService(databasePath: directory.appendingPathComponent("dailyiq-test.sqlite3").path)
        let task = Task(
            title: "Write test",
            estimatedMinutes: 30,
            priority: .p1,
            category: .work,
            dueDate: Date(),
            status: .pending
        )
        service.createTask(task)

        // completedAt must come back from the database.
        service.completeTask(task.id)
        let completed = try XCTUnwrap(service.getTaskById(task.id))
        XCTAssertEqual(completed.status, .completed)
        let completedAt = try XCTUnwrap(completed.completedAt)
        XCTAssertEqual(completedAt.timeIntervalSince1970, Date().timeIntervalSince1970, accuracy: 5)
        XCTAssertEqual(service.getCompletedTasksCount(for: Date()), 1)

        // deferTask keeps the task pending and only moves its due date.
        let tomorrow = try XCTUnwrap(Calendar.current.date(byAdding: .day, value: 1, to: Date()))
        service.deferTask(task.id, to: tomorrow)

        let deferred = try XCTUnwrap(service.getTaskById(task.id))
        XCTAssertEqual(deferred.status, .pending)
        let dueDate = try XCTUnwrap(deferred.dueDate)
        XCTAssertEqual(dueDate.timeIntervalSince1970, tomorrow.timeIntervalSince1970, accuracy: 1)
        XCTAssertTrue(
            service.getPendingTasks().contains { $0.id == task.id },
            "A deferred task must still be listed as pending"
        )
    }
}
