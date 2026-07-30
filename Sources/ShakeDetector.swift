import CoreMotion
import Foundation

/// 가속도 임계값 + 히스테리시스로 흔들 때마다 트리거.
/// 한 번 크게 흔들면 왕복마다 "착착" 울려서 실제 마라카스처럼 동작한다.
final class ShakeDetector: ObservableObject {
    @Published var shakeCount = 0
    @Published var roll: Double = 0
    @Published var pitch: Double = 0

    /// intensity: 0.0 ~ 1.0
    var onShake: ((Float) -> Void)?

    private let motionManager = CMMotionManager()
    private var lastTrigger = Date.distantPast
    private var lastAxis = -1
    private var lastSign = 0

    private let triggerThreshold = 0.3    // g — 지배 축 기준
    private let cooldown = 0.04           // seconds

    func start() {
        guard motionManager.isDeviceMotionAvailable else { return }
        motionManager.deviceMotionUpdateInterval = 1.0 / 100.0
        motionManager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let m = motion else { return }
            self.roll = m.attitude.roll
            self.pitch = m.attitude.pitch

            // 진짜 쉐이커처럼: 흔드는 방향이 바뀔 때마다(부호 반전) 트리거.
            // 연속으로 흔들어도 왕복마다 확실히 울린다.
            let comps = [m.userAcceleration.x, m.userAcceleration.y, m.userAcceleration.z]
            var axis = 0
            for i in 1..<3 where abs(comps[i]) > abs(comps[axis]) { axis = i }
            let v = comps[axis]
            guard abs(v) > self.triggerThreshold else { return }

            let sign = v > 0 ? 1 : -1
            let now = Date()
            guard now.timeIntervalSince(self.lastTrigger) > self.cooldown else { return }

            if axis != self.lastAxis || sign != self.lastSign {
                self.lastAxis = axis
                self.lastSign = sign
                self.lastTrigger = now
                self.fire(intensity: Float(min(1.0, 0.25 + (abs(v) - self.triggerThreshold) / 1.5)))
            }
        }
    }

    func stop() {
        motionManager.stopDeviceMotionUpdates()
    }

    func fire(intensity: Float) {
        shakeCount += 1
        onShake?(intensity)
    }
}
