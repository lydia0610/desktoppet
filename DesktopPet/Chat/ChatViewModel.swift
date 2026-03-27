import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
}

@MainActor
class ChatViewModel: ObservableObject {
    @Published var isVisible = false
    @Published var inputText = ""
    @Published var messages: [ChatMessage] = []
    @Published var isTyping = false

    func toggle() {
        isVisible ? hide() : show()
    }

    func show() {
        isVisible = true
        if messages.isEmpty {
            messages.append(ChatMessage(isUser: false, text: "喵~ 主人好！有什么我能帮你的吗？"))
        }
    }

    func hide() {
        isVisible = false
        inputText = ""
    }

    func send() async {
        guard !inputText.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let userText = inputText
        messages.append(ChatMessage(isUser: true, text: userText))
        inputText = ""
        isTyping = true

        do {
            let apiKey = UserDefaults.standard.string(forKey: "claude_api_key") ?? ""
            guard !apiKey.isEmpty else {
                throw NSError(domain: "NoAPIKey", code: 0)
            }
            let context = TaskManager.shared.todaySummary()
            let reply = try await ClaudeService(apiKey: apiKey).chat(
                userMessage: userText, taskContext: context
            )
            await TaskManager.shared.parseAndExecute(reply)
            let display = reply.replacingOccurrences(
                of: #"\[ACTION:[^\]]+\]"#, with: "", options: .regularExpression
            ).trimmingCharacters(in: .whitespacesAndNewlines)
            messages.append(ChatMessage(isUser: false, text: display.isEmpty ? "喵~" : display))
        } catch {
            let fallback = LocalFallbackService.parse(userText)
            let display = fallback.replacingOccurrences(
                of: #"\[ACTION:[^\]]+\]"#, with: "", options: .regularExpression
            ).trimmingCharacters(in: .whitespacesAndNewlines)
            await TaskManager.shared.parseAndExecute(fallback)
            messages.append(ChatMessage(isUser: false, text: "（离线）\(display)"))
        }
        isTyping = false
    }
}
