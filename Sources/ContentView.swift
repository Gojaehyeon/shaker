import SwiftUI
import UIKit

struct ContentView: View {
    @StateObject private var detector = ShakeDetector()
    @State private var soundEngine = SoundEngine()
    @State private var instrument: Instrument = .egg
    @State private var pulse: CGFloat = 1.0
    @State private var wobble: Double = 0

    private let haptic = UIImpactFeedbackGenerator(style: .medium)

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 24) {
                Text("SHAKE IT!")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(.top, 40)

                Text("\(detector.shakeCount)")
                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.15), value: detector.shakeCount)

                Spacer()

                EggView()
                    .scaleEffect(pulse)
                    .rotationEffect(.degrees(wobble + detector.roll * 20))
                    .shadow(color: .black.opacity(0.35), radius: 18, y: 12)
                    .onTapGesture {
                        detector.fire(intensity: 0.8)
                    }

                Text("흔들거나 탭하세요")
                    .font(.system(.subheadline, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white.opacity(0.55))

                Spacer()

                Picker("악기", selection: $instrument) {
                    ForEach(Instrument.allCases) { inst in
                        Text("\(inst.emoji) \(inst.rawValue)").tag(inst)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
                .colorScheme(.dark)
            }
        }
        .onAppear {
            haptic.prepare()
            detector.onShake = { intensity in
                soundEngine.trigger(instrument, intensity: intensity)
                haptic.impactOccurred(intensity: CGFloat(0.5 + 0.5 * intensity))
                animateHit(intensity: intensity)
            }
            detector.start()
        }
        .onDisappear { detector.stop() }
    }

    private func animateHit(intensity: Float) {
        withAnimation(.spring(response: 0.1, dampingFraction: 0.4)) {
            pulse = 1.0 + 0.15 * CGFloat(intensity)
            wobble = Double.random(in: -14...14)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) {
                pulse = 1.0
                wobble = 0
            }
        }
    }
}
