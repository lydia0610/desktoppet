import SwiftUI
import SwiftData

struct MenuBarView: View {
    @Query(filter: #Predicate<PetTask> { !$0.isCompleted },
           sort: \.createdAt) var tasks: [PetTask]
    @Environment(\.modelContext) var context
    @ObservedObject var avatarStore = AvatarStore.shared
    @State private var newTask = ""
    @State private var apiKey = UserDefaults.standard.string(forKey: "claude_api_key") ?? ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {

            // 标题
            HStack {
                Text("🐱 桌面宠物").font(.headline)
                Spacer()
                Button {
                    PetWindowController.shared.toggle()
                } label: {
                    Image(systemName: "eye")
                }
                .buttonStyle(.plain)
                .help("显示/隐藏宠物")
            }

            Divider()

            // 任务列表
            Text("待办事项").font(.caption).foregroundColor(.secondary)
            if tasks.isEmpty {
                Text("暂无任务，跟我聊天添加吧~")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(tasks) { task in
                    HStack {
                        Button { complete(task) } label: {
                            Image(systemName: "circle")
                                .foregroundColor(.blue)
                        }
                        .buttonStyle(.plain)
                        Text(task.title)
                            .lineLimit(1)
                            .font(.callout)
                        Spacer()
                        if let due = task.dueDate {
                            Text(due, style: .time)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }

            // 快速添加
            HStack {
                TextField("快速添加任务…", text: $newTask)
                    .textFieldStyle(.roundedBorder)
                    .controlSize(.small)
                    .onSubmit { addTask() }
                Button("+") { addTask() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }

            Divider()

            // 形象切换
            Text("我的形象").font(.caption).foregroundColor(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(avatarStore.avatars) { avatar in
                        Button(avatar.name) {
                            avatarStore.select(avatar)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .tint(avatarStore.currentAvatarId == avatar.id ? .blue : .gray)
                    }
                }
            }

            Divider()

            // Claude API Key
            Text("Claude API Key").font(.caption).foregroundColor(.secondary)
            SecureField("sk-ant-...", text: $apiKey)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .onChange(of: apiKey) { _, v in
                    UserDefaults.standard.set(v, forKey: "claude_api_key")
                }

            Divider()

            Button("退出") { NSApp.terminate(nil) }
                .foregroundColor(.red)
                .font(.caption)
        }
        .padding(14)
        .frame(width: 260)
    }

    private func addTask() {
        guard !newTask.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        context.insert(PetTask(title: newTask))
        try? context.save()
        newTask = ""
    }

    private func complete(_ task: PetTask) {
        task.isCompleted = true
        try? context.save()
    }
}
