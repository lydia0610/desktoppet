# 桌面数字宠物 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 构建一个 macOS 桌面数字宠物应用，宠物在桌面自由游荡、响应鼠标、支持 AI 对话、记录待办任务并到期提醒。

**Architecture:** 透明全屏 NSWindow 承载 SpriteKit 场景作为宠物动画层，SwiftUI 负责气泡对话框和菜单栏 UI。PetBrain 状态机驱动宠物行为，ClaudeService 处理 AI 对话和任务意图解析，SwiftData 持久化任务数据。

**Tech Stack:** Swift 5.9, macOS 13.0+, SpriteKit, SwiftUI, SwiftData, Claude API (claude-sonnet-4-6)

---

## 文件结构

```
DesktopPet/
├── DesktopPetApp.swift          # @main 入口，初始化菜单栏和宠物窗口
├── AppDelegate.swift            # NSApplication 代理，处理应用生命周期
├── Window/
│   ├── PetWindow.swift          # 透明 NSWindow 子类，实现鼠标穿透
│   └── PetWindowController.swift # 窗口生命周期管理
├── Pet/
│   ├── PetScene.swift           # SKScene，包含宠物精灵和物理动效
│   ├── PetBrain.swift           # 状态机（游荡/跟随/待机/对话/提醒/失焦）
│   └── PetAnimator.swift        # 每个状态对应的 SKAction 动画
├── Avatar/
│   ├── AvatarEngine.swift       # 加载 PNG → SKSpriteNode，切换形象
│   └── AvatarStore.swift        # 管理已保存的形象列表（UserDefaults）
├── Chat/
│   ├── ChatBubbleView.swift     # SwiftUI 气泡输入框
│   └── ChatViewModel.swift      # 对话状态管理，调用 ClaudeService
├── Services/
│   ├── ClaudeService.swift      # Claude API 调用，意图解析
│   └── LocalFallbackService.swift # 离线规则解析（加/查/完成任务）
├── Tasks/
│   ├── PetTask.swift            # SwiftData @Model
│   └── TaskManager.swift        # CRUD + Timer 每分钟检查到期任务
├── MenuBar/
│   └── MenuBarView.swift        # SwiftUI 菜单栏弹出面板
└── Resources/
    └── Assets.xcassets/
        ├── cat_default          # 内置白猫 PNG
        ├── bear_default         # 内置小熊 PNG
        └── girl_default         # 内置马卡龙少女 PNG
```

---

## Task 1: Xcode 项目初始化

**Files:**
- Create: `DesktopPet.xcodeproj`
- Create: `DesktopPet/DesktopPetApp.swift`
- Create: `DesktopPet/AppDelegate.swift`

- [ ] **Step 1: 新建 Xcode 项目**

  Xcode → File → New → Project → macOS → App
  - Product Name: `DesktopPet`
  - Interface: `SwiftUI`
  - Language: `Swift`
  - Storage: `SwiftData`
  - 保存到 `/Users/dengshuling/Desktop/DesktopPet/`

- [ ] **Step 2: 删除默认生成的文件**

  删除 `ContentView.swift`、`Item.swift`（Move to Trash）

- [ ] **Step 3: 写入 AppDelegate**

  创建 `AppDelegate.swift`：

```swift
import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 隐藏 Dock 图标，纯菜单栏应用
        NSApp.setActivationPolicy(.accessory)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }
}
```

- [ ] **Step 4: 更新 DesktopPetApp.swift**

```swift
import SwiftUI
import SwiftData

@main
struct DesktopPetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        MenuBarExtra("🐱", systemImage: "pawprint.fill") {
            MenuBarView()
        }
        .menuBarExtraStyle(.window)
    }
}
```

- [ ] **Step 5: 构建确认无错误**

  `⌘ + B`，Expected: Build Succeeded

- [ ] **Step 6: Commit**

```bash
cd /Users/dengshuling/Desktop/DesktopPet
git init
git add .
git commit -m "feat: init project, hide dock icon, menu bar entry"
```

---

## Task 2: 透明悬浮窗（PetWindow）

**Files:**
- Create: `DesktopPet/Window/PetWindow.swift`
- Create: `DesktopPet/Window/PetWindowController.swift`

- [ ] **Step 1: 创建 PetWindow.swift**

```swift
import AppKit
import SpriteKit

class PetWindow: NSWindow {
    init() {
        let screen = NSScreen.main!.frame
        super.init(
            contentRect: screen,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        level = .floating
        ignoresMouseEvents = false
        collectionBehavior = [.canJoinAllSpaces, .stationary]
        isMovable = false
    }

    // 只有点击落在宠物精灵范围内才响应，其他区域穿透
    override func mouseDown(with event: NSEvent) {
        let point = event.locationInWindow
        guard let skView = contentView as? SKView,
              let scene = skView.scene as? PetScene else { return }
        if scene.petContains(windowPoint: point) {
            super.mouseDown(with: event)
        }
    }
}
```

- [ ] **Step 2: 创建 PetWindowController.swift**

