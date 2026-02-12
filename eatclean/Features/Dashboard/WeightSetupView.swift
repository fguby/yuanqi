import SwiftUI

struct WeightSetupView: View {
    enum Unit: String {
        case kg
        case lbs

        var title: String { rawValue }
        var range: ClosedRange<Double> {
            switch self {
            case .kg: return 30...180
            case .lbs: return 66...396
            }
        }
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var unit: Unit = .kg
    @State private var weightKg: Double
    @State private var saving = false

    init(initialWeightKg: Double) {
        _weightKg = State(initialValue: max(30, min(180, initialWeightKg)))
    }

    private var displayWeight: Double {
        unit == .kg ? weightKg : weightKg * 2.2046226218
    }

    private var displayWeightBinding: Binding<Double> {
        Binding<Double>(
            get: { displayWeight },
            set: { newValue in
                if unit == .kg {
                    weightKg = max(30, min(180, newValue))
                } else {
                    weightKg = max(30, min(180, newValue / 2.2046226218))
                }
            }
        )
    }

    private var bmi: Double {
        let height = max(120, appState.settings.height)
        let meters = Double(height) / 100.0
        return weightKg / (meters * meters)
    }

    private var bmiStatus: (text: String, color: Color) {
        switch bmi {
        case ..<18.5: return ("偏瘦", Color(hex: 0x2EA8FF))
        case 18.5..<25: return ("正常", Color(hex: 0x22C55E))
        case 25..<30: return ("超重", Color(hex: 0xF59E0B))
        case 30..<35: return ("肥胖", Color(hex: 0xEF4444))
        default: return ("重度肥胖", Color(hex: 0xB91C1C))
        }
    }

    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(
                    colors: [Color(hex: 0xF7FAFF), Color(hex: 0xEEF5FF), Color(hex: 0xF6FAFF)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        header
                        hero
                        unitSwitch
                        bmiCard
                        weightValueBlock
                        weightSliderCard
                        finishButton
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .padding(.bottom, 36)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(Color(hex: 0x2B4468))
                    .frame(width: 38, height: 38)
                    .background(Color.white, in: Circle())
                    .overlay(Circle().stroke(Color(hex: 0xDCE8F8), lineWidth: 1))
            }
            Spacer()
        }
    }

