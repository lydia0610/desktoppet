import SwiftData
import Foundation

@MainActor
class TaskManager {
    static let shared = TaskManager()
    var modelContext: ModelContext?

    func configure(with context: ModelContext) {
        self.modelContext = context
    }

    func addTask(title: String, dueDate: Date? = nil) {
        guard let ctx = modelContext else { return }
        ctx.insert(PetTask(title: title, dueDate: dueDate))
        try? ctx.save()
    }

    func todayTasks() -> [PetTask] {
        guard let ctx = modelContext else { return [] }
        let desc = FetchDescriptor<PetTask>(
            predicate: #Predicate { !$0.isCompleted },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return (try? ctx.fetch(desc)) ?? []
    }

    func todaySummary() -> String {
        let tasks = todayTasks()
        guard !tasks.isEmpty else { return "暂无待办任务" }
        return tasks.enumerated()
            .map { "\($0.offset + 1). \($0.element.title)" }
            .joined(separator: "\n")
    }

    func completeTask(at index: Int) {
        let tasks = todayTasks()
        guard index < tasks.count else { return }
        tasks[index].isCompleted = true
        try? modelContext?.save()
    }

    func parseAndExecute(_ text: String) {
        if text.contains("[ACTION:LIST_TASKS]") { return }
        // 提取任务标题
        if let range = text.range(of: #"title="([^"]+)""#, options: .regularExpression) {
            var title = String(text[range])
            title = title.replacingOccurrences(of: "title=\"", with: "")
            title = title.replacingOccurrences(of: "\"", with: "")
            if !title.isEmpty { addTask(title: title) }
        }
        // 提取完成索引
        if let range = text.range(of: #"index=(\d+)"#, options: .regularExpression) {
            let idx = Int(String(text[range]).replacingOccurrences(of: "index=", with: "")) ?? 1
            completeTask(at: idx - 1)
        }
    }

    func startReminderTimer(onDue: @escaping (PetTask) -> Void) {
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                let now = Date()
                self.todayTasks().forEach { task in
                    if let due = task.dueDate, due <= now {
                        task.isCompleted = true
                        try? self.modelContext?.save()
                        onDue(task)
                    }
                }
            }
        }
    }
}
