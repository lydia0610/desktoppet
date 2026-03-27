import SwiftData
import Foundation

@Model
class PetTask {
    var id: UUID = UUID()
    var title: String
    var dueDate: Date?
    var isCompleted: Bool = false
    var createdAt: Date = Date()

    init(title: String, dueDate: Date? = nil) {
        self.title = title
        self.dueDate = dueDate
    }
}