```swift
import AppKit
import SpriteKit

class PetWindowController {
    static let shared = PetWindowController()
    private var window: PetWindow?

    func show() {
        guard window == nil else { return }
        let win = PetWindow()
        let skView = SKView(frame: NSScreen.main!.frame)
        skView.allowsTransparency = true
        skView.backgroundColor = .clear
        let scene = PetScene()
        scene.backgroundColor = .clear
        scene.scaleMode = .resizeFill
        skView.presentScene(scene)
        win.contentView = skView
        win.makeKeyAndOrderFront(nil)
        window = win
    }

    func hide() {
        window?.orderOut(nil)
        window = nil
    }

    func toggle() {
        if window != nil { hide() } else { show() }
    }
}
```

- [ ] **Step 3: 在 AppDelegate 中启动窗口**

  在 `applicationDidFinishLaunching` 中添加：

```swift
PetWindowController.shared.show()
```

- [ ] **Step 4: 构建并运行**

  `⌘ + R`，验证：App 启动后 Dock 无图标，菜单栏出现 🐱 图标，桌面透明窗口存在（暂时空白）

- [ ] **Step 5: Commit**

```bash
git add .
git commit -m "feat: transparent floating window covering full screen"
```

---

## Task 3: 默认宠物精灵 + 基础场景

**Files:**
- Create: `DesktopPet/Pet/PetScene.swift`
- Modify: `Resources/Assets.xcassets`（添加 cat_default 图片）

- [ ] **Step 1: 添加默认白猫图片**

  将白猫 PNG（透明背景，256×256）拖入 `Assets.xcassets`，命名为 `cat_default`

- [ ] **Step 2: 创建 PetScene.swift**

```swift
import SpriteKit

class PetScene: SKScene {
    var petSprite: SKSpriteNode!
    private let petSize = CGSize(width: 80, height: 80)

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        setupPet()
    }

    private func setupPet() {
        let texture = SKTexture(imageNamed: "cat_default")
        petSprite = SKSpriteNode(texture: texture, size: petSize)
        petSprite.position = CGPoint(x: frame.midX, y: frame.midY)
        addChild(petSprite)
    }

    // 判断点击是否落在宠物精灵范围内
    func petContains(windowPoint: CGPoint) -> Bool {
        guard let view = view else { return false }
        let scenePoint = convertPoint(fromView: windowPoint)
        return petSprite.contains(scenePoint)
    }
}
```

- [ ] **Step 3: 运行确认宠物显示在桌面中央**

  `⌘ + R`，桌面中央应出现白猫图片

- [ ] **Step 4: Commit**

```bash
git add .
git commit -m "feat: default pet sprite rendered on transparent desktop"
```

---

## Task 4: PetAnimator — 基础物理动效

**Files:**
- Create: `DesktopPet/Pet/PetAnimator.swift`

- [ ] **Step 1: 创建 PetAnimator.swift**

```swift
import SpriteKit

struct PetAnimator {

    // 走路：左右位移 + 上下弹跳
    static func walkAction(direction: CGFloat) -> SKAction {
        let moveX = SKAction.moveBy(x: direction * 120, y: 0, duration: 1.2)
        let bounce = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 6, duration: 0.15),
            SKAction.moveBy(x: 0, y: -6, duration: 0.15)
        ])
        let bounceLoop = SKAction.repeat(bounce, count: 4)
        return SKAction.group([moveX, bounceLoop])
    }

    // 待机：呼吸缩放
    static func idleAction() -> SKAction {
        let breatheOut = SKAction.scale(to: 0.95, duration: 0.8)
        let breatheIn = SKAction.scale(to: 1.0, duration: 0.8)
        return SKAction.repeatForever(SKAction.sequence([breatheOut, breatheIn]))
    }

    // 落地果冻感：压扁再弹回
    static func landAction() -> SKAction {
        return SKAction.sequence([
            SKAction.scaleX(to: 1.3, y: 0.7, duration: 0.08),
            SKAction.scaleX(to: 0.9, y: 1.1, duration: 0.08),
            SKAction.scaleX(to: 1.0, y: 1.0, duration: 0.1)
        ])
    }

    // 提醒：快速蹦跳
    static func alertAction() -> SKAction {
        let jump = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 20, duration: 0.15),
            SKAction.moveBy(x: 0, y: -20, duration: 0.15)
        ])
        let shake = SKAction.sequence([
            SKAction.moveBy(x: -8, y: 0, duration: 0.05),
            SKAction.moveBy(x: 16, y: 0, duration: 0.05),
            SKAction.moveBy(x: -8, y: 0, duration: 0.05)
        ])
        return SKAction.repeat(SKAction.sequence([jump, shake]), count: 3)
    }

    // 翻转（转向时）
    static func flipAction(facingRight: Bool) -> SKAction {
        return SKAction.scaleX(to: facingRight ? 1.0 : -1.0, duration: 0.1)
    }
}
```

- [ ] **Step 2: 在 PetScene 中测试待机动效**

  在 `setupPet()` 末尾添加：