    private var hero: some View {
        VStack(spacing: 14) {
            Image("tizhong")
                .resizable()
                .scaledToFit()
                .frame(height: 196)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 6)
        }
    }

    private var unitSwitch: some View {
        HStack(spacing: 0) {
            unitButton(.kg)
            unitButton(.lbs)
        }
        .padding(4)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color(hex: 0xDBE7F7), lineWidth: 1))
        .frame(width: 220)
    }

    private func unitButton(_ target: Unit) -> some View {
        let selected = unit == target
        return Button {
            withAnimation(.easeOut(duration: 0.18)) {
                unit = target
            }
        } label: {
            ZStack {
                if selected {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x41B7FF), Color(hex: 0x1F7FEF)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                } else {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.clear)
                }

                Text(target.title)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(selected ? .white : Color(hex: 0x556A86))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 62)
        }
    }

    private var bmiCard: some View {
        VStack(spacing: 10) {
            Text("你的身体质量指数(BMI)是")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color(hex: 0x526884))
            Text(String(format: "%.1f", bmi))
                .font(.system(size: 54, weight: .black, design: .rounded))
                .foregroundStyle(Color(hex: 0x2B8DF1))
            HStack(spacing: 6) {
                Text("BMI 评估：")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(Color(hex: 0x526884))
                Text(bmiStatus.text)
                    .font(.system(size: 21, weight: .black))
                    .foregroundStyle(bmiStatus.color)
            }

            BMISpectrumBar(bmi: bmi)
                .frame(height: 56)
                .padding(.top, 2)
        }
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(hex: 0xDCE8F8), lineWidth: 1))
        .shadow(color: Color(hex: 0x5B7FA8).opacity(0.1), radius: 16, x: 0, y: 7)
    }

    private var weightValueBlock: some View {
        Text(String(format: "%.1f %@", displayWeight, unit.title))
            .font(.system(size: 68, weight: .black, design: .rounded))
            .foregroundStyle(Color(hex: 0x2F8EF2))
            .lineLimit(1)
            .minimumScaleFactor(0.55)
    }

    private var weightSliderCard: some View {
        VStack(spacing: 14) {
            WeightRulerView(value: displayWeight, unit: unit)
                .frame(height: 54)

            Slider(value: displayWeightBinding, in: unit.range, step: 0.1)
                .tint(Color(hex: 0x2F9BFF))

            HStack {
                Text("高度：\(appState.settings.height)cm")
                Spacer()
                Text("目标：\(appState.settings.goalType)")
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Color(hex: 0x6A7F99))
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(hex: 0xDCE8F8), lineWidth: 1))
    }

    private var finishButton: some View {
        Button {
            saving = true
            appState.settings.weight = Int(round(weightKg))
            Task {
                await appState.syncSettings()
                saving = false
                dismiss()
            }
        } label: {
            HStack {
                Spacer()
                if saving {
                    ProgressView().tint(.white)
                } else {
                    Text("完成")
                }
                Spacer()
            }
            .font(.system(size: 22, weight: .bold))
            .foregroundStyle(.white)
            .frame(height: 62)
            .background(
                LinearGradient(
                    colors: [Color(hex: 0x45BCFF), Color(hex: 0x1F80EF)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: Capsule()
            )
            .shadow(color: Color(hex: 0x2F8EF2).opacity(0.32), radius: 14, x: 0, y: 8)
        }
        .disabled(saving)
    }
}

private struct BMISpectrumBar: View {
    let bmi: Double

    private var markerXRatio: Double {
        let clipped = min(40, max(14, bmi))
        return (clipped - 14) / (40 - 14)
    }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x2EA8FF),
                                Color(hex: 0x22C55E),
                                Color(hex: 0xF59E0B),
                                Color(hex: 0xEF4444),
                                Color(hex: 0xB91C1C)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 8)
                    .offset(y: 26)

                Circle()
                    .fill(Color.white)
                    .frame(width: 16, height: 16)
                    .overlay(Circle().stroke(Color(hex: 0x2F8EF2), lineWidth: 3))
                    .offset(x: CGFloat(markerXRatio) * max(0, width - 16), y: 22)
            }

            HStack {
                Text("18.5")
                Spacer()
                Text("25.0")
                Spacer()
                Text("30.0")
                Spacer()
                Text("35.0")
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Color(hex: 0x637B97))
            .frame(height: 20)
        }
    }
}

private struct WeightRulerView: View {
    let value: Double
    let unit: WeightSetupView.Unit

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let roundedValue = Int(round(value))
            let minValue = roundedValue - 2
            let maxValue = roundedValue + 2
            let totalTicks = 40
            let majorPerUnit = 10

            ZStack {
                HStack(alignment: .bottom, spacing: width / CGFloat(totalTicks)) {
                    ForEach(0...totalTicks, id: \.self) { index in
                        let isMajor = index % majorPerUnit == 0
                        Capsule()
                            .fill(Color(hex: 0xA9B7CB).opacity(isMajor ? 0.9 : 0.5))
                            .frame(width: 2, height: isMajor ? 20 : 10)
                    }
                }

                VStack(spacing: 6) {
                    Rectangle()
                        .fill(Color(hex: 0x2F9BFF))
                        .frame(width: 3, height: 32)
                    Circle()
                        .fill(Color(hex: 0x2F9BFF))
                        .frame(width: 8, height: 8)
                }
                .position(x: width / 2, y: 16)

                HStack {
                    Text("\(minValue)")
                    Spacer()
                    Text("\(roundedValue)")
                    Spacer()
                    Text("\(maxValue)")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color(hex: 0x7C8FA7))
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
    }
}
