import AVFoundation

enum Instrument: String, CaseIterable, Identifiable {
    case maracas = "마라카스"
    case egg = "에그 쉐이커"
    case bells = "방울"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .maracas: return "🪇"
        case .egg: return "🥚"
        case .bells: return "🔔"
        }
    }

    var samplePrefix: String {
        switch self {
        case .maracas: return "maracas"
        case .egg: return "egg"
        case .bells: return "bells"
        }
    }
}

/// PhISEM(Physically Informed Stochastic Event Modeling) 기반 쉐이커 합성.
/// 알갱이 하나하나의 충돌을 확률적 그레인으로 뿌리고,
/// 통(몸통)의 울림을 공명 필터로 걸어서 "촤르륵" 하는 질감을 만든다.
final class SoundEngine {

    private struct Band {
        let freq: Float, radius: Float, gain: Float
    }

    private struct ShakeParams {
        let duration: Float      // 기본 길이 (초)
        let systemDecay: Float   // 흔든 에너지가 식는 속도 (샘플당)
        let soundDecay: Float    // 개별 충돌음이 사라지는 속도
        let grainProb: Float     // 샘플당 알갱이 충돌 확률
        let bands: [Band]        // 몸통 공명
    }

    /// 2-pole 공명 필터 (STK 스타일)
    private struct Resonator {
        let c0: Float, c1: Float, gain: Float
        var y1: Float = 0, y2: Float = 0

        init(band: Band, sampleRate: Float) {
            let freq = band.freq * Float.random(in: 0.98...1.02)
            c0 = -2 * band.radius * cosf(2 * .pi * freq / sampleRate)
            c1 = band.radius * band.radius
            gain = band.gain
        }

        mutating func process(_ x: Float) -> Float {
            let y = x - c0 * y1 - c1 * y2
            y2 = y1
            y1 = y
            return (y1 - y2) * gain   // 차분으로 저역 제거
        }
    }

    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayer = 0
    /// [악기: [세기 티어(약/중/강): [변주 버퍼들]]]
    private var buffers: [Instrument: [[AVAudioPCMBuffer]]] = [:]
    private let sampleRate: Float = 44100
    private lazy var format = AVAudioFormat(standardFormatWithSampleRate: Double(sampleRate), channels: 1)!

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default)
        try? session.setActive(true)

        for _ in 0..<8 {
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            players.append(player)
        }

        for instrument in Instrument.allCases {
            let params = Self.params(for: instrument)
            buffers[instrument] = [0.55, 1.0, 1.7].map { energy in
                (0..<3).map { _ in renderShake(params, energy: Float(energy)) }
            }
        }

        try? engine.start()
        players.forEach { $0.play() }
    }

    func trigger(_ instrument: Instrument, intensity: Float) {
        let tier = intensity < 0.45 ? 0 : (intensity < 0.75 ? 1 : 2)
        guard let buffer = buffers[instrument]?[tier].randomElement() else { return }
        let player = players[nextPlayer]
        nextPlayer = (nextPlayer + 1) % players.count
        player.volume = 0.4 + 0.6 * min(1, max(0, intensity))
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
    }

    private static func params(for instrument: Instrument) -> ShakeParams {
        switch instrument {
        case .maracas:
            // 박 속의 콩알들 + 3.2kHz 부근 통 울림
            return ShakeParams(
                duration: 0.22, systemDecay: 0.9996, soundDecay: 0.974,
                grainProb: 0.012,
                bands: [Band(freq: 3200, radius: 0.96, gain: 1.0)]
            )
        case .egg:
            // 방울처럼 여러 공명 밴드를 겹치되, 울림을 짧고 탁하게 —
            // 작은 구슬 수백 개가 한꺼번에 쏠리는 "촤악" 질감
            return ShakeParams(
                duration: 0.18, systemDecay: 0.9991, soundDecay: 0.968,
                grainProb: 0.12,
                bands: [
                    Band(freq: 3900, radius: 0.94, gain: 0.5),
                    Band(freq: 5300, radius: 0.95, gain: 1.0),
                    Band(freq: 6800, radius: 0.94, gain: 0.8),
                    Band(freq: 8600, radius: 0.92, gain: 0.5),
                    Band(freq: 10500, radius: 0.90, gain: 0.3),
                ]
            )
        case .bells:
            // 슬레이벨: 금속 공명 여러 개가 길게 울림
            return ShakeParams(
                duration: 0.5, systemDecay: 0.9997, soundDecay: 0.985,
                grainProb: 0.016,
                bands: [
                    Band(freq: 2500, radius: 0.98, gain: 0.5),
                    Band(freq: 5300, radius: 0.98, gain: 0.3),
                    Band(freq: 6500, radius: 0.98, gain: 0.6),
                    Band(freq: 8300, radius: 0.98, gain: 0.5),
                    Band(freq: 9800, radius: 0.98, gain: 0.3),
                ]
            )
        }
    }

    private func renderShake(_ p: ShakeParams, energy: Float) -> AVAudioPCMBuffer {
        // 세게 흔들수록 알갱이가 조금 더 오래 구른다
        let frames = Int(sampleRate * p.duration * (0.8 + 0.25 * energy))
        var resonators = p.bands.map { Resonator(band: $0, sampleRate: sampleRate) }

        var shakeEnergy = energy
        var sndLevel = energy * 0.3   // 첫 충돌은 즉시 (어택 지연 방지)
        var samples = [Float](repeating: 0, count: frames)

        for i in 0..<frames {
            shakeEnergy *= p.systemDecay
            if Float.random(in: 0..<1) < p.grainProb {
                sndLevel += shakeEnergy * Float.random(in: 0.4...1.0)
            }
            let excitation = sndLevel * Float.random(in: -1...1)
            sndLevel *= p.soundDecay
            var out: Float = 0
            for j in resonators.indices {
                out += resonators[j].process(excitation)
            }
            samples[i] = out
        }

        // 끝부분 클릭 방지 페이드아웃
        let fade = min(400, frames)
        for k in 0..<fade {
            samples[frames - fade + k] *= Float(fade - k) / Float(fade)
        }

        // 피크 정규화 (크기는 재생 시 볼륨으로 조절)
        let peak = samples.map(abs).max() ?? 1
        let scale: Float = peak > 0 ? 0.85 / peak : 0

        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames))!
        buffer.frameLength = AVAudioFrameCount(frames)
        let data = buffer.floatChannelData![0]
        for i in 0..<frames {
            data[i] = samples[i] * scale
        }
        return buffer
    }
}