```swift
petSprite.run(PetAnimator.idleAction(), withKey: "idle")
```

- [ ] **Step 3: 运行确认宠物有呼吸动效**

- [ ] **Step 4: Commit**

```bash
git add .
git commit -m "feat: basic physics animations (walk, idle, land, alert)"
```

---

## Task 5: PetBrain — 状态机

**Files:**
- Create: `DesktopPet/Pet/PetBrain.swift`
- Modify: `DesktopPet/Pet/PetScene.swift`

- [ ] **Step 1: 创建 PetBrain.swift**

```swift
import Foundation
import CoreGraphics

enum PetState {
    case roaming
    case approaching   // 跑向鼠标
    case idle          // 坐在鼠标旁
    case boring        // 无聊（idle超过10秒）
    case chatting
    case alerting
    case backgrounded  // 失焦省电
}

class PetBrain: ObservableObject {
    @Published var state: PetState = .roaming

    private var mouseIdleTimer: Timer?
    private var boringTimer: Timer?
    private var lastMousePosition: CGPoint = .zero
    private var idleSeconds: Int = 0

    // 开始监听鼠标
    func startMouseTracking() {
        NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.onMouseMoved(event.locationInWindow)
        }
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.checkMouseIdle()
        }
    }

    private func onMouseMoved(_ position: CGPoint) {
        lastMousePosition = position
        idleSeconds = 0
        if state == .approaching || state == .idle || state == .boring {
            transition(to: .roaming)
        }
    }

    private func checkMouseIdle() {
        guard state == .roaming else { return }
        idleSeconds += 1
        if idleSeconds >= 3 {
            transition(to: .approaching)
        }
    }

    func transition(to newState: PetState) {
        guard state != newState else { return }
        state = newState
        if newState == .idle {
            boringTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
                self?.transition(to: .boring)
            }
        } else {
            boringTimer?.invalidate()
        }
    }

    func onAppBackground() { transition(to: .backgrounded) }
    func onAppForeground() { transition(to: .roaming) }

    var mousePosition: CGPoint { lastMousePosition }
}
```

- [ ] **Step 2: 在 PetScene 中接入 PetBrain**

  在 `PetScene` 中添加：

```swift
let brain = PetBrain()

override func didMove(to view: SKView) {
    backgroundColor = .clear
    setupPet()
    brain.startMouseTracking()
    // 观察状态变化
    Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
        self?.updatePetBehavior()
    }
}

private func updatePetBehavior() {
    switch brain.state {
    case .roaming:
        handleRoaming()
    case .approaching:
        // 等动画完成后再切换到 idle
        moveToward(brain.mousePosition) { [weak self] in
            self?.brain.transition(to: .idle)
        }
        brain.transition(to: .idle) // 先占位防重入，动画回调会再次设置
    case .idle, .boring:
        if petSprite.action(forKey: "idle") == nil {
            petSprite.run(PetAnimator.idleAction(), withKey: "idle")
        }
    case .alerting:
        petSprite.run(PetAnimator.alertAction())
    case .backgrounded:
        petSprite.isPaused = false // 降帧由 SKView 处理
    default: break
    }
}

private var roamTarget: CGPoint?
private var lastRoamTime: TimeInterval = 0

private func handleRoaming() {
    let now = CACurrentMediaTime()
    guard now - lastRoamTime > 2.5 else { return }
    lastRoamTime = now
    let x = CGFloat.random(in: 100...(frame.width - 100))
    let y = CGFloat.random(in: 100...(frame.height - 100))
    roamTarget = CGPoint(x: x, y: y)
    moveToward(CGPoint(x: x, y: y))
}

private func moveToward(_ target: CGPoint, completion: (() -> Void)? = nil) {
    let dx = target.x - petSprite.position.x
    let facingRight = dx > 0
    petSprite.removeAction(forKey: "idle")
    let flip = PetAnimator.flipAction(facingRight: facingRight)
    let walk = SKAction.move(to: target, duration: 1.2)
    let land = PetAnimator.landAction()
    petSprite.run(SKAction.sequence([flip, walk, land]), withKey: "move") {
        completion?()
    }
}
```

- [ ] **Step 3: 运行确认宠物会在桌面随机走动，鼠标静止3秒后跑过来**

- [ ] **Step 4: Commit**

```bash
git add .
git commit -m "feat: PetBrain state machine, roaming + mouse following"
```

---

## Task 6: 对话气泡 UI

**Files:**
- Create: `DesktopPet/Chat/ChatViewModel.swift`
- Create: `DesktopPet/Chat/ChatBubbleView.swift`
- Modify: `DesktopPet/Pet/PetScene.swift`

- [ ] **Step 1: 创建 ChatViewModel.swift**

