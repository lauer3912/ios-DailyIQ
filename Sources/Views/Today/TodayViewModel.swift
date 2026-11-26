import Foundation

class TodayViewModel {

    var dailySchedule: DailySchedule
    private let taskService = TaskService.shared
    private let aiSchedulingService = AISchedulingService.shared

    init() {
        self.dailySchedule = DailySchedule()
    }

    func generateDailySchedule() {
        // Pending tasks that are due today or earlier (or have no due date).
        // Deferred tasks keep a later due date, so they stay out of today's plan
        // until their new day arrives.
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let pendingTasks = taskService.getPendingTasks().filter { task in
            guard let dueDate = task.dueDate else { return true }
            return calendar.startOfDay(for: dueDate) <= today
        }

        // Use AI scheduling service to generate optimized schedule
        let scheduleDate = Date()
        let blocks = aiSchedulingService.generateDailySchedule(for: scheduleDate, tasks: pendingTasks)

        // Calculate completion stats
        let completedTasks = blocks.filter { $0.task.status == .completed }.count
        let totalTasks = blocks.count

        // Calculate current energy level (average of scheduled blocks)
        let avgEnergy = blocks.isEmpty ? 70 : blocks.reduce(0) { $0 + $1.energyLevel } / blocks.count

        self.dailySchedule = DailySchedule(
            date: scheduleDate,
            taskBlocks: blocks,
            energyLevel: avgEnergy,
            completedTasks: completedTasks,
            totalTasks: totalTasks
        )
    }

    func completeTask(_ blockId: UUID) {
        // Update in database
        if let block = dailySchedule.taskBlocks.first(where: { $0.id == blockId }) {
            taskService.completeTask(block.task.id)
        }

        // Update local state
        if let index = dailySchedule.taskBlocks.firstIndex(where: { $0.id == blockId }) {
            dailySchedule.taskBlocks[index].task.status = .completed
            dailySchedule.completedTasks += 1
        }
    }

    func deferTask(_ blockId: UUID) {
        // Update in database
        if let block = dailySchedule.taskBlocks.first(where: { $0.id == blockId }) {
            let tomorrow = Date().adding(days: 1)
            taskService.deferTask(block.task.id, to: tomorrow)
        }

        // Update local state
        if let index = dailySchedule.taskBlocks.firstIndex(where: { $0.id == blockId }) {
            // The task stays pending in the database (only its due date moves),
            // so mirror that here instead of marking it deferred.
            dailySchedule.taskBlocks[index].task.status = .pending
            // Remove from today's schedule
            dailySchedule.taskBlocks.remove(at: index)
            dailySchedule.totalTasks -= 1
        }
    }

    /// Real numbers for the header summary: what is done today and how long
    /// the user actually focused.
    struct TodayStats {
        let completed: Int
        let total: Int
        let focusMinutes: Int
    }

    func getTodayStats() -> TodayStats {
        let completed = taskService.getCompletedTasksCount(for: Date())
        let remaining = dailySchedule.taskBlocks.filter { $0.task.status != .completed }.count
        return TodayStats(
            completed: completed,
            total: completed + remaining,
            focusMinutes: taskService.getTotalFocusMinutes(for: Date())
        )
    }

    func nextTaskToFocus() -> Task? {
        dailySchedule.taskBlocks
            .first { $0.task.status != .completed }?
            .task
    }

    func recordFocusSession(minutes: Int) {
        taskService.recordFocusSession(taskId: nil, minutes: minutes)
    }

    func rescheduleTask(_ blockId: UUID, to newStart: Date) {
        if let index = dailySchedule.taskBlocks.firstIndex(where: { $0.id == blockId }) {
            let oldBlock = dailySchedule.taskBlocks[index]
            let newBlock = aiSchedulingService.rescheduleTask(oldBlock, to: newStart)
            dailySchedule.taskBlocks[index] = newBlock
        }
    }

    func regenerateSchedule() {
        generateDailySchedule()
    }

    func getMorningBriefing() -> String {
        return aiSchedulingService.generateMorningBriefing(
            schedule: dailySchedule.taskBlocks,
            energyLevel: dailySchedule.energyLevel
        )
    }

    func getEveningReview() -> String {
        let completedMinutes = dailySchedule.taskBlocks
            .filter { $0.task.status == .completed }
            .reduce(0) { total, block in
                let minutes = Calendar.current.dateComponents([.minute], from: block.startTime, to: block.endTime).minute ?? 0
                return total + minutes
            }

        return aiSchedulingService.generateEveningReview(
            completedTasks: dailySchedule.completedTasks,
            totalTasks: dailySchedule.totalTasks,
            focusMinutes: completedMinutes
        )
    }

}
