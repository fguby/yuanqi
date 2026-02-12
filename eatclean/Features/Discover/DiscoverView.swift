import SwiftUI

struct DiscoverView: View {
    enum PlanMode: String {
        case weekly = "每周计划"
        case daily = "每日计划"
    }

    enum MealFocus: CaseIterable {
        case breakfast
        case lunch
        case dinner
        case snack

        var title: String {
            switch self {
            case .breakfast: return "早餐"
            case .lunch: return "午餐"
            case .dinner: return "晚餐"
            case .snack: return "小吃"
            }
        }

        var icon: String {
            switch self {
            case .breakfast: return "sunrise"
            case .lunch: return "sun.max"
            case .dinner: return "moon"
            case .snack: return "clock"
            }
        }
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme

    @State private var planMode: PlanMode = .daily
    @State private var weekday = 3
    @State private var mealFocus: MealFocus = .breakfast
    @State private var replacements: [DiscoverMeal] = []
    @State private var showReplacementSheet = false
    @State private var keyword = ""

    private var isDark: Bool { colorScheme == .dark }
    private var pageBg: LinearGradient {
        LinearGradient(
            colors: isDark
                ? [Color(hex: 0x0D1623), Color(hex: 0x12233A)]
                : [Color(hex: 0xF5F8FD), Color(hex: 0xEDF3FB)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var cardBg: Color { isDark ? Color(hex: 0x18283E) : Color.white }
    private var cardSubtle: Color { isDark ? Color(hex: 0x1E314A) : Color(hex: 0xF2F6FC) }
    private var textPrimary: Color { isDark ? Color(hex: 0xEAF1FB) : Color(hex: 0x14233A) }
    private var textSecondary: Color { isDark ? Color(hex: 0x9EB0C8) : Color(hex: 0x667890) }
    private var accent: Color { Color(hex: 0x2F9BFF) }
    private var accentDeep: Color { Color(hex: 0x1D7EEB) }

    private var filteredMeals: [DiscoverMeal] {
        appState.discoverPlanMeals.filter { normalizedMealType($0.mealType) == mealFocus }
    }

    private var dailyTotals: (kcal: Int, p: Int, c: Int, f: Int) {
        let source = appState.discoverPlanMeals
        return (
            source.reduce(0) { $0 + $1.calories },
            source.reduce(0) { $0 + $1.protein },
            source.reduce(0) { $0 + $1.carbs },
            source.reduce(0) { $0 + $1.fat }
        )
    }

    var body: some View {
        NavigationView {
            ZStack {
                pageBg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        topActionRow
                        modeSwitch

                        if planMode == .daily {
                            weekdayStrip
                            dailyPlanHeader
                            macroOverviewCard
                            mealFocusTabs
                            dailyMealsCard
                        } else {
                            weeklyTopActions
                            weeklyMealFocusTabs
                            weeklyBoard
                        }

                        searchCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 118)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showReplacementSheet) {
                replacementSheet
            }
            .task {
                await ensureDiscoverData(for: weekday)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var modeSwitch: some View {
        HStack(spacing: 0) {
            modeButton(.weekly, icon: "square.grid.2x2")
            modeButton(.daily, icon: "list.bullet")
        }
        .padding(5)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(isDark ? Color.white.opacity(0.10) : Color(hex: 0xDFE8F4), lineWidth: 1))
    }

    private var topActionRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("发现")
                    .font(.system(size: 28, weight: .black))
                    .foregroundStyle(textPrimary)
                Text("饮食计划与替换建议")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(textSecondary)
            }
            Spacer()
            Button {
                if appState.session.isLoggedIn {
                    Task { await ensureDiscoverData(for: weekday) }
                } else {
                    appState.discoverPlanMeals = demoMeals(for: weekday)
                }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(accentDeep)
                    .frame(width: 38, height: 38)
                    .background(Color(hex: 0xE6F1FF), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            }
        }
    }

    private func modeButton(_ mode: PlanMode, icon: String) -> some View {
        let selected = planMode == mode
        return Button {
            planMode = mode
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(mode.rawValue)
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(selected ? accentDeep : textPrimary)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(selected ? Color(hex: 0xE6F1FF) : Color.clear, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var weekdayStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(1...7, id: \.self) { day in
                    let selected = weekday == day
                    Button(weekdayText(day)) {
                        weekday = day
                        Task { await ensureDiscoverData(for: day) }
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(selected ? accentDeep : textPrimary)
                    .padding(.horizontal, 18)
                    .frame(height: 42)
                    .background(selected ? Color(hex: 0xDDEEFF) : cardBg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? accent.opacity(0.5) : (isDark ? Color.white.opacity(0.08) : Color(hex: 0xE2EAF5)), lineWidth: 1))
                }
            }
        }
    }

    private var dailyPlanHeader: some View {
        HStack {
            Text("\(weekdayText(weekday))的均衡饮食计划")
                .font(.system(size: 21, weight: .black))
                .foregroundStyle(textPrimary)

            Spacer()

            Button {
                Task {
                    if appState.session.isLoggedIn {
                        await appState.generateWeeklyMenus()
                        await ensureDiscoverData(for: weekday)
                    } else {
                        appState.discoverPlanMeals = demoMeals(for: weekday)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text("AI 替换")
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(accentDeep)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(Color(hex: 0xE6F1FF), in: Capsule())
            }
        }
    }

    private var macroOverviewCard: some View {
        let total = dailyTotals
        return VStack(spacing: 14) {
            HStack(spacing: 18) {
                macroItem(icon: "flame.fill", value: "\(max(total.kcal, 1900))Cal", title: "卡路里", color: Color(hex: 0xFF6B3B))
                macroItem(icon: "fish.fill", value: "\(max(total.p, 150))g", title: "蛋白质", color: Color(hex: 0x2F9BFF))
            }
            HStack(spacing: 18) {
                macroItem(icon: "drop.fill", value: "\(max(total.f, 58))g", title: "脂肪", color: Color(hex: 0xF59E0B))
                macroItem(icon: "leaf.fill", value: "\(max(total.c, 155))g", title: "碳水化合物", color: Color(hex: 0x22C55E))
            }
        }
        .padding(16)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(isDark ? Color.white.opacity(0.10) : Color(hex: 0xDFE8F4), lineWidth: 1))
    }

    private func macroItem(icon: String, value: String, title: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(textSecondary)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    private var mealFocusTabs: some View {
        HStack(spacing: 8) {
            ForEach(MealFocus.allCases, id: \.title) { focus in
                let selected = mealFocus == focus
                Button {
                    mealFocus = focus
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: focus.icon)
                        Text(focus.title)
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(selected ? accentDeep : textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(selected ? Color(hex: 0xE6F1FF) : cardBg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? accent.opacity(0.48) : (isDark ? Color.white.opacity(0.08) : Color(hex: 0xE2EAF5)), lineWidth: 1))
                }
            }
        }
    }

    private var dailyMealsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            if filteredMeals.isEmpty {
                emptyMealCard
            } else {
                ForEach(filteredMeals) { meal in
                    mealCard(meal)
                }
            }
        }
    }

    private func mealCard(_ meal: DiscoverMeal) -> some View {
        let mealInfo = mealMeta(meal.mealType)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: mealInfo.icon)
                        .font(.system(size: 14, weight: .bold))
                    Text(mealInfo.title)
                        .font(.system(size: 15, weight: .black))
                }
                .foregroundStyle(textPrimary)
                .padding(.horizontal, 11)
                .frame(height: 30)
                .background(cardSubtle, in: Capsule())