```swift
import SwiftUI

@MainActor
class ChatViewModel: ObservableObject {
    @Published var isVisible = false
    @Published var inputText = ""
    @Published var messages: [(isUser: Bool, text: String)] = []
    @Published var isTyping = false

    func show() { isVisible = true }
    func hide() { isVisible = false; inputText = "" }

    func send() async {
        guard !inputText.isEmpty else { return }
        let userText = inputText
        messages.append((isUser: true, text: userText))
        inputText = ""
        isTyping = true
        // 下一个 Task 接入 Claude，暂时用假回复
        try? await Task.sleep(nanoseconds: 800_000_000)
        messages.append((isUser: false, text: "喵~ 收到了！(Claude 接入后会真正回复)"))
        isTyping = false
    }
}
```

- [ ] **Step 2: 创建 ChatBubbleView.swift**

```swift
import SwiftUI

struct ChatBubbleView: View {
    @ObservedObject var vm: ChatViewModel
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // 历史消息（最多显示3条）
            ForEach(vm.messages.suffix(3), id: \.text) { msg in
                HStack {
                    if msg.isUser { Spacer() }
                    Text(msg.text)
                        .padding(8)
                        .background(msg.isUser ? Color.blue.opacity(0.8) : Color.white.opacity(0.9))
                        .foregroundColor(msg.isUser ? .white : .black)
                        .cornerRadius(12)
                    if !msg.isUser { Spacer() }
                }
            }

            if vm.isTyping {
                HStack {
                    Text("喵喵喵...")
                        .foregroundColor(.gray)
                        .italic()
                    Spacer()
                }
            }

            // 输入框
            HStack {
                TextField("说点什么...", text: $vm.inputText)
                    .textFieldStyle(.roundedBorder)
                    .focused($focused)
                    .onSubmit { Task { await vm.send() } }
                Button("发送") { Task { await vm.send() } }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(12)
        .background(.regularMaterial)
        .cornerRadius(16)
        .shadow(radius: 8)
        .frame(width: 280)
        .onAppear { focused = true }
        .onExitCommand { vm.hide() }
    }
}
```

- [ ] **Step 3: 将气泡叠加到宠物窗口**

  在 `PetWindowController.show()` 中，用 `NSHostingView` 将 `ChatBubbleView` 覆盖在 SKView 上方：

```swift
let chatVM = ChatViewModel()
let chatView = NSHostingView(rootView:
    ChatBubbleView(vm: chatVM)
        .frame(width: 280)
        .offset(x: 0, y: 100)
        .opacity(chatVM.isVisible ? 1 : 0)
)
chatView.frame = win.frame
win.contentView?.addSubview(chatView)
```

- [ ] **Step 4: 点击宠物触发气泡**

  在 `PetScene` 的 `mouseDown` 中：

```swift
override func mouseDown(with event: NSEvent) {
    let point = convertPoint(fromView: event.locationInWindow)
    if petSprite.contains(point) {
        brain.transition(to: .chatting)
        NotificationCenter.default.post(name: .petTapped, object: nil)
    }
}

extension Notification.Name {
    static let petTapped = Notification.Name("petTapped")
}
```

- [ ] **Step 5: 运行确认点击宠物弹出气泡，ESC 关闭**

- [ ] **Step 6: Commit**

```bash
git add .
git commit -m "feat: chat bubble UI, tap pet to open, ESC to close"
```

---

## Task 7: 全局快捷键

**Files:**
- Modify: `DesktopPet/AppDelegate.swift`
- Modify: `DesktopPet/Info.plist`（添加 Accessibility 权限描述）

- [ ] **Step 1: 添加 Accessibility 权限描述到 Info.plist**

  Key: `NSAccessibilityUsageDescription`
  Value: `用于监听全局快捷键唤出宠物对话`

- [ ] **Step 2: 在 AppDelegate 注册全局快捷键（⌥ + Space）**

```swift
func registerGlobalHotkey() {
    NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
        // Option(⌥) + Space
        if event.modifierFlags.contains(.option) && event.keyCode == 49 {
            NotificationCenter.default.post(name: .petTapped, object: nil)
        }
    }
}
```

  在 `applicationDidFinishLaunching` 中调用 `registerGlobalHotkey()`

- [ ] **Step 3: 运行确认 ⌥ + Space 可以唤出对话气泡**

  首次运行系统会弹出"需要辅助功能权限"提示，在系统设置中允许即可

- [ ] **Step 4: Commit**

```bash
git add .
git commit -m "feat: global hotkey ⌥+Space to open chat bubble"
```

---

## Task 8: 任务管理（TaskManager + SwiftData）

**Files:**
- Create: `DesktopPet/Tasks/PetTask.swift`
- Create: `DesktopPet/Tasks/TaskManager.swift`
- Modify: `DesktopPet/DesktopPetApp.swift`

- [ ] **Step 1: 创建 PetTask.swift**

```swift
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
```

- [ ] **Step 2: 创建 TaskManager.swift**

