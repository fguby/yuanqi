import SwiftUI

struct HeightGuideView: View {
    enum HeightUnit: String {
        case cm
        case ft

        var title: String { rawValue }
    }

    @Environment(\.dismiss) private var dismiss

    let progress: Double
    let onConfirm: (Int) -> Void

    @State private var unit: HeightUnit = .cm
    @State private var heightCm: Double

    private let range: ClosedRange<Double> = 120...230

    init(initialHeightCm: Int, progress: Double = 0.6, onConfirm: @escaping (Int) -> Void) {
        self.progress = max(0, min(1, progress))
        self.onConfirm = onConfirm
        _heightCm = State(initialValue: max(120, min(230, Double(initialHeightCm))))
    }

    private var normalizedHeight: Double {
        (heightCm - range.lowerBound) / (range.upperBound - range.lowerBound)
    }

    private var heightTitle: String {
        switch unit {
        case .cm:
            return "\(Int(round(heightCm))) cm"
        case .ft:
            return feetInchesText(fromCm: heightCm)
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                Color(hex: 0xF7FAFF)
                    .ignoresSafeArea()

                VStack(spacing: 14) {
                    topBar

                    Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(
                            LinearGradient(
                                colors: [Color(hex: 0x31C651), Color(hex: 0x1F82EF)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .padding(.top, 6)

                    Text("你的身高是多少?")
                        .font(.system(size: 50, weight: .black))
                        .foregroundStyle(Color(hex: 0x101A3A))

                    unitSwitch

                    heightScene
                        .frame(height: 498)

                    continueButton
                        .padding(.bottom, 10)
                }
                .padding(.horizontal, 16)
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(Color(hex: 0x34C759))
                    .frame(width: 44, height: 44)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(hex: 0xDDE8F7))
                    Capsule()
                        .fill(Color(hex: 0x33C65B))
                        .frame(width: max(18, geo.size.width * progress))
                }
            }
            .frame(height: 12)
        }
        .padding(.top, 6)
    }

    private var unitSwitch: some View {
        HStack(spacing: 0) {
            unitButton(.cm)
            unitButton(.ft)
        }
        .padding(4)
        .background(Color(hex: 0xE8ECF2), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .frame(width: 260, height: 72)
    }

    private func unitButton(_ target: HeightUnit) -> some View {
        let selected = unit == target
        return Button {
            withAnimation(.easeOut(duration: 0.18)) {
                unit = target
            }
        } label: {
            Text(target.title)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(selected ? .white : Color(hex: 0x20314F))
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(selected ? Color(hex: 0x34C759) : Color.clear)
                )
        }
    }

    private var heightScene: some View {
        GeometryReader { geo in
            let markerY = markerY(in: geo.size.height)
            let avatarLift = CGFloat(normalizedHeight) * 110

            ZStack(alignment: .topLeading) {
                // Dynamic indicator line + value
                Path { path in
                    path.move(to: CGPoint(x: 28, y: markerY))
                    path.addLine(to: CGPoint(x: geo.size.width - 82, y: markerY))
                }
                .stroke(Color(hex: 0x2C8FF6), style: StrokeStyle(lineWidth: 3, lineCap: .round))

                Text(heightTitle)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Color(hex: 0x101A3A))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.9), in: Capsule())
                    .position(x: 98, y: markerY - 22)

                // Avatar
                VStack {
                    Spacer(minLength: 0)
                    Image("dahuzi_shengao")
                        .resizable()
                        .scaledToFit()
                        .frame(width: min(geo.size.width * 0.66, 320))
                        .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 6)
                        .offset(y: 42 - avatarLift)
                        .animation(.interactiveSpring(response: 0.32, dampingFraction: 0.86), value: heightCm)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(.leading, 14)

                // Right ruler
                ruler(in: geo.size)

                // Drag zone on ruler
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: 92)
                    .frame(maxHeight: .infinity)
                    .position(x: geo.size.width - 46, y: geo.size.height / 2)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { gesture in
                                updateHeight(from: gesture.location.y, totalHeight: geo.size.height)
                            }
                    )
            }
        }
    }

    private func ruler(in size: CGSize) -> some View {
        let majorValues = stride(from: Int(range.lowerBound), through: Int(range.upperBound), by: 10).reversed()

        return ZStack(alignment: .topTrailing) {
            ForEach(Array(majorValues), id: \.self) { value in
                let y = yForValue(Double(value), totalHeight: size.height)
                Group {
                    Text("\(value)")
                        .font(.system(size: 22, weight: .regular, design: .rounded))
                        .foregroundStyle(Color(hex: 0x8A94A8))
                        .position(x: size.width - 82, y: y)

                    Path { p in
                        p.move(to: CGPoint(x: size.width - 64, y: y))
                        p.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    .stroke(Color(hex: 0x9CA6BA), lineWidth: 1.5)
                }
            }

            ForEach(0..<111, id: \.self) { offset in
                let cmValue = range.upperBound - Double(offset)
                let y = yForValue(cmValue, totalHeight: size.height)
                let isMajor = offset % 10 == 0
                let tickWidth: CGFloat = isMajor ? 34 : (offset % 5 == 0 ? 22 : 13)

                Path { p in
                    p.move(to: CGPoint(x: size.width - tickWidth, y: y))
                    p.addLine(to: CGPoint(x: size.width, y: y))
                }
                .stroke(Color(hex: 0xA5AFC3).opacity(isMajor ? 0.8 : 0.45), lineWidth: isMajor ? 1.2 : 1)
            }
        }
    }

    private var continueButton: some View {
        Button {
            onConfirm(Int(round(heightCm)))
            dismiss()
        } label: {
            Text("继续")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 74)
                .background(
                    LinearGradient(
                        colors: [Color(hex: 0x3AD760), Color(hex: 0x26BC44)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Capsule()
                )
                .shadow(color: Color(hex: 0x2FCA53).opacity(0.28), radius: 14, x: 0, y: 8)
        }
    }

    private func markerY(in totalHeight: CGFloat) -> CGFloat {
        yForValue(heightCm, totalHeight: totalHeight)
    }

    private func yForValue(_ cm: Double, totalHeight: CGFloat) -> CGFloat {
        let top: CGFloat = 16
        let bottom: CGFloat = 22
        let clamped = max(range.lowerBound, min(range.upperBound, cm))
        let ratio = (clamped - range.lowerBound) / (range.upperBound - range.lowerBound)
        let usable = max(1, totalHeight - top - bottom)
        return totalHeight - bottom - CGFloat(ratio) * usable
    }

    private func updateHeight(from y: CGFloat, totalHeight: CGFloat) {
        let top: CGFloat = 16
        let bottom: CGFloat = 22
        let usable = max(1, totalHeight - top - bottom)
        let raw = Double((totalHeight - bottom - y) / usable)
        let ratio = max(0, min(1, raw))
        heightCm = (range.lowerBound + ratio * (range.upperBound - range.lowerBound)).rounded()
    }

    private func feetInchesText(fromCm cm: Double) -> String {
        let totalInches = cm / 2.54
        let feet = Int(totalInches / 12)
        let inches = Int(round(totalInches.truncatingRemainder(dividingBy: 12)))
        return "\(feet)ft \(inches)in"
    }
}
