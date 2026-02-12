import SwiftUI

struct MainTabView: View {
    enum Tab: Int {
        case home = 0
        case discover = 1
        case records = 2
        case profile = 3
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: Tab = .home
    @State private var showScan = false

    var body: some View {
        ZStack(alignment: .bottom) {
            AppPalette.themedPageGradient(for: colorScheme).ignoresSafeArea()

            Group {
                switch selectedTab {
                case .home:
                    HomeDashboardView()
                case .discover:
                    DiscoverView()
                case .records:
                    RecordsView()
                case .profile:
                    ProfileView()
                }
            }

            BottomDockBar(selectedTab: $selectedTab) {
                showScan = true
            }
        }
        .fullScreenCover(isPresented: $showScan) {
            CustomCameraCaptureView()
                .environmentObject(appState)
        }
        .task {
            if appState.session.isLoggedIn {
                await appState.refreshUsage()
                await appState.fetchDiscover(weekday: normalizedWeekday())
            }
            syncShakeStatus()
        }
        .onChange(of: appState.settings.shakeToScanEnabled) { _ in syncShakeStatus() }
        .onChange(of: appState.settings.shakeSensitivity) { _ in syncShakeStatus() }
        .onDisappear {
            ShakeService.shared.stop()
        }
    }

    private func normalizedWeekday() -> Int {
        let weekday = Calendar.current.component(.weekday, from: Date())
        return ((weekday + 5) % 7) + 1
    }

    private func syncShakeStatus() {
        if appState.settings.shakeToScanEnabled {
            ShakeService.shared.start(threshold: appState.settings.shakeSensitivity) {
                Task { @MainActor in
                    if !showScan { showScan = true }
                }
            }
        } else {
            ShakeService.shared.stop()
        }
    }
}

private struct BottomDockBar: View {
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var themeManager: ThemeManager
    @Binding var selectedTab: MainTabView.Tab
    let onCenterTap: () -> Void

    private var isDark: Bool { colorScheme == .dark }
    private var accentPrimary: Color { themeManager.accent.primary }
    private var accentSecondary: Color { themeManager.accent.secondary }

    var body: some View {
        ZStack {
            HStack(spacing: 10) {
                dockItem(icon: "house.fill", title: "首页", tab: .home)
                dockItem(icon: "sparkles", title: "发现", tab: .discover)
                Spacer(minLength: 78)
                dockItem(icon: "list.bullet.rectangle.fill", title: "记录", tab: .records)
                dockItem(icon: "person.fill", title: "账户", tab: .profile)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(
                LinearGradient(
                    colors: isDark
                        ? [Color(hex: 0x14263A).opacity(0.97), Color(hex: 0x0F1F31).opacity(0.97)]
                        : [Color.white.opacity(0.96), Color(hex: 0xEEF4FB).opacity(0.96)],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: RoundedRectangle(cornerRadius: 28, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(isDark ? Color.white.opacity(0.08) : Color(hex: 0xD8E4F2), lineWidth: 1)
            )
            .shadow(color: isDark ? Color.black.opacity(0.26) : Color(hex: 0x4C79A7).opacity(0.15), radius: 18, x: 0, y: 10)

            Button(action: onCenterTap) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 62, height: 62)
                    .background(
                        LinearGradient(
                            colors: [accentPrimary, accentSecondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: Circle()
                    )
                    .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1.6))
                    .shadow(color: accentPrimary.opacity(0.35), radius: 12, x: 0, y: 7)
            }
            .offset(y: -9)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private func dockItem(icon: String, title: String, tab: MainTabView.Tab) -> some View {
        let active = selectedTab == tab
        return Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                Text(title)
                    .font(.system(size: 10.5, weight: .semibold))
            }
            .foregroundStyle(active ? accentPrimary : (isDark ? Color.white.opacity(0.82) : Color(hex: 0x4D6077)))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(
                Group {
                    if active {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(isDark ? Color(hex: 0x1F3B59) : AppPalette.primarySoft)
                    }
                }
            )
            .frame(maxWidth: .infinity)
        }
    }
}

struct HomeDashboardView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.colorScheme) private var colorScheme
    @State private var showWeightSetup = false
    @State private var showWaterCenter = false
    @State private var showWorkoutPlanner = false

