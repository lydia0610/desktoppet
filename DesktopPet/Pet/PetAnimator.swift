import SpriteKit

struct PetAnimator {

    // 待机：呼吸缩放
    static func idleAction() -> SKAction {
        let out = SKAction.scale(to: 0.95, duration: 0.8)
        let in_ = SKAction.scale(to: 1.0,  duration: 0.8)
        return SKAction.repeatForever(SKAction.sequence([out, in_]))
    }

    // 落地果冻感
    static func landAction() -> SKAction {
        return SKAction.sequence([
            SKAction.scaleX(to: 1.3,  y: 0.7,  duration: 0.08),
            SKAction.scaleX(to: 0.9,  y: 1.1,  duration: 0.08),
            SKAction.scaleX(to: 1.0,  y: 1.0,  duration: 0.10)
        ])
    }

    // 提醒蹦跳
    static func alertAction() -> SKAction {
        let jump  = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 22,  duration: 0.15),
            SKAction.moveBy(x: 0, y: -22, duration: 0.15)
        ])
        let shake = SKAction.sequence([
            SKAction.moveBy(x: -8, y: 0, duration: 0.05),
            SKAction.moveBy(x: 16, y: 0, duration: 0.05),
            SKAction.moveBy(x: -8, y: 0, duration: 0.05)
        ])
        return SKAction.repeat(SKAction.sequence([jump, shake]), count: 3)
    }

    // 转向翻转
    static func flipAction(facingRight: Bool) -> SKAction {
        return SKAction.scaleX(to: facingRight ? 1.0 : -1.0, duration: 0.1)
    }

    // 无聊摇头
    static func boringAction() -> SKAction {
        let tiltLeft  = SKAction.rotate(toAngle:  0.15, duration: 0.3)
        let tiltRight = SKAction.rotate(toAngle: -0.15, duration: 0.3)
        let center    = SKAction.rotate(toAngle:  0.0,  duration: 0.3)
        return SKAction.repeatForever(SKAction.sequence([tiltLeft, tiltRight, center]))
    }
}