```swift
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
        let descriptor = FetchDescriptor<PetTask>(
            predicate: #Predicate { !$0.isCompleted },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return (try? ctx.fetch(descriptor)) ?? []
    }

    func todaySummary() -> String {
        let tasks = todayTasks()
        if tasks.isEmpty { return "暂无待办任务" }
        return tasks.enumerated().map { "\($0.offset + 1). \($0.element.title)" }.joined(separator: "\n")
    }

    func completeTask(at index: Int) {
        let tasks = todayTasks()
        guard index < tasks.count else { return }
        tasks[index].isCompleted = true
        try? modelContext?.save()
    }

    func parseAndExecute(_ text: String) {
        if text.contains("[ACTION:LIST_TASKS]") { return }
        if let match = text.range(of: #"title="([^"]+)""#, options: .regularExpression) {
            let title = String(text[match])
                .replacingOccurrences(of: "title=\"", with: "")
                .replacingOccurrences(of: "\"", with: "")
            addTask(title: title)
        }
        if let match = text.range(of: #"index=(\d+)"#, options: .regularExpression) {
            let idx = Int(String(text[match]).replacingOccurrences(of: "index=", with: "")) ?? 1
            completeTask(at: idx - 1)
        }
    }
}
```

- [ ] **Step 3: 在 DesktopPetApp 配置 ModelContainer 并初始化 TaskManager**

```swift
@main
struct DesktopPetApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    let container = try! ModelContainer(for: PetTask.self)

    var body: some Scene {
        MenuBarExtra("🐱", systemImage: "pawprint.fill") {
            MenuBarView()
                .modelContainer(container)
                .onAppear {
                    TaskManager.shared.configure(with: container.mainContext)
                }
        }
        .menuBarExtraStyle(.window)
    }
}
```

- [ ] **Step 4: 构建确认无错误 ⌘+B**

- [ ] **Step 5: Commit**

```bash
git add .
git commit -m "feat: SwiftData PetTask model and TaskManager CRUD"
```

---

## Task 9: ClaudeService — AI 对话接入

**Files:**
- Create: `DesktopPet/Services/ClaudeService.swift`
- Create: `DesktopPet/Services/LocalFallbackService.swift`
- Modify: `DesktopPet/Chat/ChatViewModel.swift`

- [ ] **Step 1: 创建 ClaudeService.swift**

```swift
import Foundation

struct ClaudeService {
    private let apiKey: String
    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!

    init(apiKey: String) {
        self.apiKey = apiKey
    }

    func chat(userMessage: String, taskContext: String) async throws -> String {
        let systemPrompt = """
        你是一只住在用户桌面上的可爱宠物，性格活泼、关心主人。
        你能帮助管理待办任务。当用户想添加/查询/完成任务时，
        在回复中包含 JSON 标记：
        添加任务：[ACTION:ADD_TASK title="任务名" dueDate="2026-03-28 15:00"]
        查询任务：[ACTION:LIST_TASKS]
        完成任务：[ACTION:COMPLETE_TASK index=1]
        当前任务列表：\(taskContext)
        """

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": "claude-sonnet-4-6",
            "max_tokens": 512,
            "system": systemPrompt,
            "messages": [["role": "user", "content": userMessage]]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, _) = try await URLSession.shared.data(for: request)
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let content = (json?["content"] as? [[String: Any]])?.first?["text"] as? String
        return content ?? "喵呜，我没听清楚~"
    }
}
```

- [ ] **Step 2: 创建 LocalFallbackService.swift（离线降级）**

```swift
struct LocalFallbackService {
    static func parse(_ input: String) -> String {
        let lower = input.lowercased()
        if lower.contains("加") && lower.contains("任务") {
            return "[ACTION:ADD_TASK title=\"\(input)\"]"
        } else if lower.contains("查") || lower.contains("今天") || lower.contains("任务") {
            return "[ACTION:LIST_TASKS]"
        } else if lower.contains("完成") {
            return "[ACTION:COMPLETE_TASK index=1]"
        }
        return "喵呜，我现在没网，只能帮你管理任务哦~"
    }
}
```

- [ ] **Step 3: 更新 ChatViewModel 接入 Claude**

  替换 `send()` 中的假回复部分：

```swift
func send() async {
    guard !inputText.isEmpty else { return }
    let userText = inputText
    messages.append((isUser: true, text: userText))
    inputText = ""
    isTyping = true

    do {
        let apiKey = UserDefaults.standard.string(forKey: "claude_api_key") ?? ""
        let taskContext = await TaskManager.shared.todaySummary()
        let service = ClaudeService(apiKey: apiKey)
        let reply = try await service.chat(userMessage: userText, taskContext: taskContext)
        await TaskManager.shared.parseAndExecute(reply)
        let displayReply = reply.replacingOccurrences(of: #"\[ACTION:[^\]]+\]"#, with: "", options: .regularExpression)
        messages.append((isUser: false, text: displayReply.trimmingCharacters(in: .whitespacesAndNewlines)))
    } catch {
        let fallback = LocalFallbackService.parse(userText)
        messages.append((isUser: false, text: "（离线模式）\(fallback)"))
    }
    isTyping = false
}
```

- [ ] **Step 4: 在菜单栏面板中添加 API Key 输入入口**（Task 12 完善，此处先留空）

