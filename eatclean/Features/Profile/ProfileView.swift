import SwiftUI
import AuthenticationServices

struct ProfileView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme

    @State private var account = ""
    @State private var password = ""
    @State private var avatarImage: Image?

    @State private var userName = ""
    @State private var goalType = "减重"
    @State private var calorieTarget = 2400
    @State private var macroProtein = 160
    @State private var macroCarbs = 260
    @State private var macroFat = 70

    @State private var height = 175
    @State private var weight = 68
    @State private var age = 28
    @State private var gender = "男"
    @State private var activityLevel = "中等活动"
    @State private var trainingExperience = "中级"

    @State private var weeklyTrainingDays = 4
    @State private var cheatFrequency = 1
    @State private var preferredTrainingTime = "晚上"
    @State private var selectedTrainingTypes: Set<String> = []

    @State private var selectedDiets: Set<String> = []
    @State private var selectedAllergies: Set<String> = []
    @State private var otherAllergies = ""
    @State private var lateNightHabit = "偶尔"

    @State private var aiSuggestionStyle = "不近人情"
    @State private var reminderFrequency = 5.0
    @State private var dailyTipsEnabled = true
    @State private var dataUsageConsent = true

    @State private var planMode: PlanMode = .week
    @State private var trainDays: Set<String> = ["周一", "周二", "周三", "周四"]
    @State private var freeDays: Set<String> = ["周五"]
    @State private var todayWeightInput = "68"

    private let goalOptions = ["减脂", "增肌", "维持", "减重", "增重"]
    private let activityOptions = ["久坐", "轻活动", "中等活动", "高强度活动"]
    private let expOptions = ["新手", "中级", "高级"]
    private let trainingTimes = ["早上", "中午", "晚上"]
    private let trainingTypes = ["力量训练", "有氧", "HIIT", "体重训练"]
    private let dietOptions = ["高蛋白", "低碳", "低脂", "素食", "偏辣"]
    private let allergyOptions = ["坚果", "海鲜", "奶制品", "麸质", "花生", "鸡蛋", "大豆"]
    private let aiStyleOptions = ["严谨", "灵活", "亲近", "不近人情"]
    private let weekDays = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]

    var body: some View {
        NavigationView {
            ZStack {
                backgroundLayer.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        profileHeroCard
                        badgeHallCard
                        weightPlanCard
                        basicInfoCard
                        fitnessGoalCard
                        dietCard
                        aiCard
                        actionCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 236)
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                profileTopBar
            }
            .navigationBarHidden(true)
            .onAppear { loadFromState() }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var profileTopBar: some View {
        HStack {
            Spacer().frame(width: 42)
            Spacer()
            Text("我的设置")
                .font(.system(size: 22, weight: .black))
                .foregroundStyle(titleColor)
            Spacer()
            Button {} label: {
                ZStack {
                    Circle()
                        .fill(cardColor.opacity(colorScheme == .dark ? 0.90 : 0.96))
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(titleColor)
                }
                .frame(width: 42, height: 42)
                .overlay(Circle().stroke(colorScheme == .dark ? Color.white.opacity(0.12) : Color(hex: 0xDDE6F1), lineWidth: 1))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(
            Rectangle()
                .fill(colorScheme == .dark ? Color(hex: 0x0F1826).opacity(0.92) : Color(hex: 0xF8FAFC).opacity(0.94))
                .overlay(
                    Rectangle()
                        .fill(colorScheme == .dark ? Color.white.opacity(0.08) : Color(hex: 0xE3E8F0))
                        .frame(height: 0.5),
                    alignment: .bottom
                )
        )
    }

    private var backgroundLayer: some View {
        LinearGradient(
            colors: colorScheme == .dark
                ? [Color(hex: 0x0D141F), Color(hex: 0x121C2A)]
                : [Color(hex: 0xF6F8FB), Color(hex: 0xF3F6FA)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var cardColor: Color {
        colorScheme == .dark ? Color(hex: 0x172334) : Color.white
    }

    private var cardSubtle: Color {
        colorScheme == .dark ? Color(hex: 0x1E2D41) : Color(hex: 0xF7F9FD)
    }

    private var titleColor: Color {
        colorScheme == .dark ? Color(hex: 0xEAF2FF) : Color(hex: 0x1E2D45)
    }

    private var bodyColor: Color {
        colorScheme == .dark ? Color(hex: 0xB4C2D8) : Color(hex: 0x667085)
    }

    private var accent: Color { Color(hex: 0x37A9FF) }
    private var accentDeep: Color { Color(hex: 0x1F7FEF) }
    private var accentSoft: Color { colorScheme == .dark ? Color(hex: 0x1F3B59) : Color(hex: 0xE4F0FB) }

    private var loginCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                Text("登录账户")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(titleColor)
                TextField("账号", text: $account)
                    .textFieldStyle(.roundedBorder)
                SecureField("密码", text: $password)
                    .textFieldStyle(.roundedBorder)
                Button("登录") {
                    Task { await appState.login(account: account, password: password, isRegister: false) }
                }
                .buttonStyle(AppPrimaryButtonStyle())
                Button("注册") {
                    Task { await appState.login(account: account, password: password, isRegister: true) }
                }
                .buttonStyle(AppSecondaryButtonStyle())

                SignInWithAppleButton(.signIn) { request in
                    request.requestedScopes = [.fullName, .email]
                } onCompletion: { result in
                    handleAppleSignIn(result)
                }
                .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
                .frame(height: 46)
            }
        }
    }

    private var profileHeroCard: some View {
        card {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    avatar
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(userName)
                                .font(.system(size: 30, weight: .black))
                                .foregroundStyle(titleColor)
                            Spacer()
                            Text(appState.session.isLoggedIn ? "已登录" : "未登录")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(accentDeep)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(accentSoft, in: Capsule())
                                .overlay(Capsule().stroke(accent.opacity(0.40), lineWidth: 1))
                        }
                        Text("\(goalType) · \(trainingExperience) · \(activityLevel)")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(bodyColor)
                        HStack(spacing: 8) {
                            compactTag(icon: "bolt.fill", text: "训练 \(weeklyTrainingDays) 天/周")
                            compactTag(icon: "flame.fill", text: "\(calorieTarget) kcal")
                        }
                    }
                }
                HStack(spacing: 10) {
                    summaryPill(value: "\(weeklyTrainingDays)", label: "训练天数")
                    summaryPill(value: "\(cheatFrequency)", label: "放纵次数")
                    summaryPill(value: "\(selectedDiets.count)", label: "饮食偏好")
                }
            }
        }
    }

    private func compactTag(icon: String, text: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
            Text(text)
                .lineLimit(1)
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(accentDeep)
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(accentSoft, in: Capsule())
    }

    private func summaryPill(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(titleColor)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(bodyColor)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(cardSubtle, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.05), lineWidth: 1))
    }

    private var avatar: some View {
        Group {
            if let avatarImage {
                avatarImage.resizable().scaledToFill()
            } else {
                Image(appState.settings.gender == "女" ? "riceball_girl" : "riceball_boy")
                    .resizable().scaledToFill()
            }
        }
        .frame(width: 88, height: 88)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.45), lineWidth: 2))
    }

    private var badgeHallCard: some View {
        card {
            VStack(alignment: .leading, spacing: 10) {
                sectionTitle("徽章馆", subtitle: "你的成长里程碑")
                ScrollView(.horizontal, showsIndicators: false) {
                    ZStack(alignment: .topLeading) {
                        Capsule()
                            .fill(colorScheme == .dark ? Color.white.opacity(0.12) : Color(hex: 0xDCE5F0))
                            .frame(height: 3)
                            .padding(.top, 31)
                            .padding(.horizontal, 24)

                        HStack(spacing: 26) {
                            badgeItem(title: "初见元气", date: "02月11", image: "first", locked: false, highlight: true)
                            badgeItem(title: "等待解锁", date: "订阅解锁", image: "vip", locked: true, highlight: false)
                            badgeItem(title: "即将解锁", date: "持续打卡", image: "first", locked: true, highlight: false)
                        }
                        .padding(.horizontal, 8)
                    }
                }
            }
        }
    }

    private func badgeItem(title: String, date: String, image: String, locked: Bool, highlight: Bool) -> some View {
        VStack(spacing: 8) {
            Text(date)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(bodyColor)

            ZStack {
                Circle()
                    .fill((highlight ? accent : Color.gray).opacity(locked ? 0.18 : 0.22))
                    .frame(width: 18, height: 18)
                Circle()
                    .fill(locked ? cardSubtle : (highlight ? accent : Color(hex: 0x9CA3AF)))
                    .frame(width: 10, height: 10)
            }

            Image(image)
                .resizable()
                .scaledToFit()
                .frame(width: 152, height: 120)
                .opacity(locked ? 0.25 : 1)

            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(titleColor.opacity(locked ? 0.6 : 1))
        }
        .frame(width: 188)
        .padding(.vertical, 8)
    }

    private var weightPlanCard: some View {
        card {
            VStack(alignment: .leading, spacing: 14) {
                sectionTitle("体重计划", subtitle: "减重/增重曲线预览")

                HStack(spacing: 8) {
                    Text("目标曲线").font(.system(size: 16, weight: .bold)).foregroundStyle(titleColor)
                    Spacer()
                    ghostAction("调整计划", active: true)
                    ghostAction("重置计划", active: false)
                }

                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(cardSubtle)
                    .frame(height: 228)
                    .overlay {
                        let startDay = Calendar.current.startOfDay(for: Date())
                        WeightTrackView(
                            current: Double(weight),
                            target: goalType == "增重" ? Double(weight + 8) : max(38, Double(weight - 30)),
                            startDate: startDay,
                            targetDate: Calendar.current.date(byAdding: .day, value: planMode == .week ? 56 : 84, to: startDay) ?? startDay,
                            dark: colorScheme == .dark
                        )
                    }

                VStack(alignment: .leading, spacing: 8) {
                    Text("输入今日体重（kg)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(bodyColor)

                    HStack(spacing: 10) {
                        HStack {
                            TextField("0", text: $todayWeightInput)
                                .keyboardType(.numberPad)
                                .font(.system(size: 17, weight: .bold))
                            Spacer()
                            Text("kg")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(bodyColor)
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 52)
                        .background(cardSubtle, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.05), lineWidth: 1))

                        Button("保存") {
                            if let w = Int(todayWeightInput), w > 20, w < 300 { weight = w }
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 118, height: 52)
                        .background(
                            LinearGradient(
                                colors: [accent, accentDeep],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                        )
                        .shadow(color: accent.opacity(0.18), radius: 6, x: 0, y: 2)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("周期计划").font(.system(size: 24, weight: .black)).foregroundStyle(titleColor)
                    Text("按周或按月设置放纵日与锻炼日").font(.system(size: 14, weight: .medium)).foregroundStyle(bodyColor)
                    HStack(spacing: 8) {
                        modePill("按周", selected: planMode == .week) { planMode = .week }
                        modePill("按月", selected: planMode == .month) { planMode = .month }
                    }
                    Text("训练日").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                    chipGroup(items: weekDays, selected: trainDays, color: accent) { trainDays = $0 }
                    Text("放纵日").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                    chipGroup(items: weekDays, selected: freeDays, color: Color(hex: 0xF5A524)) { freeDays = $0 }
                }
            }
        }
    }

    private var basicInfoCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle("基本信息", subtitle: "更新你的基础身体数据与训练背景")
                HStack(spacing: 8) {
                    metricBox("身高", value: "\(height)", unit: "cm")
                    metricBox("体重", value: "\(weight)", unit: "kg")
                }
                metricBox("年龄", value: "\(age)", unit: "岁")

                Text("性别").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                singleChoice(items: ["男", "女"], selected: $gender)

                Text("活动水平").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                singleChoice(items: activityOptions, selected: $activityLevel)

                Text("训练经验").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                singleChoice(items: expOptions, selected: $trainingExperience)
            }
        }
    }

    private var fitnessGoalCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle("健身目标", subtitle: "决定你的训练节奏与训练偏好")

                Text("健身目标").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                singleChoice(items: goalOptions, selected: $goalType)

                Text("偏好训练时间").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                singleChoice(items: trainingTimes, selected: $preferredTrainingTime)

                Text("训练类型偏好").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                multiChoice(items: trainingTypes, selected: $selectedTrainingTypes)
            }
        }
    }

    private var dietCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle("饮食偏好与限制", subtitle: "让推荐更贴合你的饮食习惯")

                Text("饮食偏好").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                multiChoice(items: dietOptions, selected: $selectedDiets)

                Text("过敏源").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                multiChoice(items: allergyOptions, selected: $selectedAllergies)

                VStack(alignment: .leading, spacing: 6) {
                    Text("其他过敏源（可选，逗号分隔）")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(bodyColor)
                    TextField("例如：猪肉", text: $otherAllergies)
                        .font(.system(size: 18, weight: .semibold))
                        .padding(12)
                        .background(cardSubtle, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                metricBox("每日热量目标", value: "\(calorieTarget)", unit: "kcal")

                Text("宏量目标").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                HStack(spacing: 8) {
                    metricBox("蛋白", value: "\(macroProtein)", unit: "g")
                    metricBox("碳水", value: "\(macroCarbs)", unit: "g")
                    metricBox("脂肪", value: "\(macroFat)", unit: "g")
                }

                Text("晚间进食习惯").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                singleChoice(items: ["从不", "偶尔", "经常"], selected: $lateNightHabit)
            }
        }
    }

    private var aiCard: some View {
        card {
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle("大胡子个性化设置", subtitle: "调整大胡子提醒和建议方式")

                Text("大胡子建议风格").font(.system(size: 17, weight: .bold)).foregroundStyle(titleColor)
                singleChoice(items: aiStyleOptions, selected: $aiSuggestionStyle)

                toggleCard("启用行动提示", subtitle: "提醒使用应用内功能", isOn: $dailyTipsEnabled)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("提醒频率（次/天）")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(titleColor)
                        Spacer()
                        Text("\(Int(reminderFrequency))")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(accent.opacity(0.14), in: Capsule())
                    }
                    Slider(value: $reminderFrequency, in: 1...5, step: 1)
                        .tint(accent)
                }

                toggleCard("数据使用授权", subtitle: "允许大胡子记录并优化推荐", isOn: $dataUsageConsent)
            }
        }
    }

    private var actionCard: some View {
        card {
            VStack(spacing: 10) {
                Button("保存全部设置") {
                    saveToState()
                    Task { await appState.syncSettings() }
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity)
                .background(
                    LinearGradient(
                        colors: [accent, accentDeep],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )

                HStack(spacing: 10) {
                    Button("云端拉取") {
                        Task {
                            await appState.refreshSettingsFromServer()
                            loadFromState()
                        }
                    }
                    .buttonStyle(AppSecondaryButtonStyle())

                    Button("退出登录", role: .destructive) {
                        appState.logout()
                    }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xDC2626))
                    .padding(.vertical, 11)
                    .frame(maxWidth: .infinity)
                    .background(cardSubtle, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(hex: 0xF1C5C5), lineWidth: 1))
                }
            }
        }
    }

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(cardColor)
                .overlay(
                    LinearGradient(
                        colors: [Color.white.opacity(colorScheme == .dark ? 0.03 : 0.55), Color.clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                )
        )
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color(hex: 0xE2E7EF), lineWidth: 1))
        .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.18 : 0.028), radius: 6, x: 0, y: 3)
    }

    private func sectionTitle(_ title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 24, weight: .black))
                .foregroundStyle(titleColor)
            Text(subtitle)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(bodyColor)
        }
    }

    private func ghostAction(_ title: String, active: Bool) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(active ? accent : bodyColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background((active ? accentSoft : cardSubtle), in: Capsule())
            .overlay(Capsule().stroke(active ? accent.opacity(0.45) : Color.clear, lineWidth: 1))
    }

    private func modePill(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(selected ? accent : bodyColor)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .background((selected ? accentSoft : cardSubtle), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(selected ? accent.opacity(0.6) : Color.clear, lineWidth: 1.2))
        }
    }

    private func metricBox(_ title: String, value: String, unit: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(bodyColor)
            HStack(alignment: .lastTextBaseline) {
                Text(value)
                    .font(.system(size: 19, weight: .black))
                    .foregroundStyle(titleColor)
                Spacer()
                Text(unit)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(bodyColor)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity)
        .background(cardSubtle, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(colorScheme == .dark ? Color.white.opacity(0.06) : Color.black.opacity(0.05), lineWidth: 1))
    }

    private func infoInput(title: String, text: Binding<String>, suffix: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(bodyColor)
            HStack {
                TextField("0", text: text)
                    .keyboardType(.numberPad)
                    .font(.system(size: 20, weight: .bold))
                Text(suffix)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(bodyColor)
            }
            .padding(14)
            .background(cardSubtle, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func chipGroup(items: [String], selected: Set<String>, color: Color, onUpdate: @escaping (Set<String>) -> Void) -> some View {
        LazyVGrid(columns: chipColumns(for: items.count, minWidth: 76), alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                let isSelected = selected.contains(item)
                Button(item) {
                    var next = selected
                    if isSelected { next.remove(item) } else { next.insert(item) }
                    onUpdate(next)
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isSelected ? color : bodyColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .center)
                .background((isSelected ? color.opacity(0.16) : cardSubtle), in: Capsule())
                .overlay(Capsule().stroke(isSelected ? color.opacity(0.6) : Color.clear, lineWidth: 1.2))
            }
        }
    }

    private func singleChoice(items: [String], selected: Binding<String>) -> some View {
        LazyVGrid(columns: chipColumns(for: items.count, minWidth: 88), alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                let isSelected = selected.wrappedValue == item
                Button(item) { selected.wrappedValue = item }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(isSelected ? accentDeep : bodyColor)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .background((isSelected ? accentSoft : cardSubtle), in: Capsule())
                    .overlay(Capsule().stroke(isSelected ? accent.opacity(0.5) : Color.clear, lineWidth: 1.2))
            }
        }
    }

    private func multiChoice(items: [String], selected: Binding<Set<String>>) -> some View {
        LazyVGrid(columns: chipColumns(for: items.count, minWidth: 88), alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                let on = selected.wrappedValue.contains(item)
                Button(item) {
                    if on { selected.wrappedValue.remove(item) } else { selected.wrappedValue.insert(item) }
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(on ? accentDeep : bodyColor)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .center)
                .background((on ? accentSoft : cardSubtle), in: Capsule())
                .overlay(Capsule().stroke(on ? accent.opacity(0.5) : Color.clear, lineWidth: 1.2))
            }
        }
    }

    private func chipColumns(for count: Int, minWidth: CGFloat) -> [GridItem] {
        if count <= 2 {
            return Array(repeating: GridItem(.flexible(), spacing: 8), count: 2)
        }
        if count == 3 {
            return Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
        }
        if count <= 6 {
            return Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
        }
        return [GridItem(.adaptive(minimum: minWidth), spacing: 8, alignment: .leading)]
    }

    private func toggleCard(_ title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(titleColor)
                Text(subtitle)
                    .font(.system(size: 16))
                    .foregroundStyle(bodyColor)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(accent)
        }
        .padding(12)
        .background(cardSubtle, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func loadFromState() {
        let s = appState.settings
        userName = s.userName
        goalType = s.goalType
        calorieTarget = s.calorieTarget
        macroProtein = s.macroProtein
        macroCarbs = s.macroCarbs
        macroFat = s.macroFat

        height = s.height
        weight = s.weight
        age = s.age
        gender = s.gender
        activityLevel = s.activityLevel
        trainingExperience = s.trainingExperience
        preferredTrainingTime = s.preferredTrainingTime

        weeklyTrainingDays = s.weeklyTrainingDays
        cheatFrequency = s.cheatFrequency
        selectedTrainingTypes = Set(s.trainingTypePreference)

        selectedDiets = Set(s.dietPreferences)
        selectedAllergies = Set(s.excludedFoods.filter { allergyOptions.contains($0) })
        otherAllergies = s.excludedFoods.filter { !allergyOptions.contains($0) }.joined(separator: ",")

        aiSuggestionStyle = s.aiSuggestionStyle
        reminderFrequency = Double(s.reminderFrequency)
        dataUsageConsent = s.dataUsageConsent
        dailyTipsEnabled = s.dailyTipsEnabled

        todayWeightInput = "\(s.weight)"
        trainDays = Set(Array(weekDays.prefix(max(0, min(7, s.weeklyTrainingDays)))))
        freeDays = Set(Array(weekDays.prefix(max(0, min(7, s.cheatFrequency)))))
    }

    private func saveToState() {
        appState.settings.userName = userName
        appState.settings.goalType = goalType
        appState.settings.calorieTarget = calorieTarget
        appState.settings.macroProtein = macroProtein
        appState.settings.macroCarbs = macroCarbs
        appState.settings.macroFat = macroFat

        appState.settings.height = height
        appState.settings.weight = weight
        appState.settings.age = age
        appState.settings.gender = gender
        appState.settings.activityLevel = activityLevel
        appState.settings.trainingExperience = trainingExperience
        appState.settings.preferredTrainingTime = preferredTrainingTime

        appState.settings.weeklyTrainingDays = trainDays.count
        appState.settings.cheatFrequency = freeDays.count
        appState.settings.trainingTypePreference = Array(selectedTrainingTypes)

        var mergedExcluded = Array(selectedAllergies)
        let custom = otherAllergies
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        mergedExcluded.append(contentsOf: custom)

        appState.settings.dietPreferences = Array(selectedDiets)
        appState.settings.excludedFoods = mergedExcluded

        appState.settings.aiSuggestionStyle = aiSuggestionStyle
        appState.settings.reminderFrequency = Int(reminderFrequency)
        appState.settings.dataUsageConsent = dataUsageConsent
        appState.settings.dailyTipsEnabled = dailyTipsEnabled
    }

    private func handleAppleSignIn(_ result: Result<ASAuthorization, any Error>) {
        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                  let tokenData = credential.identityToken,
                  let token = String(data: tokenData, encoding: .utf8) else {
                appState.errorMessage = "Apple 登录失败：无法解析身份令牌"
                return
            }
            Task {
                await appState.loginWithApple(identityToken: token, userIdentifier: credential.user)
            }
        case .failure(let error):
            appState.errorMessage = error.localizedDescription
        }
    }
}

