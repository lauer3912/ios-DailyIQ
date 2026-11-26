import Foundation
import SQLite

/// Canonical schema for the shared `tasks` table.
/// TaskService and DataService both open the same database file, so they must
/// agree on the columns and the value format (unix timestamps, enum raw values).
enum TaskSchema {
    static let columnDefinitions: [(name: String, definition: String)] = [
        ("id", "TEXT PRIMARY KEY NOT NULL"),
        ("title", "TEXT NOT NULL DEFAULT ''"),
        ("notes", "TEXT"),
        ("estimated_minutes", "INTEGER NOT NULL DEFAULT 0"),
        ("priority", "INTEGER NOT NULL DEFAULT 0"),
        ("category", "TEXT NOT NULL DEFAULT ''"),
        ("energy_required", "INTEGER NOT NULL DEFAULT 0"),
        ("due_date", "DOUBLE"),
        ("recurring_frequency", "TEXT"),
        ("recurring_interval", "INTEGER"),
        ("status", "TEXT NOT NULL DEFAULT 'pending'"),
        ("created_at", "DOUBLE NOT NULL DEFAULT 0"),
        ("completed_at", "DOUBLE")
    ]

    /// Adds columns that are missing from databases created by an older schema.
    static func migrate(_ db: Connection) {
        do {
            let existing = Set(
                try db.prepare("PRAGMA table_info(tasks)").compactMap { $0[1] as? String }
            )
            for column in columnDefinitions where !existing.contains(column.name) {
                // A primary key cannot be added to an existing table.
                guard column.name != "id" else { continue }
                try db.run("ALTER TABLE tasks ADD COLUMN \(column.name) \(column.definition)")
            }
        } catch {
            print("Task schema migration error: \(error)")
        }
    }
}

class TaskService {
    static let shared = TaskService()

    private var db: Connection?
    private let tasksTable = Table("tasks")
    private let focusSessions = Table("focus_sessions")

    // Column definitions
    private let id = Expression<String>("id")
    private let title = Expression<String>("title")
    private let notes = Expression<String?>("notes")
    private let estimatedMinutes = Expression<Int>("estimated_minutes")
    private let priority = Expression<Int>("priority")
    private let category = Expression<String>("category")
    private let energyRequired = Expression<Int>("energy_required")
    private let dueDate = Expression<Double?>("due_date")
    private let recurringFrequency = Expression<String?>("recurring_frequency")
    private let recurringInterval = Expression<Int?>("recurring_interval")
    private let status = Expression<String>("status")
    private let createdAt = Expression<Double>("created_at")
    private let completedAt = Expression<Double?>("completed_at")

    // Focus session columns
    private let sessionId = Expression<String>("id")
    private let sessionTaskId = Expression<String?>("task_id")
    private let sessionMinutes = Expression<Int>("minutes")
    private let sessionEndedAt = Expression<Double>("ended_at")

    private let databasePath: String

    private init() {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        databasePath = documentsPath.appendingPathComponent("dailyiq.sqlite3").path
        setupDatabase()
    }

    /// Test-only entry point: opens the given database file instead of the app's.
    init(databasePath: String) {
        self.databasePath = databasePath
        setupDatabase()
    }

    private func setupDatabase() {
        do {
            db = try Connection(databasePath)

            try db?.run(tasksTable.create(ifNotExists: true) { t in
                t.column(id, primaryKey: true)
                t.column(title)
                t.column(notes)
                t.column(estimatedMinutes)
                t.column(priority)
                t.column(category)
                t.column(energyRequired)
                t.column(dueDate)
                t.column(recurringFrequency)
                t.column(recurringInterval)
                t.column(status)
                t.column(createdAt)
                t.column(completedAt)
            })

            try db?.run(focusSessions.create(ifNotExists: true) { t in
                t.column(sessionId, primaryKey: true)
                t.column(sessionTaskId)
                t.column(sessionMinutes)
                t.column(sessionEndedAt)
            })

            if let db = db {
                TaskSchema.migrate(db)
            }
        } catch {
            print("Database setup error: \(error)")
        }
    }

    // MARK: - CRUD Operations

    func createTask(_ task: Task) {
        do {
            let insert = tasksTable.insert(
                id <- task.id.uuidString,
                title <- task.title,
                notes <- task.notes,
                estimatedMinutes <- task.estimatedMinutes,
                priority <- task.priority.rawValue,
                category <- task.category.rawValue,
                energyRequired <- task.energyRequired.rawValue,
                dueDate <- task.dueDate?.timeIntervalSince1970,
                recurringFrequency <- task.recurring?.frequency.rawValue,
                recurringInterval <- task.recurring?.interval,
                status <- task.status.rawValue,
                createdAt <- task.createdAt.timeIntervalSince1970,
                completedAt <- task.completedAt?.timeIntervalSince1970
            )
            try db?.run(insert)
        } catch {
            print("Insert task error: \(error)")
        }
    }

    func getAllTasks() -> [Task] {
        var tasks: [Task] = []
        do {
            guard let db = db else { return [] }
            for row in try db.prepare(tasksTable.order(createdAt.desc)) {
                let task = rowToTask(row)
                tasks.append(task)
            }
        } catch {
            print("Fetch tasks error: \(error)")
        }
        return tasks
    }

    func getPendingTasks() -> [Task] {
        return getAllTasks().filter { $0.status == .pending }
    }

    func getTasksForDate(_ date: Date) -> [Task] {
        let calendar = Calendar.current
        return getAllTasks().filter { task in
            guard let dueDate = task.dueDate else { return false }
            return calendar.isDate(dueDate, inSameDayAs: date)
        }
    }

