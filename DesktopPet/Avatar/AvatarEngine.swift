import SpriteKit
import AppKit

struct AvatarEngine {
    static func currentTexture() -> SKTexture {
        guard let avatar = AvatarStore.shared.current else {
            return SKTexture(imageNamed: "cat_default")
        }
        return texture(for: avatar)
    }

    static func texture(for avatar: Avatar) -> SKTexture {
        if avatar.imagePath.hasPrefix("builtin:") {
            let name = avatar.imagePath.replacingOccurrences(of: "builtin:", with: "")
            return SKTexture(imageNamed: name)
        }
        if let url = AvatarStore.shared.imageURL(for: avatar),
           let image = NSImage(contentsOf: url) {
            return SKTexture(image: image)
        }
        return SKTexture(imageNamed: "cat_default")
    }
}
