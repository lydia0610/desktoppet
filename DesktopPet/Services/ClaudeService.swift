import Foundation

struct ClaudeService {
    private let apiKey: String
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    init(apiKey: String) { self.apiKey = apiKey }

    func chat(userMessage: String, taskContext: String) async throws -> String {
        let system = """
        你是一只住在用户桌面上的可爱宠物，性格活泼、关心主人，说话带点萌感。
        你能帮助管理待办任务。识别到任务操作时，在回复末尾附加 JSON 标记：
        - 添加任务：[ACTION:ADD_TASK title="任务名称" dueDate="2026-03-28 15:00"]（dueDate可省略）
        - 查询任务：[ACTION:LIST_TASKS]
        - 完成任务：[ACTION:COMPLETE_TASK index=1]
        当前任务列表：
        \(taskContext)
        """
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        let body: [String: Any] = [
            "model": "claude-sonnet-4-6",
            "max_tokens": 512,
            "system": system,
            "messages": [["role": "user", "content": userMessage]]
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await URLSession.shared.data(for: req)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        return (json?["content"] as? [[String: Any]])?.first?["text"] as? String
            ?? "喵呜，我没听清楚~"
    }
}
