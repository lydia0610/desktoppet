import AppKit
import UserNotifications

class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 隐藏 Dock 图标，纯菜单栏应用
        NSApp.setActivationPolicy(.accessory)

        // 启动宠物窗口
        PetWindowController.shared.show()

        // 申请通知权限
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }

        // 注册全局快捷键 ⌥+Space
        registerGlobalHotkey()

        // 监听应用失焦/聚焦，调整帧率
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didDeactivateApplicationNotification,
            object: nil, queue: .main) { _ in
            PetWindowController.shared.setFrameRate(10)
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil, queue: .main) { _ in
            PetWindowController.shared.setFrameRate(30)
        }

        // 启动任务提醒 Timer
        TaskManager.shared.startReminderTimer { task in
            DispatchQueue.main.async {
                PetWindowController.shared.petScene?.playReminderAnimation(taskTitle: task.title)
                AppDelegate.sendLocalNotification(title: task.title)
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    // MARK: - 全局快捷键

    private func registerGlobalHotkey() {
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
            // ⌥ + Space
            if event.modifierFlags.contains(.option) && event.keyCode == 49 {
                NotificationCenter.default.post(name: .petTapped, object: nil)
            }
        }
    }

    // MARK: - 系统通知（后台/睡眠兜底）

    static func sendLocalNotification(title: String) {
        let content = UNMutableNotificationContent()
        content.title = "🐱 任务到期啦！"
        content.body = title
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