    func updateTask(_ task: Task) {
        do {
            let taskRow = tasksTable.filter(id == task.id.uuidString)
            try db?.run(taskRow.update(
                title <- task.title,
                notes <- task.notes,
                estimatedMinutes <- task.estimatedMinutes,
                priority <- task.priority.rawValue,
                category <- task.category.rawValue,
                energyRequired <- task.energyRequired.rawValue,
                dueDate <- task.dueDate?.timeIntervalSince1970,
                recurringFrequency <- task.recurring?.frequency.rawValue,
                recurringInterval <- task.recurring?.interval,
                status <- task.status.rawValue,
                completedAt <- task.completedAt?.timeIntervalSince1970
            ))
        } catch {
            print("Update task error: \(error)")
        }
    }

    func deleteTask(_ taskId: UUID) {
        do {
            let taskRow = tasksTable.filter(id == taskId.uuidString)
            try db?.run(taskRow.delete())
        } catch {
            print("Delete task error: \(error)")
        }
    }

    func completeTask(_ taskId: UUID) {
        guard var task = getTaskById(taskId) else { return }
        task.status = .completed
        task.completedAt = Date()
        updateTask(task)
    }

    /// Moves a task to a later day. The task stays `.pending` so it shows up in
    /// today's pending list again once its new due date arrives; marking it
    /// `.deferred` would drop it out of every pending query permanently.
    func deferTask(_ taskId: UUID, to date: Date) {
        guard var task = getTaskById(taskId) else { return }
        task.status = .pending
        task.dueDate = date
        updateTask(task)
    }

    func getTaskById(_ taskId: UUID) -> Task? {
        do {
            guard let db = db else { return nil }
            let query = tasksTable.filter(id == taskId.uuidString)
            if let row = try db.pluck(query) {
                return rowToTask(row)
            }
        } catch {
            print("Get task by ID error: \(error)")
        }
        return nil
    }

    private func rowToTask(_ row: Row) -> Task {
        let priorityVal = Priority(rawValue: row[priority]) ?? .p2
        let categoryVal = Category(rawValue: row[category]) ?? .personal
        let energyVal = EnergyLevel(rawValue: row[energyRequired]) ?? .medium
        let statusVal = TaskStatus(rawValue: row[status]) ?? .pending

        var recurringRule: RecurringRule?
        if let freqStr = row[recurringFrequency],
           let freq = RecurringRule.Frequency(rawValue: freqStr),
           let interval = row[recurringInterval] {
            recurringRule = RecurringRule(frequency: freq, interval: interval)
        }

        return Task(
            id: UUID(uuidString: row[id]) ?? UUID(),
            title: row[title],
            notes: row[notes],
            estimatedMinutes: row[estimatedMinutes],
            priority: priorityVal,
            category: categoryVal,
            energyRequired: energyVal,
            dueDate: row[dueDate].map { Date(timeIntervalSince1970: $0) },
            recurring: recurringRule,
            status: statusVal,
            createdAt: Date(timeIntervalSince1970: row[createdAt]),
            completedAt: row[completedAt].map { Date(timeIntervalSince1970: $0) }
        )
    }

    // MARK: - Statistics

    // MARK: - Focus Sessions

    /// Saves a finished focus session so the Insights tab and Today summary
    /// show real numbers instead of a hardcoded zero.
    func recordFocusSession(taskId: UUID?, minutes: Int, endedAt: Date = Date()) {
        guard minutes > 0 else { return }
        do {
            let insert = focusSessions.insert(
                sessionId <- UUID().uuidString,
                sessionTaskId <- taskId?.uuidString,
                sessionMinutes <- minutes,
                sessionEndedAt <- endedAt.timeIntervalSince1970
            )
            try db?.run(insert)
        } catch {
            print("Record focus session error: \(error)")
        }
    }

    func getCompletedTasksCount(for date: Date) -> Int {
        let calendar = Calendar.current
        return getAllTasks().filter { task in
            guard let completedAt = task.completedAt else { return false }
            return task.status == .completed && calendar.isDate(completedAt, inSameDayAs: date)
        }.count
    }

    func getTotalFocusMinutes(for date: Date) -> Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return 0 }

        do {
            guard let db = db else { return 0 }
            let query = focusSessions.filter(
                sessionEndedAt >= start.timeIntervalSince1970 && sessionEndedAt < end.timeIntervalSince1970
            )
            return try db.prepare(query).reduce(0) { $0 + $1[sessionMinutes] }
        } catch {
            print("Fetch focus sessions error: \(error)")
            return 0
        }
    }

    /// Minutes focused per hour of the day, used for the Insights peak hour.
    func getFocusMinutesByHour(for date: Date) -> [Int: Int] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [:] }

        var result: [Int: Int] = [:]
        do {
            guard let db = db else { return result }
            let query = focusSessions.filter(
                sessionEndedAt >= start.timeIntervalSince1970 && sessionEndedAt < end.timeIntervalSince1970
            )
            for row in try db.prepare(query) {
                let endedAt = Date(timeIntervalSince1970: row[sessionEndedAt])
                let hour = calendar.component(.hour, from: endedAt)
                result[hour, default: 0] += row[sessionMinutes]
            }
        } catch {
            print("Fetch focus sessions error: \(error)")
        }
        return result
    }

    func getStreak() -> Int {
        // Calculate consecutive days with completed tasks
        let calendar = Calendar.current
        var streak = 0
        var currentDate = calendar.startOfDay(for: Date())

        while true {
            let completedCount = getCompletedTasksCount(for: currentDate)
            if completedCount > 0 {
                streak += 1
                currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate) ?? currentDate
            } else {
                break
            }
        }
        return streak
    }
}
