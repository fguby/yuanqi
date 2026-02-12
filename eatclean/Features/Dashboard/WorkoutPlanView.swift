import SwiftUI
import UIKit
import Foundation

struct WorkoutPlanView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @State private var selectedID: String = ""
    @State private var customMinutes: [String: Int] = [:]
    @State private var didLoadCustomMinutes = false
    @State private var pulseRecord = false

    private var isDark: Bool { colorScheme == .dark }
    private let customMinutesStoreKey = "workout_option_minutes"

    private var pageBg: LinearGradient {
        LinearGradient(
            colors: isDark
                ? [Color(hex: 0x0C1626), Color(hex: 0x101E33), Color(hex: 0x0A1628)]
                : [Color(hex: 0xECF4FF), Color(hex: 0xEAF1FB), Color(hex: 0xF6FAFF)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var options: [WorkoutOption] {
        [
            .init(id: "run", name: "慢跑", icon: "figure.run", defaultMinutes: 35, met: 7.0, color: Color(hex: 0x5AC8FA), desc: "提升心肺，燃脂效率高"),
            .init(id: "walk", name: "快走", icon: "figure.walk", defaultMinutes: 40, met: 4.3, color: Color(hex: 0x34C759), desc: "低强度有氧，入门友好"),
            .init(id: "cycling", name: "骑行", icon: "bicycle", defaultMinutes: 45, met: 8.0, color: Color(hex: 0x3B82F6), desc: "耐力提升，关节压力小"),
            .init(id: "strength", name: "力量训练", icon: "dumbbell.fill", defaultMinutes: 50, met: 6.0, color: Color(hex: 0xA78BFA), desc: "增肌塑形，提高基础代谢"),
            .init(id: "hiit", name: "HIIT", icon: "bolt.heart.fill", defaultMinutes: 25, met: 10.0, color: Color(hex: 0xFF8A3D), desc: "短时高效，后燃效应明显"),
            .init(id: "yoga", name: "瑜伽", icon: "figure.cooldown", defaultMinutes: 40, met: 3.0, color: Color(hex: 0x14B8A6), desc: "改善柔韧，缓解压力"),
            .init(id: "rope", name: "跳绳", icon: "sportscourt.fill", defaultMinutes: 20, met: 11.0, color: Color(hex: 0xF97316), desc: "高密度燃脂，节奏感强"),
            .init(id: "swim", name: "游泳", icon: "figure.pool.swim", defaultMinutes: 45, met: 8.3, color: Color(hex: 0x0EA5E9), desc: "全身参与，消耗稳定"),
            .init(id: "basketball", name: "篮球", icon: "figure.basketball", defaultMinutes: 50, met: 8.8, color: Color(hex: 0xF59E0B), desc: "趣味性强，爆发与耐力结合"),
            .init(id: "dance", name: "舞蹈有氧", icon: "music.note", defaultMinutes: 30, met: 5.6, color: Color(hex: 0xEC4899), desc: "节奏驱动，轻松坚持")
        ]
    }

    private var selectedOption: WorkoutOption {
        options.first(where: { $0.id == selectedID }) ?? options[0]
    }

    private var selectedMinutes: Int {
        customMinutes[selectedID] ?? selectedOption.defaultMinutes
    }

    private var currentWeightKg: Double {
        appState.todayWeightKg
    }

    private var estimatedKcal: Int {
        let kcal = selectedOption.met * currentWeightKg * Double(selectedMinutes) / 60.0
        return max(1, Int(round(kcal)))
    }

    private var selectedTrendHeights: [CGFloat] {
        let kcalBase = Double(estimatedKcal)
        let metFactor = max(0.5, min(1.4, selectedOption.met / 7.0))
        let minuteFactor = max(0.55, min(1.5, Double(selectedMinutes) / 45.0))
        let curve: [Double] = [0.34, 0.48, 0.65, 0.75, 0.7, 0.56]
        return curve.enumerated().map { index, seed in
            let wave = 1 + (Double(index) * 0.04 * (metFactor - 1))
            let raw = kcalBase * seed * metFactor * minuteFactor * wave / 14.0
            let clamped = max(12, min(64, raw))
            return CGFloat(clamped)
        }
    }

    var body: some View {
        ZStack {
            pageBg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    topBar
                    healthKitNotice
                    selectedPreviewCard
                    sectionTitle
                    optionGrid
                    todayWorkoutList
                    Color.clear.frame(height: 108)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
            }
        }
        .safeAreaInset(edge: .bottom) {
            bottomActions
        }
        .onAppear {
            selectedID = options[0].id
            loadCustomMinutesIfNeeded()
            if let latest = appState.latestTodayWorkout,
               let match = options.first(where: { $0.name == latest.name }) {
                selectedID = match.id
                customMinutes[match.id] = latest.minutes
            }
            pushPreviewToHome()
        }
        .onChange(of: selectedID) { _ in
            pushPreviewToHome()
        }
        .onChange(of: selectedMinutes) { _ in
            pushPreviewToHome()
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(isDark ? Color(hex: 0xD8E9FF) : Color(hex: 0x1B3A62))
                    .frame(width: 38, height: 38)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(isDark ? Color.white.opacity(0.06) : Color.white.opacity(0.85))
                    )
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("锻炼计划")
                    .font(.system(size: 24, weight: .black))
                    .foregroundStyle(isDark ? Color.white : Color(hex: 0x132F52))
                Text("按体重动态估算热量消耗")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isDark ? Color(hex: 0x8FA8C4) : Color(hex: 0x5D7FA9))
            }
            Spacer()
        }
    }

    private var healthKitNotice: some View {
        HStack(spacing: 10) {
            Image(systemName: "heart.text.square.fill")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(Color(hex: 0x36B0FF))
            VStack(alignment: .leading, spacing: 2) {
                Text("HealthKit 同步即将上线")
                    .font(.system(size: 14, weight: .bold))
                Text("锻炼、体重与喝水数据后续将自动同步")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(isDark ? Color(hex: 0x93AFCE) : Color(hex: 0x6384AB))
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isDark ? Color(hex: 0x14263E) : Color(hex: 0xEAF4FF))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(hex: 0x7EC2FF).opacity(isDark ? 0.5 : 0.38), lineWidth: 1)
        )
    }

    private var selectedPreviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("已选方案")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(isDark ? Color(hex: 0xA7C4E8) : Color(hex: 0x4D739F))
                Spacer()
                Text("体重 \(String(format: "%.1f", currentWeightKg))kg")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(isDark ? Color(hex: 0x86B8FF) : Color(hex: 0x3E73D9))
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(
                        Capsule()
                            .fill(isDark ? Color(hex: 0x1A2E47) : Color(hex: 0xE9F2FF))
                    )
            }

            HStack(spacing: 14) {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [selectedOption.color.opacity(0.95), selectedOption.color.opacity(0.68)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: selectedOption.icon)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                    )
                    .shadow(color: selectedOption.color.opacity(0.35), radius: 8, x: 0, y: 4)

                VStack(alignment: .leading, spacing: 3) {
                    Text(selectedOption.name)
                        .font(.system(size: 24, weight: .black))
                        .foregroundStyle(isDark ? Color.white : Color(hex: 0x17385F))
                    Text(selectedOption.desc)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isDark ? Color(hex: 0x97B0CC) : Color(hex: 0x607FA4))
                }
                Spacer()
            }

            HStack(spacing: 10) {
                infoChip(title: "时长", value: "\(selectedMinutes) 分钟", tint: selectedOption.color)
                infoChip(title: "预估消耗", value: "\(estimatedKcal) kcal", tint: Color(hex: 0x35B3FF))
            }

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    durationAdjustButton("-5") { adjustMinutes(by: -5) }
                    Slider(value: durationSliderBinding, in: 10...120, step: 5)
                        .tint(Color(hex: 0x3AAEFF))
                    durationAdjustButton("+5") { adjustMinutes(by: 5) }
                }
                .frame(height: 32)

                HStack {
                    Text("可分别调整每个运动的时长")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isDark ? Color(hex: 0x8FA9C8) : Color(hex: 0x6484AB))
                    Spacer()
                    Text("kcal = MET × 体重 × 时长 / 60")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(isDark ? Color(hex: 0x80A0C2) : Color(hex: 0x6E8AAF))
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("消耗趋势预览")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(isDark ? Color(hex: 0x9DB7D5) : Color(hex: 0x5F81AB))
                        Spacer()
                        Text("随运动方式与时长变化")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(isDark ? Color(hex: 0x7F9FC0) : Color(hex: 0x7090B4))
                    }

                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(selectedTrendHeights.indices, id: \.self) { index in
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [selectedOption.color.opacity(0.45), selectedOption.color.opacity(0.92)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(maxWidth: .infinity)
                                .frame(height: selectedTrendHeights[index])
                        }
                    }
                    .frame(height: 66, alignment: .bottom)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(isDark ? Color(hex: 0x112036) : Color.white)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(isDark ? Color.white.opacity(0.08) : Color(hex: 0xDCE8F7), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(isDark ? 0.26 : 0.08), radius: 12, x: 0, y: 8)
    }

    private var durationSliderBinding: Binding<Double> {
        Binding<Double>(
            get: { Double(selectedMinutes) },
            set: { value in
                let rounded = Int((value / 5.0).rounded() * 5.0)
                customMinutes[selectedID] = max(10, min(120, rounded))
                persistCustomMinutes()
            }
        )
    }

    private func durationAdjustButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .black))
                .foregroundStyle(Color(hex: 0x2E86F1))
                .frame(width: 44, height: 32)
                .background(Color(hex: 0xEAF2FF), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func adjustMinutes(by delta: Int) {
        let current = selectedMinutes
        customMinutes[selectedID] = max(10, min(120, current + delta))
        persistCustomMinutes()
    }

    private func infoChip(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(isDark ? Color(hex: 0x89A6C8) : Color(hex: 0x5D7FA9))
            Text(value)
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundStyle(isDark ? Color.white : Color(hex: 0x153A63))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isDark ? Color(hex: 0x182A43) : Color(hex: 0xF3F8FF))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(tint.opacity(isDark ? 0.52 : 0.3), lineWidth: 1)
        )
    }

    private var sectionTitle: some View {
        HStack {
            Text("常见锻炼方式")
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(isDark ? Color.white : Color(hex: 0x17385F))
            Spacer()
            Text("\(options.count) 项")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(isDark ? Color(hex: 0x8EAED2) : Color(hex: 0x6585AD))
        }
    }

    private var optionGrid: some View {
        let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(options) { item in
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.86)) {
                        selectedID = item.id
                    }
                } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Circle()
                                .fill(item.color.opacity(0.2))
                                .frame(width: 34, height: 34)
                                .overlay(
                                    Image(systemName: item.icon)
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundStyle(item.color)
                                )
                            Spacer()
                            if selectedID == item.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 20))
                                    .foregroundStyle(Color(hex: 0x35B3FF))
                            }
                        }

                        Text(item.name)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(isDark ? Color.white : Color(hex: 0x17385F))

                        HStack(spacing: 8) {
                            miniTag("\(customMinutes[item.id] ?? item.defaultMinutes)分钟")
                            miniTag("\(Int(round(item.met * currentWeightKg * Double(customMinutes[item.id] ?? item.defaultMinutes) / 60.0)))kcal")
                        }
                    }
                    .padding(13)
                    .frame(maxWidth: .infinity, minHeight: 128, alignment: .topLeading)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(isDark ? Color(hex: 0x13243A) : Color.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(
                                selectedID == item.id
                                    ? item.color.opacity(0.9)
                                    : (isDark ? Color.white.opacity(0.08) : Color(hex: 0xDDE8F6)),
                                lineWidth: selectedID == item.id ? 1.8 : 1
                            )
                    )
                    .shadow(color: Color.black.opacity(isDark ? 0.2 : 0.05), radius: 8, x: 0, y: 4)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func miniTag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(isDark ? Color(hex: 0x95B2D1) : Color(hex: 0x6384AB))
            .padding(.horizontal, 8)
            .frame(height: 24)
            .background(
                Capsule()
                    .fill(isDark ? Color.white.opacity(0.05) : Color(hex: 0xEEF5FF))
            )
    }

    private var todayWorkoutList: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("今日锻炼记录")
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(isDark ? Color.white : Color(hex: 0x17385F))
                Spacer()
                Text("\(appState.todayWorkoutSessions.count)次 · \(appState.totalTodayWorkoutKcal) kcal")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(isDark ? Color(hex: 0x8EAED2) : Color(hex: 0x6585AD))
            }

            if appState.todayWorkoutSessions.isEmpty {
                Text("还没有记录，先选择一个方案并点击“记录本次锻炼”")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isDark ? Color(hex: 0x93AFCE) : Color(hex: 0x6788AF))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(isDark ? Color(hex: 0x14263E) : Color.white)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isDark ? Color.white.opacity(0.08) : Color(hex: 0xDCE8F7), lineWidth: 1)
                    )
            } else {
                VStack(spacing: 8) {
                    ForEach(appState.todayWorkoutSessions) { session in
                        HStack(spacing: 10) {
                            Circle()
                                .fill(Color(hex: 0xEAF2FF))
                                .frame(width: 30, height: 30)
                                .overlay(
                                    Image(systemName: session.icon)
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(Color(hex: 0x2B8DF1))
                                )
                            VStack(alignment: .leading, spacing: 2) {
                                Text(session.name)
                                    .font(.system(size: 15, weight: .bold))
                                Text("\(session.minutes) 分钟 · \(session.kcal) kcal")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(isDark ? Color(hex: 0x94AFCE) : Color(hex: 0x6484AB))
                            }
                            Spacer()
                            Button {
                                appState.removeWorkoutSession(session.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(Color(hex: 0xFF5D63))
                                    .frame(width: 28, height: 28)
                                    .background(Color(hex: 0xFFEDEE), in: Circle())
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isDark ? Color(hex: 0x14263E) : Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(isDark ? Color.white.opacity(0.08) : Color(hex: 0xDCE8F7), lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    private var bottomActions: some View {
        HStack(spacing: 10) {
            Button("记录本次锻炼") {
                appState.addWorkoutSession(
                    name: selectedOption.name,
                    minutes: selectedMinutes,
                    met: selectedOption.met,
                    icon: selectedOption.icon
                )
                pulseRecord.toggle()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
            .font(.system(size: 17, weight: .black))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                LinearGradient(
                    colors: [Color(hex: 0x35B3FF), Color(hex: 0x1F7FEF)],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .scaleEffect(pulseRecord ? 1.02 : 1.0)

            Button("完成") {
                dismiss()
            }
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(isDark ? Color(hex: 0xC8D9EE) : Color(hex: 0x355B86))
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isDark ? Color.white.opacity(0.08) : Color.white.opacity(0.9))
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(
            Color.clear
                .background(.ultraThinMaterial)
                .overlay(
                    Rectangle()
                        .fill(isDark ? Color.white.opacity(0.08) : Color(hex: 0xD6E2F1))
                        .frame(height: 0.6),
                    alignment: .top
                )
        )
    }

    private func loadCustomMinutesIfNeeded() {
        guard !didLoadCustomMinutes else { return }
        didLoadCustomMinutes = true

        var loaded: [String: Int] = [:]
        if let data = UserDefaults.standard.data(forKey: customMinutesStoreKey),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            loaded = decoded
        }

        for item in options {
            let persisted = loaded[item.id] ?? item.defaultMinutes
            customMinutes[item.id] = max(10, min(120, persisted))
        }
        persistCustomMinutes()
    }

    private func persistCustomMinutes() {
        if let data = try? JSONEncoder().encode(customMinutes) {
            UserDefaults.standard.set(data, forKey: customMinutesStoreKey)
        }
    }

    private func pushPreviewToHome() {
        appState.updateWorkoutPreview(
            name: selectedOption.name,
            minutes: selectedMinutes,
            met: selectedOption.met
        )
    }
}

private struct WorkoutOption: Identifiable {
    let id: String
    let name: String
    let icon: String
    let defaultMinutes: Int
    let met: Double
    let color: Color
    let desc: String
}
