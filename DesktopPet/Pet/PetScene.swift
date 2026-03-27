import SpriteKit

class PetScene: SKScene {
    var petSprite: SKSpriteNode!
    var chatVM: ChatViewModel?
    let brain = PetBrain()
    private let petSize = CGSize(width: 80, height: 80)
    private var lastRoamTime: TimeInterval = 0
    private var isMoving = false

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        setupPet()
        brain.startMouseTracking()
        brain.onStateChange = { [weak self] state in
            self?.handleStateChange(state)
        }
        // 每 0.1 秒驱动行为
        let tick = SKAction.repeatForever(SKAction.sequence([
            SKAction.wait(forDuration: 0.1),
            SKAction.run { [weak self] in self?.tick() }
        ]))
        run(tick)
    }

    // MARK: - Setup

    private func setupPet() {
        let texture = AvatarEngine.currentTexture()
        petSprite = SKSpriteNode(texture: texture, size: petSize)
        petSprite.position = CGPoint(x: frame.midX, y: frame.midY)
        addChild(petSprite)
        petSprite.run(PetAnimator.idleAction(), withKey: "idle")

        // 监听形象切换
        NotificationCenter.default.addObserver(forName: .avatarChanged, object: nil, queue: .main) { [weak self] _ in
            self?.petSprite.texture = AvatarEngine.currentTexture()
        }
    }

    // MARK: - 每帧行为

    private func tick() {
        switch brain.state {
        case .roaming:
            handleRoaming()
        case .approaching:
            guard !isMoving else { return }
            // 转换屏幕坐标到 scene 坐标
            let mouse = brain.lastMousePosition
            let target = CGPoint(x: mouse.x, y: mouse.y)
            moveToward(target) { [weak self] in
                self?.brain.transition(to: .idle)
            }
        case .idle:
            if petSprite.action(forKey: "idle") == nil && !isMoving {
                petSprite.run(PetAnimator.idleAction(), withKey: "idle")
            }
        case .boring:
            if petSprite.action(forKey: "boring") == nil {
                petSprite.run(PetAnimator.boringAction(), withKey: "boring")
            }
        default:
            break
        }
    }

    // MARK: - 游荡

    private func handleRoaming() {
        guard !isMoving else { return }
        let now = CACurrentMediaTime()
        guard now - lastRoamTime > 3.0 else { return }
        lastRoamTime = now
        let x = CGFloat.random(in: 80...(frame.width  - 80))
        let y = CGFloat.random(in: 80...(frame.height - 80))
        moveToward(CGPoint(x: x, y: y))
    }

    // MARK: - 移动

    private func moveToward(_ target: CGPoint, completion: (() -> Void)? = nil) {
        isMoving = true
        let dx = target.x - petSprite.position.x
        let facingRight = dx > 0
        petSprite.removeAction(forKey: "idle")
        petSprite.removeAction(forKey: "boring")
        let dist = hypot(target.x - petSprite.position.x, target.y - petSprite.position.y)
        let duration = max(0.5, Double(dist) / 150.0)
        let flip = PetAnimator.flipAction(facingRight: facingRight)
        let move = SKAction.move(to: target, duration: duration)
        let land = PetAnimator.landAction()
        petSprite.run(SKAction.sequence([flip, move, land]), withKey: "move") { [weak self] in
            self?.isMoving = false
            completion?()
        }
    }

    // MARK: - 状态变化回调

    private func handleStateChange(_ state: PetState) {
        switch state {
        case .roaming:
            petSprite.removeAction(forKey: "boring")
        case .chatting:
            petSprite.removeAction(forKey: "idle")
            petSprite.removeAction(forKey: "boring")
        default:
            break
        }
    }

    // MARK: - 提醒动画

    func playReminderAnimation(taskTitle: String) {
        brain.transition(to: .alerting)
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let rush = SKAction.move(to: center, duration: 0.4)
        rush.timingMode = .easeIn
        let alert = PetAnimator.alertAction()
        petSprite.removeAllActions()
        petSprite.run(SKAction.sequence([rush, alert])) { [weak self] in
            self?.brain.transition(to: .roaming)
            self?.petSprite.run(PetAnimator.idleAction(), withKey: "idle")
        }
        NotificationCenter.default.post(name: .taskDue, object: nil, userInfo: ["title": taskTitle])
    }

    // MARK: - 点击检测

    func petContains(windowPoint: CGPoint) -> Bool {
        guard let view = view else { return false }
        let scene = convertPoint(fromView: view.convert(windowPoint, from: nil))
        return petSprite.contains(scene)
    }

    override func mouseDown(with event: NSEvent) {
        let point = event.locationInWindow
        if petContains(windowPoint: point) {
            brain.transition(to: .chatting)
            NotificationCenter.default.post(name: .petTapped, object: nil)
        }
    }
}
