import SwiftUI

struct HydrationCenterView: View {
    enum ActivePanel {
        case cup
        case goal
        case records
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var activePanel: ActivePanel?

    private var dateText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy-MM-dd"
        return "今日\(f.string(from: Date()))"
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color(hex: 0xF2F2FC).ignoresSafeArea()

            HydrationBottomWave(progress: CGFloat(appState.waterProgress))
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 6)

                Spacer(minLength: 44)

                VStack(spacing: 10) {
                    Text("\(appState.waterIntakeMl)ml")
                        .font(.system(size: 76, weight: .black, design: .rounded))
                        .foregroundStyle(Color(hex: 0x2B2E35))
                        .minimumScaleFactor(0.6)
                    Text("喝水目标：\(appState.waterGoalMl)ml")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x2F3340))
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                        appState.addWater()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .stroke(Color(hex: 0xD9D9FF), lineWidth: 12)
                            .frame(width: 168, height: 168)
                        Circle()
                            .fill(Color.white.opacity(0.9))
                            .frame(width: 138, height: 138)
                        VStack(spacing: 6) {
                            Image(systemName: "drop.circle")
                                .font(.system(size: 34, weight: .medium))
                                .foregroundStyle(Color(hex: 0x5D81EE))
                            Text("+\(appState.waterCupMl)ml")
                                .font(.system(size: 22, weight: .black, design: .rounded))
                                .foregroundStyle(Color(hex: 0x4D79E5))
                        }
                    }
                }

                Spacer(minLength: 34)

                HStack(spacing: 18) {
                    actionButton(icon: "arrow.counterclockwise", title: "撤销") {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            appState.undoLastWater()
                        }
                    }
                    actionButton(icon: "cup.and.saucer", title: "水杯容量") {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                            activePanel = .cup
                        }
                    }
                    actionButton(icon: "flag", title: "我的目标") {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                            activePanel = .goal
                        }
                    }
                    actionButton(icon: "list.bullet.rectangle", title: "查看记录") {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) {
                            activePanel = .records
                        }
                    }
                }
                .padding(.horizontal, 16)

                Text("建议饮水：\(appState.waterRecommendedRangeText)")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.white.opacity(0.88))
                    .padding(.top, 22)
                    .padding(.bottom, 24)
            }

            if let panel = activePanel {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.2)) {
                            activePanel = nil
                        }
                    }

                VStack(spacing: 0) {
                    Spacer()
                    VStack(spacing: 0) {
                        Capsule()
                            .fill(Color(hex: 0xD5D5D5))
                            .frame(width: 62, height: 7)
                            .padding(.top, 10)
                            .padding(.bottom, 12)

                        panelContent(panel)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(maxHeight: panelHeight(panel))
                    .background(Color(hex: 0xF9FAFD))
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .padding(.horizontal, 10)
                    .padding(.bottom, 10)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
        .animation(.easeOut(duration: 0.2), value: activePanel != nil)
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "arrow.left")
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(Color(hex: 0x5D7FE4))
                    .frame(width: 40, height: 40)
            }

            Spacer()

            HStack(spacing: 6) {
                Text(dateText)
                Image(systemName: "chevron.down")
                    .font(.system(size: 14, weight: .bold))
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Color(hex: 0x2E3140))
            .padding(.horizontal, 16)
            .frame(height: 42)
            .background(Color.white.opacity(0.92), in: Capsule())

            Spacer()

            Button {
                appState.errorMessage = "提醒功能开发中"
            } label: {
                Image(systemName: "bell")
                    .font(.system(size: 24, weight: .regular))
                    .foregroundStyle(Color(hex: 0x2D3241))
                    .frame(width: 40, height: 40)
            }
        }
    }

    private func actionButton(icon: String, title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 9) {
                Image(systemName: icon)
                    .font(.system(size: 28, weight: .medium))
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private func panelContent(_ panel: ActivePanel) -> some View {
        switch panel {
        case .cup:
            WaterCupSelectorSheet {
                withAnimation(.easeOut(duration: 0.2)) { activePanel = nil }
            }
            .environmentObject(appState)
        case .goal:
            WaterGoalSelectorSheet {
                withAnimation(.easeOut(duration: 0.2)) { activePanel = nil }
            }
            .environmentObject(appState)
        case .records:
            WaterRecordsSheet {
                withAnimation(.easeOut(duration: 0.2)) { activePanel = nil }
            }
            .environmentObject(appState)
        }
    }

    private func panelHeight(_ panel: ActivePanel) -> CGFloat {
        switch panel {
        case .cup:
            return 348
        case .goal:
            return 346
        case .records:
            return appState.waterLogs.isEmpty ? 290 : 392
        }
    }
}

private struct HydrationBottomWave: View {
    let progress: CGFloat
    @State private var phase: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let clamped = max(0, min(1, progress))
            let levelHeight = geo.size.height * (0.16 + clamped * 0.44)
            let width = geo.size.width

            VStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    HStack(spacing: 0) {
                        HydrationWaveShape()
                            .fill(Color(hex: 0xA9A6FF).opacity(0.94))
                            .frame(width: width, height: 28)
                        HydrationWaveShape()
                            .fill(Color(hex: 0xA9A6FF).opacity(0.94))
                            .frame(width: width, height: 28)
                    }
                    .offset(x: -phase * width)