- [ ] **Step 5: 运行并输入 API Key 测试对话**

- [ ] **Step 6: Commit**

```bash
git add .
git commit -m "feat: Claude API integration with offline fallback"
```

---

## Task 10: 任务提醒 + 系统通知兜底

**Files:**
- Modify: `DesktopPet/Pet/PetScene.swift`
- Modify: `DesktopPet/AppDelegate.swift`

- [ ] **Step 1: 申请系统通知权限（兜底机制）**

  在 `AppDelegate.applicationDidFinishLaunching` 中添加：

```swift
import UserNotifications

UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
```

- [ ] **Step 2: 封装发送本地通知的方法**

```swift
static func sendLocalNotification(title: String) {
    let content = UNMutableNotificationContent()
    content.title = "🐱 任务到期啦！"
    content.body = title
    content.sound = .default
    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
    let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
    UNUserNotificationCenter.current().add(request)
}
```

- [ ] **Step 3: 在 TaskManager 中启动 Timer 检查到期任务**

  在 `TaskManager` 添加：

```swift
func startReminderTimer(onDue: @escaping (PetTask) -> Void) {
    Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
        guard let self else { return }
        let now = Date()
        self.todayTasks().forEach { task in
            if let due = task.dueDate, due <= now {
                task.isCompleted = true  // 防止重复提醒
                try? self.modelContext?.save()
                onDue(task)
                // 系统通知兜底（应用后台/睡眠时触发）
                AppDelegate.sendLocalNotification(title: task.title)
            }
        }
    }
}
```

- [ ] **Step 4: 在 PetScene 添加提醒动画**

```swift
func playReminderAnimation(taskTitle: String) {
    brain.transition(to: .alerting)
    let center = CGPoint(x: frame.midX, y: frame.midY)
    let rush = SKAction.move(to: center, duration: 0.4)
    rush.timingMode = .easeIn
    let alert = PetAnimator.alertAction()
    petSprite.run(SKAction.sequence([rush, alert])) { [weak self] in
        self?.brain.transition(to: .roaming)
    }
    NotificationCenter.default.post(name: .taskDue, object: nil, userInfo: ["title": taskTitle])
}
```

- [ ] **Step 5: 在 AppDelegate 启动提醒 Timer**

```swift
TaskManager.shared.startReminderTimer { task in
    DispatchQueue.main.async {
        NotificationCenter.default.post(name: .taskDue, object: nil, userInfo: ["title": task.title])
    }
}
```

- [ ] **Step 6: 手动测试：添加1分钟后到期任务，验证宠物冲到屏幕中间 + 系统通知双触发**

- [ ] **Step 7: Commit**

```bash
git add .
git commit -m "feat: task reminder with pet animation + UNUserNotification fallback"
```

---

## Task 11: AvatarEngine — 自定义形象切换

**Files:**
- Create: `DesktopPet/Avatar/AvatarEngine.swift`
- Create: `DesktopPet/Avatar/AvatarStore.swift`

- [ ] **Step 1: 创建 PetTask.swift**

```swift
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
```

- [ ] **Step 2: 创建 TaskManager.swift**

```swift
import SwiftData
import Foundation

@MainActor
class TaskManager {
    static let shared = TaskManager()
    private var modelContext: ModelContext?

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
        let descriptor = FetchDescriptor<PetTask>(
            predicate: #Predicate { !$0.isCompleted },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return (try? ctx.fetch(descriptor)) ?? []
    }

    func todaySummary() -> String {
        let tasks = todayTasks()
        if tasks.isEmpty { return "暂无待办任务" }
        return tasks.enumerated().map { "\($0.offset + 1). \($0.element.title)" }.joined(separator: "\n")
    }

    func completeTask(at index: Int) {
        let tasks = todayTasks()
        guard index < tasks.count else { return }
        tasks[index].isCompleted = true
        try? modelContext?.save()
    }

    // 解析 Claude 返回的 ACTION 并执行
    func parseAndExecute(_ text: String) {
        if text.contains("[ACTION:LIST_TASKS]") { return } // 只读
        if let match = text.range(of: #"title="([^"]+)""#, options: .regularExpression) {
            let title = String(text[match]).replacingOccurrences(of: "title=\"", with: "").replacingOccurrences(of: "\"", with: "")
            addTask(title: title)
        }
        if let match = text.range(of: #"index=(\d+)"#, options: .regularExpression) {
            let idx = Int(String(text[match]).replacingOccurrences(of: "index=", with: "")) ?? 1
            completeTask(at: idx - 1)
        }
    }

    // Timer 检查到期任务
    func startReminderTimer(onDue: @escaping (PetTask) -> Void) {
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            guard let self else { return }
            let now = Date()
            self.todayTasks().forEach { task in
                if let due = task.dueDate, due <= now {
                    onDue(task)
                }
            }
        }
    }
}
```

- [ ] **Step 3: 在 DesktopPetApp 中配置 ModelContainer**

