import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
    static let navy      = Color(hex: 0x061A3A)
    static let deepBlue  = Color(hex: 0x0B2D63)
    static let steelBlue = Color(hex: 0x1F5AB0)
    static let skyMetal  = Color(hex: 0x6FA8F0)
    static let iceBlue   = Color(hex: 0xCFE3FF)
}

enum Chrome {
    static let panel = LinearGradient(
        stops: [.init(color: .navy, location: 0),
                .init(color: .steelBlue, location: 0.35),
                .init(color: .skyMetal, location: 0.5),
                .init(color: .steelBlue, location: 0.65),
                .init(color: .navy, location: 1)],
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let text = LinearGradient(
        colors: [.iceBlue, .skyMetal, .steelBlue, .skyMetal, .iceBlue],
        startPoint: .top, endPoint: .bottom)

    static let button = LinearGradient(
        colors: [.skyMetal, .steelBlue, .deepBlue],
        startPoint: .top, endPoint: .bottom)

    static let active = LinearGradient(
        colors: [.iceBlue, .skyMetal, .steelBlue],
        startPoint: .top, endPoint: .bottom)

    static let card = LinearGradient(
        colors: [Color.deepBlue.opacity(0.75), Color.navy.opacity(0.92)],
        startPoint: .top, endPoint: .bottom)
}

struct MetalKnob: View {
    @Binding var value: Double
    var size: CGFloat = 100
    @State private var startValue: Double?

    var body: some View {
        let s = size / 100
        ZStack {
            Circle().trim(from: 0, to: 0.75)
                .rotation(.degrees(135))
                .stroke(Color.navy, style: StrokeStyle(lineWidth: 6 * s, lineCap: .round))
                .frame(width: 92 * s, height: 92 * s)
            Circle().trim(from: 0, to: 0.75 * value)
                .rotation(.degrees(135))
                .stroke(Chrome.text, style: StrokeStyle(lineWidth: 6 * s, lineCap: .round))
                .frame(width: 92 * s, height: 92 * s)
                .shadow(color: Color.skyMetal.opacity(0.6), radius: 4 * s)

            Circle()
                .fill(AngularGradient(
                    colors: [.iceBlue, .steelBlue, .navy, .skyMetal, .iceBlue, .steelBlue, .navy, .skyMetal, .iceBlue],
                    center: .center))
                .frame(width: 70 * s, height: 70 * s)
                .overlay(Circle().stroke(Color.iceBlue.opacity(0.7), lineWidth: 1.5))
                .shadow(color: Color.black.opacity(0.6), radius: 6 * s, y: 4 * s)
            Circle()
                .fill(LinearGradient(colors: [.skyMetal, .deepBlue],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 52 * s, height: 52 * s)
                .overlay(Circle().stroke(Color.navy.opacity(0.8), lineWidth: 1))

            Capsule()
                .fill(Color.iceBlue)
                .frame(width: 4 * s, height: 16 * s)
                .offset(y: -17 * s)
                .rotationEffect(.degrees(-135 + 270 * value))
        }
        .frame(width: size, height: size)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { g in
                    if startValue == nil { startValue = value }
                    value = min(1, max(0, (startValue ?? 0) - Double(g.translation.height) / 160))
                }
                .onEnded { _ in startValue = nil }
        )
    }
}

struct MetalButtonStyle: ButtonStyle {
    var active = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .heavy, design: .rounded))
            .tracking(1.5)
            .foregroundStyle(active ? Color.navy : Color.iceBlue)
            .padding(.horizontal, 16).padding(.vertical, 11)
            .background(Capsule().fill(active ? Chrome.active : Chrome.button))
            .overlay(Capsule().stroke(Color.iceBlue.opacity(0.6), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.5), radius: 4, y: 3)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
    }
}