private enum PlanMode: String, CaseIterable {
    case week
    case month
}

private struct WeightTrackView: View {
    let current: Double
    let target: Double
    let startDate: Date
    let targetDate: Date
    let dark: Bool
    @State private var drawProgress: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let start = CGPoint(x: 44, y: geo.size.height * 0.42)
            let end = CGPoint(x: geo.size.width - 44, y: geo.size.height * 0.76)

            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(dark ? Color(hex: 0x1A2738) : Color.white)

                curvePath(in: geo.size)
                    .stroke(Color.gray.opacity(dark ? 0.35 : 0.16), style: StrokeStyle(lineWidth: 9, lineCap: .round))

                curvePath(in: geo.size)
                    .trim(from: 0, to: drawProgress)
                    .stroke(
                        LinearGradient(
                            colors: [Color.red, Color.orange, Color.yellow, Color(hex: 0x84CC16), Color(hex: 0x22C55E)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 9, lineCap: .round)
                    )

                marker(point: start, value: "\(String(format: "%.1f", current)) kg", tag: "开始", date: dateLabel(startDate), color: Color(hex: 0xFF4D4F), alignLeft: true)
                    .opacity(drawProgress < 0.1 ? 0 : 1)

                marker(point: end, value: "\(String(format: "%.1f", target)) kg", tag: "目标", date: dateLabel(targetDate), color: Color(hex: 0x67C23A), alignLeft: false)
                    .opacity(drawProgress < 0.72 ? 0 : 1)
            }
            .contentShape(Rectangle())
            .onTapGesture { playAnimation() }
            .onAppear { playAnimation() }
            .onChange(of: current) { _ in playAnimation() }
            .onChange(of: target) { _ in playAnimation() }
            .onChange(of: targetDate) { _ in playAnimation() }
        }
    }

    private func curvePath(in size: CGSize) -> Path {
        let start = CGPoint(x: 44, y: size.height * 0.42)
        let end = CGPoint(x: size.width - 44, y: size.height * 0.76)
        let daySpan = max(1, Calendar.current.dateComponents([.day], from: startDate, to: targetDate).day ?? 1)
        let delta = abs(current - target)
        let slope = delta / Double(daySpan)

        // 弯曲幅度：体重差越大且目标时间越短，曲线越弯；反之更平缓
        let bend = max(0.07, min(0.30, 0.11 + (delta / 80.0) + (slope * 4.2)))
        let c1 = CGPoint(x: size.width * 0.35, y: size.height * (0.34 - bend * 0.35))
        let c2 = CGPoint(x: size.width * 0.64, y: size.height * (0.86 + bend * 0.45))

        var p = Path()
        p.move(to: start)
        p.addCurve(to: end, control1: c1, control2: c2)
        return p
    }

    private func marker(point: CGPoint, value: String, tag: String, date: String, color: Color, alignLeft: Bool) -> some View {
        ZStack {
            Circle().stroke(color.opacity(0.30), lineWidth: 8).frame(width: 30, height: 30).position(point)
            Circle().fill(color).frame(width: 14, height: 14).position(point)

            VStack(spacing: 4) {
                Text(date)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(color)
                Text(value)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(color)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background((dark ? Color(hex: 0x0F1B2C) : Color.white), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(color.opacity(0.30), lineWidth: 1))
                    .shadow(color: Color.black.opacity(dark ? 0.18 : 0.08), radius: 6, x: 0, y: 3)
                Text(tag)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(dark ? Color(hex: 0xBBC8DA) : Color(hex: 0x6B7280))
            }
            .position(
                x: alignLeft ? point.x + 24 : point.x - 24,
                y: point.y - 56
            )
        }
    }

    private func playAnimation() {
        drawProgress = 0
        withAnimation(.easeInOut(duration: 1.25)) {
            drawProgress = 1
        }
    }

    private func dateLabel(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月dd"
        return f.string(from: date)
    }
}