    private var isDark: Bool { colorScheme == .dark }
    private var accentPrimary: Color { themeManager.accent.primary }
    private var accentSecondary: Color { themeManager.accent.secondary }
    private var accentSoft: Color { themeManager.accent.soft }
    private var pageGradient: LinearGradient { AppPalette.themedPageGradient(for: colorScheme) }
    private var cardBg: Color { AppPalette.themedCardBackground(for: colorScheme) }
    private var textPrimary: Color { AppPalette.themedTextPrimary(for: colorScheme) }
    private var textSecondary: Color { AppPalette.themedTextSecondary(for: colorScheme) }
    private var divider: Color { isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.06) }

    private var remainingCalories: Int {
        max(0, appState.settings.calorieTarget - appState.totalTodayCalories + appState.totalTodayWorkoutKcal)
    }

    private var calorieProgress: Double {
        let target = max(1, appState.settings.calorieTarget)
        return min(1.0, Double(appState.totalTodayCalories) / Double(target))
    }

    var body: some View {
        NavigationView {
            ZStack {
                pageGradient.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 12) {
                        calorieCard
                        gridCards
                        Color.clear.frame(height: 96)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                topStickyBar
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .fullScreenCover(isPresented: $showWeightSetup) {
            WeightSetupView(initialWeightKg: appState.todayWeightKg)
                .environmentObject(appState)
        }
        .fullScreenCover(isPresented: $showWaterCenter) {
            HydrationCenterView()
                .environmentObject(appState)
        }
        .fullScreenCover(isPresented: $showWorkoutPlanner) {
            WorkoutPlanView()
                .environmentObject(appState)
        }
    }

    private var topStickyBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("元气食光")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(textPrimary)
                Text("今日概览")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(textSecondary)
            }
            Spacer()
            Text(dateLabel(Date()))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(textPrimary.opacity(0.9))
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(
            ZStack(alignment: .bottom) {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Rectangle().fill(isDark ? Color(hex: 0x162131).opacity(0.88) : Color.white.opacity(0.78)))
                Rectangle()
                    .fill(isDark ? Color.white.opacity(0.10) : accentSoft.opacity(0.95))
                    .frame(height: 0.5)
            }
            .shadow(color: Color.black.opacity(isDark ? 0.20 : 0.05), radius: 6, x: 0, y: 3)
        )
    }

    private var calorieCard: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("CALORIE CORE")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .kerning(1.2)
                        .foregroundStyle(isDark ? accentPrimary.opacity(0.9) : accentSecondary)
                    HStack(spacing: 8) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Color(hex: 0xFFAD40))
                        Text("热量中控")
                            .font(.system(size: 21, weight: .black))
                            .foregroundStyle(isDark ? Color(hex: 0xEAF4FF) : Color(hex: 0x17345B))
                    }
                }

                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(accentPrimary)
                        .frame(width: 6, height: 6)
                    Text("目标 \(appState.settings.calorieTarget)")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(isDark ? Color(hex: 0xBFD8FA) : Color(hex: 0x4A6990))
                }
                .padding(.horizontal, 11)
                .frame(height: 30)
                .background((isDark ? Color(hex: 0x1A2E47) : Color(hex: 0xE9F2FF)), in: Capsule())
                .overlay(Capsule().stroke(isDark ? accentPrimary.opacity(0.34) : accentSecondary.opacity(0.2), lineWidth: 1))
            }

            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("剩余热量")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(isDark ? Color(hex: 0x8FB2D9) : Color(hex: 0x5A7EA8))
                    Text("\(remainingCalories)")
                        .font(.system(size: 54, weight: .black, design: .rounded))
                        .foregroundStyle(isDark ? Color.white : Color(hex: 0x112B4A))
                    Text("推荐吃\(remainingCalories)千卡")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isDark ? Color(hex: 0x9EB9D7) : Color(hex: 0x637D9F))
                }
                Spacer()

                ZStack {
                    Circle()
                        .stroke(isDark ? Color(hex: 0x2A4060) : Color(hex: 0xDCE8F7), lineWidth: 11)
                        .frame(width: 116, height: 116)
                    Circle()
                        .trim(from: 0, to: CGFloat(calorieProgress))
                        .stroke(
                            AngularGradient(
                                gradient: Gradient(colors: [accentPrimary, accentSecondary, accentPrimary.opacity(0.92)]),
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round)
                        )
                        .frame(width: 116, height: 116)
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.45), value: calorieProgress)
                        .shadow(color: Color(hex: 0x4BB8FF).opacity(0.45), radius: 7, x: 0, y: 0)

                    VStack(spacing: 2) {
                        Text("\(Int(calorieProgress * 100))%")
                            .font(.system(size: 24, weight: .black, design: .monospaced))
                            .foregroundStyle(isDark ? Color.white : Color(hex: 0x153A63))
                        Text("已摄入")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(isDark ? Color(hex: 0x9DB9D7) : Color(hex: 0x6687AD))
                    }
                }
            }

            HStack(spacing: 12) {
                calorieMetricModule(
                    value: "\(appState.totalTodayCalories)",
                    unit: "kcal",
                    title: "饮食摄入",
                    tint: accentPrimary,
                    icon: "fork.knife"
                )
                calorieMetricModule(
                    value: "\(appState.totalTodayWorkoutKcal)",
                    unit: "kcal",
                    title: "运动消耗",
                    tint: isDark ? Color(hex: 0x55E0A3) : Color(hex: 0x2DCB7C),
                    icon: "figure.run"
                )
            }
        }
        .padding(18)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: isDark
                                ? [Color(hex: 0x102033), Color(hex: 0x0E1A2A)]
                                : [Color.white, accentSoft.opacity(0.56)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                VStack(spacing: 12) {
                    ForEach(0..<8, id: \.self) { _ in
                        Rectangle()
                            .fill(isDark ? Color.white.opacity(0.025) : accentSecondary.opacity(0.08))
                            .frame(height: 1)
                    }
                }
                .padding(.horizontal, 16)

                HStack(spacing: 22) {
                    ForEach(0..<12, id: \.self) { _ in
                        Rectangle()
                            .fill(isDark ? Color.white.opacity(0.018) : accentSecondary.opacity(0.06))
                            .frame(width: 1)
                    }
                }
                .padding(.vertical, 12)
            }
        )
        .overlay(
            ZStack {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(isDark ? accentPrimary.opacity(0.3) : accentSecondary.opacity(0.2), lineWidth: 1)
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(accentPrimary.opacity(isDark ? 0.28 : 0.2), lineWidth: 2)
                    .padding(1)
            }
        )
        .shadow(color: accentPrimary.opacity(isDark ? 0.24 : 0.12), radius: 14, x: 0, y: 8)
    }

    private func calorieMetricModule(value: String, unit: String, title: String, tint: Color, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(isDark ? Color(hex: 0x8FB2D9) : Color(hex: 0x5B7EA8))
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 27, weight: .black, design: .monospaced))
                Text(unit)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(isDark ? Color(hex: 0x8FB2D9) : Color(hex: 0x5B7EA8))
            }
            .foregroundStyle(isDark ? Color.white : Color(hex: 0x132C4B))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(isDark ? Color(hex: 0x172A41).opacity(0.88) : Color(hex: 0xF3F8FF))
        )
        .overlay(
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(tint.opacity(isDark ? 0.45 : 0.32), lineWidth: 1)
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .trim(from: 0, to: 0.18)
                    .stroke(tint.opacity(0.9), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .padding(1)
            }
        )
    }

    private var gridCards: some View {
        let columns = [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)]
        return LazyVGrid(columns: columns, spacing: 14) {
            weightCard
            trainingCard
            waterCard
            stepsCard
            nutritionCard
            goalCard
        }
    }

    private var weightCard: some View {
        Button {
            showWeightSetup = true
        } label: {
            cardShell {
                HStack {
                    badge(color: Color(hex: 0xFF4A4A), icon: "scalemass.fill")
                    Spacer()
                    cardTitle("体重")
                }
                Text(String(format: "%.1f kg", Double(appState.settings.weight)))
                    .font(.system(size: 22, weight: .bold))
                    .padding(.top, 8)
                VStack(spacing: 8) {
                    Rectangle().fill(Color.black.opacity(0.09)).frame(height: 1)
                    ZStack {
                        ForEach(0..<4, id: \.self) { i in
                            Rectangle().fill(Color.black.opacity(0.05)).frame(height: 1).offset(y: CGFloat(i * 12 - 18))
                        }
                        Path { p in
                            p.move(to: CGPoint(x: 8, y: 28))
                            p.addQuadCurve(to: CGPoint(x: 122, y: 14), control: CGPoint(x: 40, y: 8))
                        }
                        .stroke(Color(hex: 0xFF4D4F), style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [8, 8]))
                    }
                    .frame(height: 56)
                    Text("点击设置体重")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, 8)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var trainingCard: some View {
        Button {
            showWorkoutPlanner = true
        } label: {
            cardShell {
                HStack {
                    badge(color: Color(hex: 0xB9F84D), icon: "figure.highintensity.intervaltraining")
                    Spacer()
                    cardTitle("锻炼")
                }
                Text("\(appState.totalTodayWorkoutKcal) kcal")
                    .font(.system(size: 22, weight: .bold))
                    .padding(.top, 8)
                HStack(alignment: .bottom, spacing: 14) {
                    ForEach(workoutChartHeights.indices, id: \.self) { i in
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color(hex: 0xF5D28B))
                            .frame(width: 12, height: workoutChartHeights[i])
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                Text(workoutSubtitle)
                    .font(.system(size: 16))
                    .foregroundStyle(textSecondary)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var goalCard: some View {
        cardShell {
            HStack {
                badge(color: Color(hex: 0x2BC8D8), icon: "target")
                Spacer()
                cardTitle("目标")
            }
            Text("专属计划未开始")
                .font(.system(size: 19, weight: .semibold))
                .padding(.top, 8)
            Text("去开始")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Color(hex: 0x2BC8D8), in: Capsule())
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 4)
            HStack(spacing: 8) {
                ForEach(0..<4, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.black.opacity(0.12))
                        .frame(height: 18)
                }
            }
            .padding(.top, 8)
        }
    }

    private var waterCard: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return ZStack {
            shape
                .fill(
                    LinearGradient(
                        colors: isDark
                            ? [Color(hex: 0x1A273A), Color(hex: 0x141F2E)]
                            : [cardBg, accentSoft.opacity(0.48)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            WaterWaveStrip(
                isDark: isDark,
                progress: CGFloat(appState.waterProgress),
                topColors: [accentPrimary.opacity(0.66), accentSecondary.opacity(0.6)],
                bottomColors: [accentSecondary.opacity(0.76), accentPrimary.opacity(0.62)]
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    badge(color: accentSecondary, icon: "drop.fill")
                    Spacer()
                    Button {
                        showWaterCenter = true
                    } label: {
                        cardTitle("喝水")
                    }
                    .buttonStyle(PlainButtonStyle())
                }

                Text("\(appState.waterIntakeMl) ml")
                    .font(.system(size: 22, weight: .bold))
                    .padding(.top, 8)

                Text("目标 \(appState.waterGoalMl)ml")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(textSecondary)

                Spacer(minLength: 8)

                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.86)) {
                        appState.addWater()
                    }
                } label: {
                    Text("+\(appState.waterCupMl)ml")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                        .background(AppPalette.primaryHeroGradient, in: Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .buttonStyle(PlainButtonStyle())
                .padding(.bottom, 12)
            }
            .padding(16)
            .frame(height: 222, alignment: .topLeading)
            .foregroundStyle(textPrimary)
        }
        .frame(height: 222)
        .clipShape(shape)
        .shadow(color: Color.black.opacity(isDark ? 0.22 : 0.045), radius: 8, x: 0, y: 4)
    }

    private var stepsCard: some View {
        cardShell {
            HStack {
                badge(color: Color(hex: 0x35DA53), icon: "shoeprints.fill")
                Spacer()
                cardTitle("步数")
            }
            ZStack {
                Circle()
                    .stroke(Color.black.opacity(0.06), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: 0.35)
                    .stroke(Color(hex: 0x35DA53), style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text("0")
                        .font(.system(size: 28, weight: .bold))
                    Text("步")
                        .font(.system(size: 14))
                        .foregroundStyle(textSecondary)
                }
            }
            .frame(width: 124, height: 124)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
    }

    private var nutritionCard: some View {
        cardShell {
            HStack {
                badge(color: Color(hex: 0x1FB25B), icon: "leaf.fill")
                Spacer()
                cardTitle("营养")
            }
            VStack(alignment: .leading, spacing: 8) {
                nutrientRow("蛋白", appState.totalTodayProtein, appState.settings.macroProtein, Color(hex: 0x1FB25B))
                nutrientRow("碳水", appState.totalTodayCarbs, appState.settings.macroCarbs, Color(hex: 0x35A0F2))
                nutrientRow("脂肪", appState.totalTodayFat, appState.settings.macroFat, Color(hex: 0xF7B733))
            }
            .padding(.top, 8)
        }
    }

    private func nutrientRow(_ name: String, _ value: Int, _ target: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(name)
                    .font(.system(size: 14.5, weight: .semibold))
                Spacer()
                Text("\(value)/\(target)g")
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(textSecondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(divider)
                    Capsule().fill(color).frame(width: geo.size.width * CGFloat(min(1.0, target > 0 ? Double(value) / Double(target) : 0)))
                }
            }
            .frame(height: 7)
        }
    }

    private func cardShell<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(16)
        .frame(height: 222, alignment: .topLeading)
        .foregroundStyle(textPrimary)
        .background(
            LinearGradient(
                colors: isDark
                    ? [Color(hex: 0x1A273A), Color(hex: 0x141F2E)]
                    : [cardBg, accentSoft.opacity(0.42)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(isDark ? Color.white.opacity(0.06) : accentSoft.opacity(0.9), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(isDark ? 0.22 : 0.045), radius: 8, x: 0, y: 4)
        .clipped()
    }

    private func badge(color: Color, icon: String) -> some View {
        Circle()
            .fill(color)
            .frame(width: 50, height: 50)
            .overlay(
                Image(systemName: icon)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)
            )
    }

    private func cardTitle(_ title: String) -> some View {
        HStack(spacing: 3) {
            Text(title)
                .font(.system(size: 20, weight: .semibold))
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(textSecondary)
        }
    }

    private func dateLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    private var workoutSubtitle: String {
        let sessions = appState.todayWorkoutSessions
        if sessions.isEmpty {
            return "已选\(appState.workoutPreviewName) · \(appState.workoutPreviewMinutes)分钟"
        }
        if let latest = sessions.first {
            return "\(sessions.count)次 · \(appState.totalTodayWorkoutMinutes)分钟 · 最近\(latest.name)"
        }
        return "\(sessions.count)次 · \(appState.totalTodayWorkoutMinutes)分钟"
    }

    private var workoutChartHeights: [CGFloat] {
        let sessions = appState.todayWorkoutSessions
        if sessions.isEmpty {
            let baseKcal = max(60, Int(round(appState.workoutPreviewMET * Double(appState.settings.weight) * Double(appState.workoutPreviewMinutes) / 60.0)))
            let seeds: [Double] = [0.34, 0.48, 0.65, 0.75, 0.7, 0.56, 0.42]
            return seeds.map { seed in
                let val = Double(baseKcal) * seed / 14.0
                return CGFloat(max(14, min(60, val)))
            }
        }
        let values = sessions.prefix(7).map { $0.kcal }
        let maxVal = max(120, values.max() ?? 120)
        var heights = values.map { v -> CGFloat in
            let ratio = CGFloat(Double(v) / Double(maxVal))
            return 14 + ratio * 46
        }
        while heights.count < 7 {
            heights.insert(12, at: 0)
        }
        return heights
    }
}

private struct DashedArc: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addArc(
            center: CGPoint(x: rect.midX, y: rect.maxY),
            radius: rect.width / 2.2,
            startAngle: .degrees(205),
            endAngle: .degrees(-25),
            clockwise: false
        )
        return p
    }
}

