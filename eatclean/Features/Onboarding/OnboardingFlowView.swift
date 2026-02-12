import SwiftUI

struct OnboardingFlowView: View {
    @EnvironmentObject private var appState: AppState
    @State private var step = 0

    @State private var name = ""
    @State private var goalType = "增肌"
    @State private var dietInput = "高蛋白,低糖"
    @State private var excludedInput = ""
    @State private var gender = "男"
    @State private var age = 28
    @State private var height = 175
    @State private var weight = 68
    @State private var weeklyDays = 4
    @State private var reminderTime = Date()

    private let goals = ["增肌", "减脂", "维持"]
    private let genders = ["男", "女"]
    private let trainingTypes = ["力量训练", "HIIT", "跑步", "游泳", "瑜伽"]

    var body: some View {
        NavigationView {
            ZStack {
                AppPalette.pageGradient.ignoresSafeArea()

                VStack(spacing: 16) {
                    header

                    Group {
                        switch step {
                        case 0: welcomeCard
                        case 1: basicCard
                        case 2: bodyCard
                        case 3: trainingCard
                        default: notificationCard
                        }
                    }
                    .transition(.move(edge: .trailing).combined(with: .opacity))

                    footer
                }
                .padding(16)
                .animation(.spring(response: 0.35, dampingFraction: 0.86), value: step)
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            let s = appState.settings
            name = s.userName
            goalType = s.goalType
            dietInput = s.dietPreferences.joined(separator: ",")
            excludedInput = s.excludedFoods.joined(separator: ",")
            gender = s.gender
            age = s.age
            height = s.height
            weight = s.weight
            weeklyDays = s.weeklyTrainingDays
            let parts = s.mealReminderTime.split(separator: ":")
            if parts.count == 2,
               let h = Int(parts[0]),
               let m = Int(parts[1]),
               let date = Calendar.current.date(bySettingHour: h, minute: m, second: 0, of: Date()) {
                reminderTime = date
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            HStack {
                Text("个性化设置")
                    .font(.system(size: 26, weight: .heavy))
                Spacer()
                Text("\(step + 1)/5")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(AppPalette.deepGreen)
            }
            ProgressView(value: Double(step + 1), total: 5)
                .tint(AppPalette.deepGreen)
        }
    }

    private var welcomeCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("吃得安心，不打乱训练计划")
                    .font(.system(size: 30, weight: .black))
                    .foregroundStyle(AppPalette.textPrimary)
                Text("我们会结合你的目标、训练频率和饮食偏好，生成每日推荐与替换方案。")
                    .foregroundStyle(AppPalette.textSecondary)
                ZStack(alignment: .bottomLeading) {
                    Image("onboarding_hero")
                        .resizable()
                        .scaledToFill()
                        .frame(height: 220)
                        .clipped()
                    LinearGradient(
                        colors: [Color.black.opacity(0.55), Color.clear],
                        startPoint: .bottom,
                        endPoint: .top
                    )
                    .frame(height: 220)
                    Text("菜单扫描 · 餐食记录 · AI 助手")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(14)
                }
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                HStack(spacing: 12) {
                    featureItem(icon: "restaurant", text: "扫描菜单")
                    featureItem(icon: "dumbbell.fill", text: "追踪宏量")
                    featureItem(icon: "sparkles", text: "智能建议")
                }
            }
        }
    }

    private func featureItem(icon: String, text: String) -> some View {
        VStack(spacing: 8) {
            Circle()
                .fill(AppPalette.primarySoft)
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(AppPalette.deepGreen)
                )
            Text(text)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppPalette.textSecondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var basicCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                AppSectionTitle(title: "基础偏好")
                TextField("昵称", text: $name)
                    .textFieldStyle(.roundedBorder)
                Picker("目标", selection: $goalType) {
                    ForEach(goals, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                TextField("饮食偏好（逗号分隔）", text: $dietInput)
                    .textFieldStyle(.roundedBorder)
                TextField("忌口（逗号分隔）", text: $excludedInput)
                    .textFieldStyle(.roundedBorder)
            }
        }
    }

    private var bodyCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                AppSectionTitle(title: "身体信息")
                Picker("性别", selection: $gender) {
                    ForEach(genders, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                Stepper("年龄: \(age)", value: $age, in: 12...80)
                Stepper("身高: \(height) cm", value: $height, in: 120...220)
                Stepper("体重: \(weight) kg", value: $weight, in: 30...180)
            }
        }
    }

    private var trainingCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                AppSectionTitle(title: "训练习惯")
                Stepper("每周训练天数: \(weeklyDays)", value: $weeklyDays, in: 0...7)

                Text("偏好训练类型")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppPalette.textSecondary)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], spacing: 8) {
                    ForEach(trainingTypes, id: \.self) { type in
                        let selected = appState.settings.trainingTypePreference.contains(type)
                        Button(type) {
                            toggleTraining(type)
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background(selected ? AppPalette.deepGreen : Color.black.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(selected ? .white : AppPalette.textPrimary)
                    }
                }
            }
        }
    }

    private var notificationCard: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                AppSectionTitle(title: "提醒与完成")
                DatePicker("默认饮食提醒", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact)
                Toggle("启用摇一摇快速扫描", isOn: Binding(
                    get: { appState.settings.shakeToScanEnabled },
                    set: { appState.settings.shakeToScanEnabled = $0 }
                ))
                Text("完成后会进入首页，可在“我的”里继续细化全部设置。")
                    .font(.footnote)
                    .foregroundStyle(AppPalette.textSecondary)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if step > 0 {
                Button("上一步") { step -= 1 }
                    .buttonStyle(AppSecondaryButtonStyle())
            }
            Button(step == 4 ? "完成" : "下一步") {
                if step == 4 { finish() } else { step += 1 }
            }
            .buttonStyle(AppPrimaryButtonStyle())
        }
    }

    private func finish() {
        appState.settings.userName = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "大胡子" : name
        appState.settings.goalType = goalType
        appState.settings.dietPreferences = split(dietInput)
        appState.settings.excludedFoods = split(excludedInput)
        appState.settings.gender = gender
        appState.settings.age = age
        appState.settings.height = height
        appState.settings.weight = weight
        appState.settings.weeklyTrainingDays = weeklyDays
        appState.settings.mealReminderTime = timeString(reminderTime)
        appState.settings.mealReminderEnabled = true
        appState.completeOnboarding()
    }

    private func split(_ text: String) -> [String] {
        text.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func timeString(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", c.hour ?? 8, c.minute ?? 0)
    }

    private func toggleTraining(_ type: String) {
        var current = appState.settings.trainingTypePreference
        if current.contains(type) {
            current.removeAll(where: { $0 == type })
        } else {
            current.append(type)
        }
        appState.settings.trainingTypePreference = current
    }
}
