import SwiftUI
import CoreMotion
import UIKit

/// Logo oparte na oryginalnym zasobie graficznym z powierzchnią płynu reagującą na ruch urządzenia.
@MainActor
struct LiquidBloodLogo: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var angle: Double = 0
    @State private var wave: Double = 0

    var body: some View {
        let renderAngle = angle
        let renderWave = wave

        return Canvas { [renderAngle, renderWave] context, size in
            // Współrzędne odpowiadają oryginalnym grafikom 1199 × 1312.
            let scale = min(size.width / 1199, size.height / 1312)
            var c = context
            c.translateBy(x: (size.width - 1199 * scale) / 2,
                          y: (size.height - 1312 * scale) / 2)
            c.scaleBy(x: scale, y: scale)
            let rect = CGRect(x: 0, y: 0, width: 1199, height: 1312)
            c.draw(Image("BloodBagEmpty"), in: rect)

            // Płyn jest ograniczony do wnętrza worka, bez uchwytu i obramowania.
            var bag = Path()
            bag.move(to: CGPoint(x: 410, y: 290))
            bag.addLine(to: CGPoint(x: 790, y: 290))
            bag.addQuadCurve(to: CGPoint(x: 891, y: 410), control: CGPoint(x: 891, y: 290))
            bag.addLine(to: CGPoint(x: 891, y: 770))
            bag.addQuadCurve(to: CGPoint(x: 790, y: 899), control: CGPoint(x: 891, y: 899))
            bag.addLine(to: CGPoint(x: 680, y: 899))
            bag.addQuadCurve(to: CGPoint(x: 640, y: 940), control: CGPoint(x: 640, y: 899))
            bag.addLine(to: CGPoint(x: 640, y: 982))
            bag.addQuadCurve(to: CGPoint(x: 629, y: 992), control: CGPoint(x: 640, y: 992))
            bag.addLine(to: CGPoint(x: 565, y: 992))
            bag.addQuadCurve(to: CGPoint(x: 555, y: 982), control: CGPoint(x: 555, y: 992))
            bag.addLine(to: CGPoint(x: 555, y: 940))
            bag.addQuadCurve(to: CGPoint(x: 516, y: 899), control: CGPoint(x: 555, y: 899))
            bag.addLine(to: CGPoint(x: 410, y: 899))
            bag.addQuadCurve(to: CGPoint(x: 302, y: 770), control: CGPoint(x: 302, y: 899))
            bag.addLine(to: CGPoint(x: 302, y: 410))
            bag.addQuadCurve(to: CGPoint(x: 410, y: 290), control: CGPoint(x: 302, y: 290))
            bag.closeSubpath()

            var liquidContext = c
            liquidContext.clip(to: bag)
            // Normalna powierzchni wskazuje kierunek grawitacji w układzie ekranu.
            let nx = sin(renderAngle), ny = cos(renderAngle)
            let tx = ny, ty = -nx
            let cx = 600.0, cy = 620.0
            func waveOffset(_ u: Double) -> Double {
                48 * renderWave * cos(u / 320 * .pi) + 12 * sin(u / 320 * .pi)
            }
            // Szacowanie poziomu na podstawie powierzchni maski: około 80% worka.
            // Próbki są równomierne, dlatego objętość nie rośnie przy obrocie.
            var levels: [Double] = []
            for y in stride(from: 290.0, through: 992.0, by: 22.0) {
                for x in stride(from: 302.0, through: 891.0, by: 22.0) {
                    guard bag.contains(CGPoint(x: x, y: y)) else { continue }
                    let dx = x - cx, dy = y - cy
                    let u = dx * tx + dy * ty
                    levels.append(dx * nx + dy * ny - waveOffset(u))
                }
            }
            levels.sort()
            let level = levels.isEmpty ? -215.0 : levels[Int(Double(levels.count - 1) * 0.20)]
            func point(_ u: Double, _ v: Double) -> CGPoint {
                CGPoint(x: cx + tx * u + nx * v, y: cy + ty * u + ny * v)
            }
            var liquid = Path()
            for i in 0...160 {
                let u = -1100.0 + Double(i) * 2200 / 160
                let p = point(u, level + waveOffset(u))
                if i == 0 { liquid.move(to: p) } else { liquid.addLine(to: p) }
            }
            liquid.addLine(to: point(1100, 1300))
            liquid.addLine(to: point(-1100, 1300))
            liquid.closeSubpath()
            liquidContext.fill(liquid, with: .linearGradient(
                Gradient(colors: [Color(red: 0.83, green: 0, blue: 0), Color(red: 0.73, green: 0, blue: 0)]),
                startPoint: CGPoint(x: 600, y: 350), endPoint: CGPoint(x: 600, y: 1000)))

            // Biała kropla i podziałka pozostają nieruchome.
            var drop = Path()
            drop.move(to: CGPoint(x: 594, y: 493))
            drop.addCurve(to: CGPoint(x: 700, y: 699), control1: CGPoint(x: 640, y: 565), control2: CGPoint(x: 700, y: 635))
            drop.addCurve(to: CGPoint(x: 594, y: 812), control1: CGPoint(x: 700, y: 768), control2: CGPoint(x: 652, y: 812))
            drop.addCurve(to: CGPoint(x: 486, y: 699), control1: CGPoint(x: 535, y: 812), control2: CGPoint(x: 486, y: 768))
            drop.addCurve(to: CGPoint(x: 594, y: 493), control1: CGPoint(x: 486, y: 635), control2: CGPoint(x: 548, y: 565))
            drop.closeSubpath()
            c.fill(drop, with: .color(.white))
            for y in [505.0, 603.0, 705.0] {
                var mark = Path()
                mark.move(to: CGPoint(x: 768, y: y))
                mark.addLine(to: CGPoint(x: 854, y: y))
                c.stroke(mark, with: .color(.white), style: StrokeStyle(lineWidth: 32, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
        .task(id: reduceMotion || scenePhase != .active) {
            angle = 0
            wave = 0
            guard !reduceMotion, scenePhase == .active else { return }
            await trackMotion()
        }
    }

    private func trackMotion() async {
        let motion = CMMotionManager()
        guard motion.isDeviceMotionAvailable else { return }
        motion.deviceMotionUpdateInterval = 1.0 / 60.0
        motion.startDeviceMotionUpdates()
        defer { motion.stopDeviceMotionUpdates() }
        var velocity = 0.0
        var waveVelocity = 0.0
        var lastTime = ProcessInfo.processInfo.systemUptime
        var previousGravityX: Double?
        while !Task.isCancelled {
            if let sample = motion.deviceMotion {
                let now = ProcessInfo.processInfo.systemUptime
                let dt = min(0.025, max(0.001, now - lastTime))
                lastTime = now
                let orientation = UIApplication.shared.connectedScenes
                    .compactMap { $0 as? UIWindowScene }
                    .first { $0.activationState == .foregroundActive }?.interfaceOrientation ?? .portrait
                let gx: Double
                let gy: Double
                let ax: Double
                switch orientation {
                case .landscapeLeft:
                    gx = -sample.gravity.y; gy = -sample.gravity.x; ax = -sample.userAcceleration.y
                case .landscapeRight:
                    gx = sample.gravity.y; gy = sample.gravity.x; ax = sample.userAcceleration.y
                case .portraitUpsideDown:
                    gx = -sample.gravity.x; gy = -sample.gravity.y; ax = -sample.userAcceleration.x
                default:
                    gx = sample.gravity.x; gy = sample.gravity.y; ax = sample.userAcceleration.x
                }
                // Tłumiona sprężyna: opóźnienie, bezwładność i wygasanie kołysania.
                // Płyn gromadzi się po niższej stronie. Układ Canvas ma oś Y w dół,
                // dlatego normalna ma współrzędne (gx, -gy).
                // atan2 zachowuje wszystkie ćwiartki, również przy obrocie o 180°.
                // Przy ekranie poziomym projekcja grawitacji jest zbyt mała,
                // więc zachowujemy ostatni stabilny kierunek.
                if hypot(gx, gy) > 0.12 {
                    let target = atan2(gx, -gy)
                    let delta = atan2(sin(target - angle), cos(target - angle))
                    velocity += (65 * delta - 6.5 * velocity) * dt
                } else {
                    velocity *= exp(-6.5 * dt)
                }
                angle += velocity * dt
                angle = atan2(sin(angle), cos(angle))

                // Zmiana przechylenia i przyspieszenie wzbudzają niezależną falę.
                let gravityRate = previousGravityX.map { (gx - $0) / dt } ?? 0
                previousGravityX = gx
                let excitation = min(1.2, max(-1.2,
                    -1.8 * ax + 0.22 * gravityRate))
                waveVelocity += (95 * (excitation - wave) - 5.5 * waveVelocity) * dt
                wave = min(1.2, max(-1.2, wave + waveVelocity * dt))
            }
            do { try await Task.sleep(for: .milliseconds(16)) }
            catch { break }
        }
    }
}

#Preview {
    LiquidBloodLogo()
        .frame(width: 92, height: 92)
        .padding(40)
}