private struct WaveShape: Shape {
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

private struct WaterWaveStrip: View {
    let isDark: Bool
    let progress: CGFloat
    let topColors: [Color]
    let bottomColors: [Color]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 36.0)) { timeline in
            GeometryReader { geo in
                let clamped = max(0, min(1, progress))
                let fillLevel = 0.03 + clamped * 0.58
                let time = timeline.date.timeIntervalSinceReferenceDate
                let phase1 = CGFloat((time.truncatingRemainder(dividingBy: 3.4)) / 3.4)
                let phase2 = CGFloat((time.truncatingRemainder(dividingBy: 2.7)) / 2.7)

                ZStack {
                    WaterFillShape(
                        level: fillLevel,
                        phase: phase1,
                        amplitude: 6.0
                    )
                    .fill(
                        LinearGradient(
                            colors: bottomColors,
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .opacity(isDark ? 0.82 : 0.94)

                    WaterFillShape(
                        level: min(1, fillLevel + 0.012),
                        phase: 1 - phase2,
                        amplitude: 4.2
                    )
                        .fill(
                            LinearGradient(
                                colors: topColors,
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    .opacity(isDark ? 0.56 : 0.64)
                }
                .animation(.easeInOut(duration: 0.46), value: fillLevel)
                .clipped()
            }
        }
    }
}

private struct WaterFillShape: Shape {
    var level: CGFloat    // 0...1, from bottom to top
    var phase: CGFloat    // 0...1
    var amplitude: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(level, phase) }
        set {
            level = newValue.first
            phase = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let clampedLevel = max(0, min(1, level))
        let baseY = rect.height * (1 - clampedLevel)
        let waveLength = max(60, rect.width * 0.82)
        let frequency = (2 * CGFloat.pi) / waveLength
        let phaseOffset = phase * 2 * CGFloat.pi

        var p = Path()
        p.move(to: CGPoint(x: 0, y: rect.height))
        p.addLine(to: CGPoint(x: 0, y: baseY))

        var x: CGFloat = 0
        while x <= rect.width {
            let y = baseY + sin(x * frequency + phaseOffset) * amplitude
            p.addLine(to: CGPoint(x: x, y: y))
            x += 2
        }

        p.addLine(to: CGPoint(x: rect.width, y: rect.height))
        p.closeSubpath()
        return p
    }
}

struct RecordsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(appState.mealRecords) { record in
                        AppCard {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(record.createdAt, style: .date)
                                    Text(record.createdAt, style: .time)
                                    Spacer()
                                    Text("\(record.totalKcal) kcal")
                                        .font(.system(size: 15, weight: .semibold))
                                }
                                .font(.subheadline)

                                if !record.dishes.isEmpty {
                                    Text(record.dishes.map { $0.name }.joined(separator: " · "))
                                        .font(.footnote)
                                        .foregroundStyle(AppPalette.textSecondary)
                                }
                            }
                        }
                    }

                    if appState.mealRecords.isEmpty {
                        AppCard {
                            Text("暂无记录")
                                .foregroundStyle(AppPalette.textSecondary)
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 92)
            }
            .background(AppPalette.pageGradient)
            .navigationTitle("记录")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("刷新") {
                        Task {
                            await appState.refreshMeals()
                            await appState.refreshUsage()
                        }
                    }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