                    HStack(spacing: 0) {
                        HydrationWaveShape()
                            .fill(Color(hex: 0x9693F5).opacity(0.98))
                            .frame(width: width, height: 24)
                        HydrationWaveShape()
                            .fill(Color(hex: 0x9693F5).opacity(0.98))
                            .frame(width: width, height: 24)
                    }
                    .offset(x: -(1 - phase) * width * 0.72)
                    .offset(y: 3)
                }
                .frame(height: 30)

                Rectangle()
                    .fill(Color(hex: 0x8E8CF0).opacity(0.96))
            }
            .frame(height: levelHeight)
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .onAppear {
            phase = 0
            withAnimation(.linear(duration: 3.6).repeatForever(autoreverses: false)) {
                phase = 1
            }
        }
    }
}

private struct HydrationWaveShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: rect.height * 0.55))
        p.addCurve(
            to: CGPoint(x: rect.width * 0.5, y: rect.height * 0.82),
            control1: CGPoint(x: rect.width * 0.2, y: rect.height * 0.9),
            control2: CGPoint(x: rect.width * 0.35, y: rect.height * 0.65)
        )
        p.addCurve(
            to: CGPoint(x: rect.width, y: rect.height * 0.55),
            control1: CGPoint(x: rect.width * 0.65, y: rect.height * 0.95),
            control2: CGPoint(x: rect.width * 0.82, y: rect.height * 0.22)
        )
        p.addLine(to: CGPoint(x: rect.width, y: rect.height))
        p.addLine(to: CGPoint(x: 0, y: rect.height))
        p.closeSubpath()
        return p
    }
}

private struct WaterCupSelectorSheet: View {
    @EnvironmentObject private var appState: AppState
    let onClose: () -> Void

    @State private var selected = 200
    @State private var custom = ""

    private let options = [200, 400, 600, 800]

    var body: some View {
        VStack(spacing: 14) {
            Text("选择水杯容量")
                .font(.system(size: 18, weight: .bold))
                .padding(.top, 2)

            HStack(spacing: 10) {
                ForEach(options, id: \.self) { ml in
                    Button {
                        selected = ml
                    } label: {
                        VStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.95), Color(hex: 0xEDEFF8)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(width: 52, height: 70)
                                .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color(hex: 0xD6DDF0), lineWidth: 1))
                            Text("\(ml)ml")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .foregroundStyle(selected == ml ? Color(hex: 0x457EEF) : Color(hex: 0x7A8193))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selected == ml ? Color(hex: 0xEEF3FF) : Color.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected == ml ? Color(hex: 0x5C88ED) : Color.clear, lineWidth: 1.2))
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }

            HStack(spacing: 10) {
                TextField("输入其他容量", text: $custom)
                    .keyboardType(.numberPad)
                    .font(.system(size: 18, weight: .semibold))
                    .multilineTextAlignment(.center)
                Text("ml")
                    .font(.system(size: 18, weight: .bold))
            }
            .frame(height: 54)
            .background(Color(hex: 0xF5F7FE), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0xD7E0F3), lineWidth: 1))

            Button("确定") {
                if let customVal = Int(custom), customVal > 0 {
                    appState.updateWaterCup(ml: customVal)
                } else {
                    appState.updateWaterCup(ml: selected)
                }
                onClose()
            }
            .font(.system(size: 22, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(Color(hex: 0x4F79EA), in: Capsule())
            .padding(.top, 4)
            .padding(.bottom, 14)
        }
        .padding(.horizontal, 20)
        .onAppear { selected = appState.waterCupMl }
    }
}

private struct WaterGoalSelectorSheet: View {
    @EnvironmentObject private var appState: AppState
    let onClose: () -> Void

    @State private var selectedGoal: Int = 2100

    private let values = Array(stride(from: 1200, through: 4000, by: 100))

    var body: some View {
        VStack(spacing: 14) {
            Text("每日目标")
                .font(.system(size: 20, weight: .bold))
                .padding(.top, 8)

            Picker("每日目标", selection: $selectedGoal) {
                ForEach(values, id: \.self) { val in
                    Text("\(val)")
                        .tag(val)
                }
            }
            .pickerStyle(WheelPickerStyle())
            .frame(height: 180)

            HStack(spacing: 14) {
                Button("取消") { onClose() }
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x7A8190))
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)

                Button("确定") {
                    appState.updateWaterGoal(ml: selectedGoal)
                    onClose()
                }
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(Color(hex: 0x4F79EA), in: Capsule())
            }
            .padding(.horizontal, 8)
        }
        .padding(.horizontal, 20)
        .onAppear { selectedGoal = appState.waterGoalMl }
    }
}

private struct WaterRecordsSheet: View {
    @EnvironmentObject private var appState: AppState
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text("当日喝水记录")
                .font(.system(size: 20, weight: .bold))
                .padding(.top, 8)

            if appState.waterLogs.isEmpty {
                Text("暂无记录")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color(hex: 0x8690A3))
                    .padding(.top, 30)
                Spacer()
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 10) {
                        ForEach(appState.waterLogs) { log in
                            HStack {
                                Image(systemName: "drop")
                                    .font(.system(size: 24, weight: .medium))
                                    .foregroundStyle(Color(hex: 0x7F95D6))
                                    .frame(width: 34)
                                Text(log.createdAt, style: .time)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color(hex: 0x2E3240))
                                Spacer()
                                Text("\(log.amountMl)ml")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color(hex: 0x2E3240))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Color(hex: 0xF5F7FE), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(.horizontal, 6)
                }
                .frame(maxHeight: 232)
            }

            Button("收起") { onClose() }
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Color(hex: 0x4F79EA), in: Capsule())
                .padding(.top, 4)
        }
        .padding(.horizontal, 20)
    }
}
