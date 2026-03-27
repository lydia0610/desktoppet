import Foundation
import AppKit

struct Avatar: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var imagePath: String  // "builtin:cat_default" 或文件名
}

class AvatarStore: ObservableObject {
    static let shared = AvatarStore()
    @Published var avatars: [Avatar] = []
    @Published var currentAvatarId: UUID?

    private let key = "saved_avatars"
    private let currentKey = "current_avatar_id"
    private let supportDir: URL

    init() {
        supportDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DesktopPet/Avatars")
        try? FileManager.default.createDirectory(at: supportDir, withIntermediateDirectories: true)
        load()
        if avatars.isEmpty { addBuiltins() }
    }

    private func addBuiltins() {
        avatars = [
            Avatar(name: "白猫", imagePath: "builtin:cat_default"),
            Avatar(name: "小熊", imagePath: "builtin:bear_default"),
            Avatar(name: "少女", imagePath: "builtin:girl_default")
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

    func select(_ avatar: Avatar) {
        currentAvatarId = avatar.id
        UserDefaults.standard.set(avatar.id.uuidString, forKey: currentKey)
        NotificationCenter.default.post(name: .avatarChanged, object: nil)
    }

    var current: Avatar? {
        guard let id = currentAvatarId else { return avatars.first }
        return avatars.first { $0.id == id }
    }

    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(avatars), forKey: key)
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([Avatar].self, from: data) {
            avatars = saved
        }
        if let str = UserDefaults.standard.string(forKey: currentKey) {
            currentAvatarId = UUID(uuidString: str)
        }
    }

    func imageURL(for avatar: Avatar) -> URL? {
        guard !avatar.imagePath.hasPrefix("builtin:") else { return nil }
        return supportDir.appendingPathComponent(avatar.imagePath)
    }
}
