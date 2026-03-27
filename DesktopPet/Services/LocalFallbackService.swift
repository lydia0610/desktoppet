import Foundation

struct LocalFallbackService {
    static func parse(_ input: String) -> String {
        let s = input.lowercased()
        if (s.contains("加") || s.contains("添加")) && s.contains("任务") {
            return "好的主人，我帮你记下来啦！[ACTION:ADD_TASK title=\"\(input)\"]"
        }
        if s.contains("查") || s.contains("今天") || s.contains("有什么") {
            return "[ACTION:LIST_TASKS]"
        }
        if s.contains("完成") || s.contains("做完") {
            return "太棒了主人！[ACTION:COMPLETE_TASK index=1]"
        }
        return "喵呜，我现在没有网络，只能帮你管理任务哦~"
    }
}
