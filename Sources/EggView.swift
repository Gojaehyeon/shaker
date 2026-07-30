import SwiftUI

/// 나무 에그 쉐이커 일러스트 — Rivera 스타일 제품 디자인을 코드로 그린다.
struct EggView: View {
    var body: some View {
        ZStack {
            // 몸통: 나무 톤 그라데이션
            EggShape()
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color(red: 0.93, green: 0.80, blue: 0.58), location: 0.0),
                            .init(color: Color(red: 0.89, green: 0.74, blue: 0.51), location: 0.45),
                            .init(color: Color(red: 0.85, green: 0.66, blue: 0.45), location: 0.55),
                            .init(color: Color(red: 0.80, green: 0.60, blue: 0.42), location: 1.0),
                        ],
                        startPoint: .top, endPoint: .bottom
                    )
                )

            // 나뭇결 텍스처
            WoodGrain()
                .clipShape(EggShape())

            // 위쪽 하이라이트
            EggShape()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.45), .clear],
                        center: UnitPoint(x: 0.42, y: 0.18),
                        startRadius: 0, endRadius: 150
                    )
                )

            // 아래쪽 음영
            EggShape()
                .fill(
                    LinearGradient(
                        colors: [.clear, Color(red: 0.45, green: 0.28, blue: 0.15).opacity(0.25)],
                        startPoint: UnitPoint(x: 0.5, y: 0.6), endPoint: .bottom
                    )
                )

            // 로고
            VStack(alignment: .trailing, spacing: -14) {
                Text("High Quality")
                    .font(.system(size: 16, weight: .bold))
                    .kerning(0.5)
                    .padding(.trailing, 18)
                Text("Shaker")
                    .font(.custom("SnellRoundhand-Black", size: 62))
                Text("Made in Korea")
                    .font(.system(size: 9, weight: .semibold))
                    .padding(.trailing, 2)
                    .padding(.top, -6)
            }
            .foregroundStyle(Color(red: 0.24, green: 0.14, blue: 0.07))
            .rotationEffect(.degrees(-5))
            .offset(y: 12)

            // 외곽선 살짝
            EggShape()
                .stroke(Color(red: 0.55, green: 0.38, blue: 0.22).opacity(0.35), lineWidth: 1.5)
        }
        .frame(width: 270, height: 350)
    }
}

struct EggShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w / 2, y: 0))
        p.addCurve(to: CGPoint(x: w, y: h * 0.62),
                   control1: CGPoint(x: w * 0.86, y: h * 0.02),
                   control2: CGPoint(x: w, y: h * 0.34))
        p.addCurve(to: CGPoint(x: w / 2, y: h),
                   control1: CGPoint(x: w, y: h * 0.86),
                   control2: CGPoint(x: w * 0.79, y: h))
        p.addCurve(to: CGPoint(x: 0, y: h * 0.62),
                   control1: CGPoint(x: w * 0.21, y: h),
                   control2: CGPoint(x: 0, y: h * 0.86))
        p.addCurve(to: CGPoint(x: w / 2, y: 0),
                   control1: CGPoint(x: 0, y: h * 0.34),
                   control2: CGPoint(x: w * 0.14, y: h * 0.02))
        p.closeSubpath()
        return p
    }
}

/// 시드 고정 의사난수로 나뭇결 줄무늬/반점을 그린다 (리렌더돼도 안 바뀜)
private struct WoodGrain: View {
    var body: some View {
        Canvas { context, size in
            var rng = SeededRandom(state: 20260729)
            let grain = Color(red: 0.55, green: 0.36, blue: 0.20)

            // 세로 결 (짧은 스트로크 다수)
            for _ in 0..<180 {
                let x = rng.next() * size.width
                let y = rng.next() * size.height
                let len = 6 + rng.next() * 26
                let sway = (rng.next() - 0.5) * 6
                var path = Path()
                path.move(to: CGPoint(x: x, y: y))
                path.addQuadCurve(
                    to: CGPoint(x: x + sway, y: y + len),
                    control: CGPoint(x: x + sway * 0.5, y: y + len * 0.5)
                )
                context.stroke(path, with: .color(grain.opacity(0.05 + rng.next() * 0.09)),
                               lineWidth: 0.6 + rng.next() * 0.9)
            }

            // 긴 결 몇 가닥
            for _ in 0..<12 {
                let x = rng.next() * size.width
                let y = rng.next() * size.height * 0.7
                let len = 60 + rng.next() * 120
                let sway = (rng.next() - 0.5) * 18
                var path = Path()
                path.move(to: CGPoint(x: x, y: y))
                path.addQuadCurve(
                    to: CGPoint(x: x + sway, y: y + len),
                    control: CGPoint(x: x - sway, y: y + len * 0.5)
                )
                context.stroke(path, with: .color(grain.opacity(0.06 + rng.next() * 0.06)),
                               lineWidth: 1.0 + rng.next() * 1.2)
            }

            // 미세 반점
            for _ in 0..<140 {
                let x = rng.next() * size.width
                let y = rng.next() * size.height
                let r = 0.5 + rng.next() * 1.1
                context.fill(
                    Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r * (1.5 + rng.next()))),
                    with: .color(grain.opacity(0.05 + rng.next() * 0.10))
                )
            }
        }
    }
}

private struct SeededRandom {
    var state: UInt64
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double(state >> 33) / Double(UInt64(1) << 31)
    }
}
