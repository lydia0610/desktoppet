import SwiftUI

struct ChatBubbleOverlay: View {
    @ObservedObject var vm: ChatViewModel

    var body: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                if vm.isVisible {
                    ChatBubbleView(vm: vm)
                        .transition(.scale(scale: 0.8, anchor: .bottomTrailing).combined(with: .opacity))
                        .padding(.trailing, 24)
                        .padding(.bottom, 120)
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: vm.isVisible)
    }
}

struct ChatBubbleView: View {
    @ObservedObject var vm: ChatViewModel
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 消息列表
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(vm.messages) { msg in
                            HStack {
                                if msg.isUser { Spacer(minLength: 40) }
                                Text(msg.text)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(msg.isUser
                                        ? Color.blue.opacity(0.85)
                                        : Color.white.opacity(0.92))
                                    .foregroundColor(msg.isUser ? .white : .black)
                                    .cornerRadius(12)
                                if !msg.isUser { Spacer(minLength: 40) }
                            }
                            .id(msg.id)
                        }
                        if vm.isTyping {
                            HStack {
                                Text("喵喵喵…")
                                    .foregroundColor(.secondary)
                                    .italic()
                                    .padding(.horizontal, 10)
                                Spacer()
                            }
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .frame(maxHeight: 200)
                .onChange(of: vm.messages.count) { _, _ in
                    proxy.scrollTo(vm.messages.last?.id)
                }
            }

            Divider()

            // 输入区
            HStack(spacing: 6) {
                TextField("说点什么…", text: $vm.inputText)
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .onSubmit { Task { await vm.send() } }
                Button("发送") { Task { await vm.send() } }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                Button { vm.hide() } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.15), radius: 10)
        .frame(width: 280)
        .onAppear { focused = true }
        .onExitCommand { vm.hide() }
    }
}
