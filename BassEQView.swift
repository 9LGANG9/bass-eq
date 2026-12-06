import SwiftUI
import UniformTypeIdentifiers

struct VerticalBand: View {
    let label: String
    @Binding var value: Double          // -12...+12 dB
    private let h: CGFloat = 150

    var body: some View {
        let thumbY = CGFloat((12 - value) / 24) * h
        let fillH = max(2, abs(thumbY - h / 2))
        let fillTop = min(thumbY, h / 2)

        VStack(spacing: 6) {
            Text(String(format: "%+.0f", value))
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(Color.iceBlue)

            ZStack(alignment: .top) {
                Capsule().fill(Color.navy).frame(width: 6, height: h)
                Rectangle().fill(Color.iceBlue.opacity(0.5)).frame(width: 14, height: 1).offset(y: h / 2)
                Capsule().fill(Chrome.text).frame(width: 6, height: fillH).offset(y: fillTop)
                Circle()
                    .fill(Chrome.button)
                    .overlay(Circle().stroke(Color.iceBlue, lineWidth: 1.5))
                    .frame(width: 22, height: 22)
                    .shadow(color: Color.black.opacity(0.5), radius: 3, y: 2)
                    .offset(y: thumbY - 11)
            }
            .frame(width: 30, height: h)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        let y = min(max(g.location.y, 0), h)
                        value = (12 - Double(y / h) * 24).rounded()
                    }
            )

            Text(label)
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(Chrome.text)
        }
        .frame(maxWidth: .infinity)
    }
}

struct BassEQView: View {
    @StateObject private var eng = BassEQEngine()
    @State private var showImporter = false

    var body: some View {
        ZStack {
            Chrome.panel.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    presetRow
                    bassCard
                    bandsCard
                    playerCard
                    Text("Made by SG")
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .italic()
                        .tracking(3)
                        .foregroundStyle(Chrome.text)
                        .shadow(color: Color.black.opacity(0.7), radius: 2, y: 2)
                        .padding(.vertical, 10)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
        }
        .fileImporter(isPresented: $showImporter, allowedContentTypes: [.audio]) { result in
            if case .success(let url) = result { eng.load(url: url) }
        }
    }

    private var header: some View {
        VStack(spacing: 2) {
            Text("BASS EQ")
                .font(.system(size: 38, weight: .black, design: .rounded))
                .tracking(6)
                .foregroundStyle(Chrome.text)
                .shadow(color: Color.black.opacity(0.6), radius: 3, y: 2)
            Text("ECUALIZADOR DE BAJOS FUERTES")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .tracking(3)
                .foregroundStyle(Color.iceBlue.opacity(0.85))
        }
        .padding(.top, 10)
    }

    private var presetRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(EQPreset.allCases) { p in
                    Button {
                        eng.apply(p)
                    } label: {
                        Text(p.rawValue.uppercased())
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .tracking(1.5)
                            .foregroundStyle(eng.preset == p ? Color.navy : Color.iceBlue)
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            .background(Capsule().fill(eng.preset == p ? Chrome.active : Chrome.button))
                            .overlay(Capsule().stroke(Color.iceBlue.opacity(0.6), lineWidth: 1))
                    }
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func knobColumn(_ title: String, _ value: Binding<Double>, _ display: String) -> some View {
        VStack(spacing: 8) {
            MetalKnob(value: value, size: 130)
            Text(title)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .tracking(5)
                .foregroundStyle(Chrome.text)
            Text(display)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.iceBlue)
        }
        .frame(maxWidth: .infinity)
    }

    private var bassCard: some View {
        HStack(spacing: 10) {
            knobColumn("BASS", $eng.bass, "+\(Int((eng.bass * 18).rounded())) dB")
            knobColumn("SUB", $eng.sub, "+\(Int((eng.sub * 12).rounded())) dB")
        }
        .padding(.vertical, 18).padding(.horizontal, 10)
        .background(RoundedRectangle(cornerRadius: 28).fill(Chrome.card))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.iceBlue.opacity(0.35), lineWidth: 1))
        .opacity(eng.eqEnabled ? 1 : 0.5)
    }

    private var bandsCard: some View {
        VStack(spacing: 12) {
            Text("ECUALIZADOR  ·  Hz")
                .font(.system(size: 12, weight: .heavy, design: .rounded))
                .tracking(3)
                .foregroundStyle(Chrome.text)
            HStack(spacing: 0) {
                ForEach(0..<10, id: \.self) { i in
                    VerticalBand(label: BassEQEngine.labels[i], value: $eng.bands[i])
                }
            }
        }
        .padding(.vertical, 16).padding(.horizontal, 4)
        .background(RoundedRectangle(cornerRadius: 28).fill(Chrome.card))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.iceBlue.opacity(0.35), lineWidth: 1))
        .opacity(eng.eqEnabled ? 1 : 0.5)
    }

    private var playerCard: some View {
        VStack(spacing: 12) {
            Text(eng.fileName)
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color.iceBlue)
                .lineLimit(1)

            HStack(spacing: 10) {
                Button("CARGAR") { showImporter = true }
                    .buttonStyle(MetalButtonStyle())
                Button(eng.isPlaying ? "PAUSA" : "PLAY") { eng.toggle() }
                    .buttonStyle(MetalButtonStyle())
                Button(eng.eqEnabled ? "EQ ON" : "EQ OFF") { eng.eqEnabled.toggle() }
                    .buttonStyle(MetalButtonStyle(active: eng.eqEnabled))
            }

            HStack(spacing: 10) {
                Image(systemName: "speaker.wave.2.fill")
                    .foregroundStyle(Color.iceBlue)
                Slider(value: $eng.volume, in: 0...1)
                    .tint(Color.skyMetal)
            }
            .padding(.horizontal, 6)

            if let err = eng.errorMessage {
                Text(err).font(.caption).foregroundStyle(Color.iceBlue)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 24).fill(Color.navy.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.iceBlue.opacity(0.3), lineWidth: 1))
    }
}

#Preview { BassEQView() }