                Spacer(minLength: 8)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        mealMacroTag(icon: "flame.fill", value: "\(meal.calories)Cal", color: Color(hex: 0xFF6B3B))
                        mealMacroTag(icon: "fish.fill", value: "\(meal.protein)g", color: Color(hex: 0x2F9BFF))
                        mealMacroTag(icon: "drop.fill", value: "\(meal.fat)g", color: Color(hex: 0xF59E0B))
                        mealMacroTag(icon: "leaf.fill", value: "\(meal.carbs)g", color: Color(hex: 0x22C55E))
                    }
                }
                .frame(height: 30)
            }

            VStack(alignment: .leading, spacing: 12) {
                Label {
                    Text(meal.title)
                        .font(.system(size: 22, weight: .black))
                        .minimumScaleFactor(0.75)
                        .lineLimit(2)
                } icon: {
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(accentDeep)
                }
                .foregroundStyle(textPrimary)

                Text(meal.ingredients.map { "• \($0)" }.joined(separator: "\n"))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(textPrimary)
                    .lineSpacing(3)

                Divider()
                    .overlay(isDark ? Color.white.opacity(0.10) : Color(hex: 0xD9E3F0))

                HStack(alignment: .firstTextBaseline) {
                    Label("如何准备", systemImage: "wrench.and.screwdriver.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(textPrimary)

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                        Text("\(max(5, meal.timeMinutes)) 分钟")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(textSecondary)
                    .padding(.horizontal, 10)
                    .frame(height: 30)
                    .background(cardBg.opacity(isDark ? 0.45 : 1.0), in: Capsule())
                }

                Text(meal.instructions)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(textPrimary)
                    .lineSpacing(2)

                if !meal.benefits.isEmpty {
                    Divider()
                        .overlay(isDark ? Color.white.opacity(0.10) : Color(hex: 0xD9E3F0))
                    Label("健康益处", systemImage: "waveform.path.ecg")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(textPrimary)
                    Text(meal.benefits)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(textPrimary)
                        .lineSpacing(2)
                }
            }
            .padding(14)
            .background(cardSubtle, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(isDark ? Color.white.opacity(0.08) : Color(hex: 0xE0E8F4), lineWidth: 1))

            HStack(spacing: 10) {
                Button("AI 替换") {
                    Task {
                        if appState.session.isLoggedIn {
                            replacements = await appState.replaceMeal(from: meal)
                        } else {
                            replacements = mockReplacements(for: meal)
                        }
                        showReplacementSheet = !replacements.isEmpty
                    }
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(accentDeep)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(Color(hex: 0xE6F1FF), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                Button("记录食物") {
                    appState.errorMessage = "拍照记录请使用底部中间相机入口"
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(
                    LinearGradient(
                        colors: [Color(hex: 0x35B3FF), Color(hex: 0x1F7FEF)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            }
        }
        .padding(18)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(isDark ? Color.white.opacity(0.10) : Color(hex: 0xDFE8F4), lineWidth: 1))
        .shadow(color: Color.black.opacity(isDark ? 0.22 : 0.05), radius: 10, x: 0, y: 4)
    }

    private func mealMacroTag(icon: String, value: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
            Text(value)
                .font(.system(size: 12, weight: .bold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .frame(height: 28)
        .background(color.opacity(isDark ? 0.18 : 0.12), in: Capsule())
    }

    private func mealMeta(_ mealType: String) -> (title: String, icon: String) {
        switch normalizedMealType(mealType) {
        case .breakfast: return ("早餐", "sunrise.fill")
        case .lunch: return ("午餐", "sun.max.fill")
        case .dinner: return ("晚餐", "moon.stars.fill")
        case .snack: return ("小吃", "clock.fill")
        }
    }

    private var emptyMealCard: some View {
        VStack(spacing: 8) {
            Image("riceball_meditate")
                .resizable()
                .scaledToFit()
                .frame(width: 82, height: 82)
            Text("该餐次暂未生成，点击 AI 替换获取推荐")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(isDark ? Color.white.opacity(0.10) : Color(hex: 0xDFE8F4), lineWidth: 1))
    }

    private var weeklyBoard: some View {
        VStack(spacing: 12) {
            ForEach(1...7, id: \.self) { day in
                weeklyRow(day)
            }
        }
    }

    private func weeklyRow(_ day: Int) -> some View {
        let selected = day == weekday
        let mealTitles = weeklyMealTitles(for: day)
        let hasMealContent = mealTitles.contains { $0 != nil }

        return Button {
            weekday = day
            Task { await ensureDiscoverData(for: day) }
        } label: {
            HStack(spacing: 10) {
                Text(verticalWeekdayText(day))
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(selected ? accentDeep : textPrimary.opacity(0.85))
                    .lineSpacing(2)
                    .multilineTextAlignment(.center)
                    .frame(width: 26)

                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(selected ? Color(hex: 0xDFF0FF) : cardSubtle)
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(selected ? accent.opacity(0.30) : (isDark ? Color.white.opacity(0.08) : Color(hex: 0xE1E9F4)), lineWidth: 1)

                    if selected, hasMealContent {
                        HStack(spacing: 12) {
                            ForEach(Array(MealFocus.allCases.enumerated()), id: \.offset) { index, _ in
                                Text(mealTitles[index] ?? "—")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(accentDeep)
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.horizontal, 14)
                    } else {
                        VStack(spacing: 6) {
                            Image("riceball_meditate")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 62, height: 44)
                            Text("+ 获取每周计划")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(accentDeep)
                        }
                        .padding(.top, 3)
                    }
                }
                .frame(height: 122)
            }
        }
    }

    private var weeklyTopActions: some View {
        HStack(spacing: 10) {
            Spacer()
            Button {
                Task {
                    if appState.session.isLoggedIn {
                        await appState.generateWeeklyMenus()
                        await ensureDiscoverData(for: weekday)
                    } else {
                        appState.discoverPlanMeals = demoMeals(for: weekday)
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text("AI 替换")
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(accentDeep)
                .padding(.horizontal, 16)
                .frame(height: 42)
                .background(Color(hex: 0xE6F1FF), in: Capsule())
            }

            Button {
                appState.errorMessage = "分享功能开发中"
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundStyle(accentDeep)
                    .frame(width: 42, height: 42)
            }
        }
    }

    private var weeklyMealFocusTabs: some View {
        HStack(spacing: 10) {
            Color.clear.frame(width: 26)
            HStack(spacing: 12) {
                ForEach(MealFocus.allCases, id: \.title) { focus in
                    HStack(spacing: 5) {
                        Image(systemName: focus.icon)
                        Text(focus.title)
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                }
            }
        }
    }

    private func weeklyMealTitles(for day: Int) -> [String?] {
        let meals = day == weekday ? appState.discoverPlanMeals : []
        return MealFocus.allCases.map { focus in
            meals.first(where: { normalizedMealType($0.mealType) == focus })?.title
        }
    }

    private func verticalWeekdayText(_ day: Int) -> String {
        let full = "星期" + String(weekdayText(day).suffix(1))
        return full.map { String($0) }.joined(separator: "\n")
    }

    private var searchCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("食材搜索")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(textPrimary)
            HStack(spacing: 8) {
                TextField("例如：鸡胸肉沙拉", text: $keyword)
                    .font(.system(size: 15, weight: .medium))
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(cardSubtle, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                Button("搜索") {
                    Task { await appState.searchFood(keyword: keyword) }
                }
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 92, height: 44)
                .background(accentDeep, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if !appState.searchMeals.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(appState.searchMeals.prefix(8)) { meal in
                            Text(meal.title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(cardSubtle, in: Capsule())
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(cardBg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(isDark ? Color.white.opacity(0.10) : Color(hex: 0xDFE8F4), lineWidth: 1))
    }

    private var replacementSheet: some View {
        NavigationView {
            List(replacements) { meal in
                VStack(alignment: .leading, spacing: 6) {
                    Text(meal.title).font(.headline)
                    Text("\(meal.calories)kcal · P\(meal.protein)/C\(meal.carbs)/F\(meal.fat)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if !meal.ingredients.isEmpty {
                        Text(meal.ingredients.joined(separator: "、"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if !meal.benefits.isEmpty {
                        Text(meal.benefits)
                            .font(.caption)
                    }
                }
                .padding(.vertical, 6)
            }
            .navigationTitle("替换方案")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { showReplacementSheet = false }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func weekdayText(_ value: Int) -> String {
        let labels = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        return labels[max(0, min(6, value - 1))]
    }

    private func normalizedMealType(_ raw: String) -> MealFocus {
        if raw.contains("早") { return .breakfast }
        if raw.contains("午") { return .lunch }
        if raw.contains("晚") { return .dinner }
        return .snack
    }

    private func ensureDiscoverData(for day: Int) async {
        if appState.session.isLoggedIn {
            await appState.fetchDiscover(weekday: day)
            if appState.discoverPlanMeals.isEmpty {
                appState.discoverPlanMeals = demoMeals(for: day)
            }
        } else {
            appState.discoverPlanMeals = demoMeals(for: day)
            appState.discoverRecommendations = mockReplacements(for: demoMeals(for: day).first ?? demoMeals(for: day)[0])
        }
    }

    private func demoMeals(for day: Int) -> [DiscoverMeal] {
        let weekday = weekdayText(day)
        return [
            DiscoverMeal(
                title: "\(weekday)能量早餐碗",
                mealType: "早餐",
                calories: 450,
                protein: 30,
                fat: 15,
                carbs: 40,
                ingredients: ["土豆200g", "鸡蛋2个", "菠菜100g", "番茄50g"],
                instructions: "土豆蒸熟切块，鸡蛋煎熟，蔬菜翻炒后混合。",
                benefits: "优质蛋白 + 复合碳水，提升上午饱腹和能量。",
                timeMinutes: 15
            ),
            DiscoverMeal(
                title: "轻负担午餐沙拉",
                mealType: "午餐",
                calories: 620,
                protein: 45,
                fat: 20,
                carbs: 50,
                ingredients: ["鸡胸肉180g", "藜麦70g", "生菜", "牛油果"],
                instructions: "鸡胸肉煎烤后切片，搭配藜麦和蔬菜。",
                benefits: "蛋白充足，控制总热量，适合减脂周期。",
                timeMinutes: 20
            ),
            DiscoverMeal(
                title: "高蛋白晚餐盘",
                mealType: "晚餐",
                calories: 540,
                protein: 42,
                fat: 18,
                carbs: 36,
                ingredients: ["三文鱼160g", "芦笋", "糙米90g"],
                instructions: "三文鱼煎烤，芦笋焯水，配糙米。",
                benefits: "晚间恢复友好，兼顾饱腹与营养密度。",
                timeMinutes: 18
            ),
            DiscoverMeal(
                title: "低负担加餐",
                mealType: "小吃",
                calories: 210,
                protein: 18,
                fat: 6,
                carbs: 20,
                ingredients: ["希腊酸奶", "蓝莓", "坚果少量"],
                instructions: "混合即可。",
                benefits: "补蛋白，避免晚间暴食。",
                timeMinutes: 5
            )
        ]
    }

    private func mockReplacements(for meal: DiscoverMeal) -> [DiscoverMeal] {
        [
            DiscoverMeal(
                title: "\(meal.title)（替换A）",
                mealType: meal.mealType,
                calories: max(120, meal.calories - 40),
                protein: meal.protein + 4,
                fat: max(5, meal.fat - 3),
                carbs: max(10, meal.carbs - 5),
                ingredients: meal.ingredients,
                instructions: meal.instructions,
                benefits: "热量更低，蛋白略高，更适合控制期。",
                timeMinutes: meal.timeMinutes
            ),
            DiscoverMeal(
                title: "\(meal.title)（替换B）",
                mealType: meal.mealType,
                calories: meal.calories + 20,
                protein: meal.protein + 8,
                fat: meal.fat,
                carbs: max(10, meal.carbs - 8),
                ingredients: meal.ingredients,
                instructions: meal.instructions,
                benefits: "增加蛋白供给，适合训练日恢复。",
                timeMinutes: meal.timeMinutes + 3
            )
        ]
    }
}
