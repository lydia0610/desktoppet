import AppKit
import SpriteKit
import SwiftUI

class PetWindowController {
    static let shared = PetWindowController()
    private var window: PetWindow?
    private(set) var skView: SKView?
    private(set) var petScene: PetScene?
    private var chatVM = ChatViewModel()

    func show() {
        guard window == nil else { return }
        let win = PetWindow()
        let screen = NSScreen.main!.frame

        // SpriteKit 层（宠物动画）
        let sv = SKView(frame: screen)
        sv.allowsTransparency = true
        sv.backgroundColor = .clear
        sv.preferredFramesPerSecond = 30
        let scene = PetScene(size: screen.size)
        scene.backgroundColor = .clear
        scene.scaleMode = .resizeFill
        scene.chatVM = chatVM
        sv.presentScene(scene)
        win.contentView = sv
        skView = sv
        petScene = scene

        // SwiftUI 气泡层（叠在 SpriteKit 上方）
        let chatOverlay = NSHostingView(rootView:
            ChatBubbleOverlay(vm: chatVM)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        )
        chatOverlay.frame = screen
        chatOverlay.wantsLayer = true
        chatOverlay.layer?.backgroundColor = .clear
        sv.addSubview(chatOverlay)

        win.makeKeyAndOrderFront(nil)
        window = win

        // 监听宠物点击 / 快捷键
        NotificationCenter.default.addObserver(forName: .petTapped, object: nil, queue: .main) { [weak self] _ in
            self?.chatVM.toggle()
        }
    }

    func hide() {
        window?.orderOut(nil)
        window = nil
        skView = nil
        petScene = nil
    }

    func toggle() {
        if window != nil { hide() } else { show() }
    }

    func setFrameRate(_ fps: Int) {
        skView?.preferredFramesPerSecond = fps
    }
}

// MARK: - Notification Names
extension Notification.Name {
    static let petTapped = Notification.Name("petTapped")
    static let taskDue   = Notification.Name("taskDue")
    static let avatarChanged = Notification.Name("avatarChanged")
}