```swift
var body: some Scene {
    MenuBarExtra("🐱", systemImage: "pawprint.fill") {
        MenuBarView()
            .modelContainer(for: PetTask.self)
    }
    .menuBarExtraStyle(.window)
}
```

- [ ] **Step 4: 构建确认无错误，⌘+B**

- [ ] **Step 5: Commit**

```bash
git add .
git commit -m "feat: SwiftData task model and TaskManager CRUD"
```

---

## Task 10: 任务提醒 — 宠物冲到屏幕中间

**Files:**
- Modify: `DesktopPet/Pet/PetScene.swift`
- Modify: `DesktopPet/AppDelegate.swift`

- [ ] **Step 1: 在 PetScene 添加提醒动画方法**

```swift
func playReminderAnimation(taskTitle: String) {
    brain.transition(to: .alerting)
    // 冲到屏幕中间
    let center = CGPoint(x: frame.midX, y: frame.midY)
    let rush = SKAction.move(to: center, duration: 0.4)
    rush.timingMode = .easeIn
    let alert = PetAnimator.alertAction()
    petSprite.run(SKAction.sequence([rush, alert])) { [weak self] in
        self?.brain.transition(to: .roaming)
    }
    // 显示提醒气泡（通知 ChatViewModel）
    NotificationCenter.default.post(
        name: .taskDue,
        object: nil,
        userInfo: ["title": taskTitle]
    )
}

extension Notification.Name {
    static let taskDue = Notification.Name("taskDue")
}
```

- [ ] **Step 2: 在 AppDelegate 启动提醒 Timer**

```swift
TaskManager.shared.startReminderTimer { task in
    DispatchQueue.main.async {
        // 通知 PetScene 播放提醒动画
        NotificationCenter.default.post(
            name: .taskDue,
            object: nil,
            userInfo: ["title": task.title]
        )
        task.isCompleted = true // 防止重复提醒
    }
}
```

- [ ] **Step 3: 运行并手动添加一个1分钟后到期的任务，验证宠物冲到中间提醒**

- [ ] **Step 4: Commit**

```bash
git add .
git commit -m "feat: reminder animation, pet rushes to center on task due"
```

---

## Task 11: AvatarEngine — 自定义形象切换

**Files:**
- Create: `DesktopPet/Avatar/AvatarEngine.swift`
- Create: `DesktopPet/Avatar/AvatarStore.swift`

- [ ] **Step 1: 创建 AvatarStore.swift**

```swift
import Foundation

struct Avatar: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String
    var imagePath: String  // 相对于 App Support 目录
}

class AvatarStore: ObservableObject {
    static let shared = AvatarStore()
    @Published var avatars: [Avatar] = []
    @Published var currentAvatarId: UUID?

    private let key = "saved_avatars"
    private let supportDir: URL

    init() {
        supportDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DesktopPet/Avatars")
        try? FileManager.default.createDirectory(at: supportDir, withIntermediateDirectories: true)
        load()
        // 内置3套默认形象
        if avatars.isEmpty { addBuiltins() }
    }

    private func addBuiltins() {
        avatars = [
            Avatar(name: "白猫", imagePath: "builtin:cat_default"),
            Avatar(name: "小熊", imagePath: "builtin:bear_default"),
            Avatar(name: "马卡龙少女", imagePath: "builtin:girl_default")
        ]
        currentAvatarId = avatars.first?.id
        save()
    }

    func addCustom(name: String, imageData: Data) {
        let filename = "\(UUID().uuidString).png"
        let url = supportDir.appendingPathComponent(filename)
        try? imageData.write(to: url)
        avatars.append(Avatar(name: name, imagePath: filename))
        save()
    }

    private func save() {
        let data = try? JSONEncoder().encode(avatars)
        UserDefaults.standard.set(data, forKey: key)
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode([Avatar].self, from: data) else { return }
        avatars = saved
        currentAvatarId = UserDefaults.standard.string(forKey: "current_avatar_id")
            .flatMap { UUID(uuidString: $0) }
    }
}
```

- [ ] **Step 2: 创建 AvatarEngine.swift**

```swift
import SpriteKit
import AppKit

struct AvatarEngine {
    static func texture(for avatar: Avatar) -> SKTexture {
        if avatar.imagePath.hasPrefix("builtin:") {
            let name = avatar.imagePath.replacingOccurrences(of: "builtin:", with: "")
            return SKTexture(imageNamed: name)
        }
        let supportDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DesktopPet/Avatars")
        let url = supportDir.appendingPathComponent(avatar.imagePath)
        if let image = NSImage(contentsOf: url) {
            return SKTexture(image: image)
        }
        return SKTexture(imageNamed: "cat_default")
    }

    static func apply(avatar: Avatar, to sprite: SKSpriteNode) {
        sprite.texture = texture(for: avatar)
    }
}
```

- [ ] **Step 3: 在 PetScene 监听形象切换通知**

