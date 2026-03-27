import Foundation
import CoreGraphics

enum PetState {
    case roaming
    case approaching
    case idle
    case boring
    case chatting
    case alerting
    case backgrounded
}

class PetBrain {
    private(set) var state: PetState = .roaming
    var onStateChange: ((PetState) -> Void)?

    private var idleSeconds = 0
    private var boringTimer: Timer?
    private(set) var lastMousePosition: CGPoint = .zero

    func startMouseTracking() {
        NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] event in
            self?.onMouseMoved(event.locationInWindow)
        }
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.checkMouseIdle()
        }
    }

    private func onMouseMoved(_ pos: CGPoint) {
        lastMousePosition = pos
        idleSeconds = 0
        if state == .approaching || state == .idle || state == .boring {
            transition(to: .roaming)
        }
    }

    private func checkMouseIdle() {
        guard state == .roaming else { return }
        idleSeconds += 1
        if idleSeconds >= 3 { transition(to: .approaching) }
    }

    func transition(to new: PetState) {
        guard state != new else { return }
        state = new
        onStateChange?(new)
        boringTimer?.invalidate()
        if new == .idle {
            boringTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
                self?.transition(to: .boring)
            }
        }
    }
}