```swift
NotificationCenter.default.addObserver(forName: .avatarChanged, object: nil, queue: .main) { [weak self] _ in
    guard let self, let id = AvatarStore.shared.currentAvatarId,
          let avatar = AvatarStore.shared.avatars.first(where: { $0.id == id }) else { return }
    AvatarEngine.apply(avatar: avatar, to: self.petSprite)
}

extension Notification.Name {
    static let avatarChanged = Notification.Name("avatarChanged")
}
```

- [ ] **Step 4: Commit**

```bash
git add .
git commit -m "feat: avatar switching system with builtin and custom PNG support"
```

---

## Task 12: 菜单栏面板

**Files:**
- Create: `DesktopPet/MenuBar/MenuBarView.swift`

- [ ] **Step 1: 创建 MenuBarView.swift**

```swift
import SwiftUI
import SwiftData

struct MenuBarView: View {
    @Query(filter: #Predicate<PetTask> { !$0.isCompleted },
           sort: \.createdAt) var tasks: [PetTask]
    @ObservedObject var avatarStore = AvatarStore.shared
    @Environment(\.modelContext) var context
    @State private var newTask = ""
    @State private var apiKey = UserDefaults.standard.string(forKey: "claude_api_key") ?? ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("🐱 我的待办").font(.headline)

            // 任务列表
            ForEach(tasks) { task in
                HStack {
                    Button { complete(task) } label: {
                        Image(systemName: "circle")
                    }.buttonStyle(.plain)
                    Text(task.title).lineLimit(1)
                    Spacer()
                    if let due = task.dueDate {
                        Text(due, style: .time).font(.caption).foregroundColor(.secondary)
                    }
                }
            }

            // 快速添加任务
            HStack {
                TextField("添加任务...", text: $newTask)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { addTask() }
                Button("+") { addTask() }
            }

            Divider()

            // 切换形象
            Text("形象").font(.caption).foregroundColor(.secondary)
            ScrollView(.horizontal) {
                HStack {
                    ForEach(avatarStore.avatars) { avatar in
                        Button(avatar.name) {
                            avatarStore.currentAvatarId = avatar.id
                            NotificationCenter.default.post(name: .avatarChanged, object: nil)
                        }
                        .buttonStyle(.bordered)
                        .tint(avatarStore.currentAvatarId == avatar.id ? .blue : .gray)
                    }
                }
            }

            Divider()

            // API Key 设置
            SecureField("Claude API Key", text: $apiKey)
                .textFieldStyle(.roundedBorder)
                .onChange(of: apiKey) { _, v in
                    UserDefaults.standard.set(v, forKey: "claude_api_key")
                }

            Divider()

            // 显示/隐藏宠物
            Button("显示 / 隐藏宠物") {
                PetWindowController.shared.toggle()
            }

            // 退出
            Button("退出 DesktopPet") { NSApp.terminate(nil) }
                .foregroundColor(.red)
        }
        .padding()
        .frame(width: 280)
    }

    private func addTask() {
        guard !newTask.isEmpty else { return }
        context.insert(PetTask(title: newTask))
        try? context.save()
        newTask = ""
    }

    private func complete(_ task: PetTask) {
        task.isCompleted = true
        try? context.save()
    }
}
```

- [ ] **Step 2: 运行确认菜单栏面板显示任务列表、可添加任务、可切换形象、可设置 API Key**

- [ ] **Step 3: Commit**

```bash
git add .
git commit -m "feat: menu bar panel with tasks, avatar switcher, API key settings"
```

---

## Task 13: 性能优化 + 打包

**Files:**
- Modify: `DesktopPet/Window/PetWindowController.swift`
- Modify: `DesktopPet/DesktopPetApp.swift`（配置 Release scheme）

- [ ] **Step 1: 应用失焦时降低帧率**

  在 `AppDelegate` 中监听应用激活状态：

```swift
NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.didDeactivateApplicationNotification,
    object: nil, queue: .main) { _ in
    (PetWindowController.shared.skView)?.preferredFramesPerSecond = 10
}
NSWorkspace.shared.notificationCenter.addObserver(
    forName: NSWorkspace.didActivateApplicationNotification,
    object: nil, queue: .main) { _ in
    (PetWindowController.shared.skView)?.preferredFramesPerSecond = 30
}
```

- [ ] **Step 2: 设置 Release 配置**

  Xcode → Product → Scheme → Edit Scheme → Run → Build Configuration → Release

- [ ] **Step 3: 打包 .dmg**

  Xcode → Product → Archive → Distribute App → Direct Distribution → Export

- [ ] **Step 4: 最终运行验证清单**

  - [ ] 宠物在桌面自由游荡
  - [ ] 鼠标静止3秒后宠物跑过来
  - [ ] 点击宠物弹出对话气泡
  - [ ] ⌥+Space 唤出对话
  - [ ] 添加任务并到期提醒
  - [ ] 切换形象生效
  - [ ] 菜单栏显示任务列表
  - [ ] 后台时 CPU < 2%

- [ ] **Step 5: 最终 Commit**

```bash
git add .
git commit -m "feat: v1.0 complete - desktop pet with tasks, chat, avatar switching"
```
