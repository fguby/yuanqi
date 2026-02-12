import SwiftUI

struct OnboardingFlowView: View {
    enum Step: Int, CaseIterable {
        case goalPlan
        case height
        case weight
        case identity
        case diet
        case disease
        case trainingAI
        case theme
        case done

        var title: String {
            switch self {
            case .goalPlan: return "目标计划"
            case .height: return "身高设置"
            case .weight: return "体重设置"
            case .identity: return "昵称与生日"
            case .diet: return "饮食偏好"
            case .disease: return "健康史"
            case .trainingAI: return "训练与大胡子"
            case .theme: return "主题选择"
            case .done: return "准备完成"
            }
        }
    }

    enum WeightUnit: String {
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
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.colorScheme) private var colorScheme

    @State private var stepIndex = 0

    @State private var selectedGoal = "科学减脂"
    @State private var selectedPace = "标准"

    @State private var heightCm: Double = 175

    @State private var weightUnit: WeightUnit = .kg
    @State private var weightKg: Double = 68

    @State private var userName = ""
    @State private var selectedGender = "男"
    @State private var birthYear = 1998
    @State private var birthMonth = 1

    @State private var selectedDietHabits: Set<String> = ["高蛋白"]
    @State private var excludedFoodsInput = ""
    @State private var selectedAllergies: Set<String> = []
    @State private var customAllergyInput = ""

    @State private var selectedDiseases: Set<String> = []
    @State private var customDiseaseInput = ""

    @State private var selectedActivityLevel = "中等活动"
    @State private var selectedTrainingExp = "中级"
    @State private var selectedTrainingTime = "晚上"
    @State private var selectedTrainingTypes: Set<String> = ["力量训练"]
    @State private var selectedAIStyle = "亲近"
    @State private var reminderFrequency = 2.0
    @State private var dataUsageConsent = true
    @State private var dailyTipsEnabled = true

    @State private var selectedThemeAccent: ThemeAccent = .blue
    @State private var selectedThemeAppearance: ThemeAppearance = .system
    @State private var trainingCompareAnimated = false

    private let goals = ["健康维持", "科学减脂", "增肌塑形", "体重管理"]
    private let paces = ["温和", "标准", "积极"]
    private let dietHabits = ["高蛋白", "低碳", "低脂", "素食", "清淡", "偏辣", "地中海", "控糖"]
    private let allergies = ["坚果", "海鲜", "奶制品", "麸质", "鸡蛋", "花生", "大豆", "芒果"]
    private let diseases = ["高血压", "高血脂", "脂肪肝", "胆囊结石", "高尿酸/痛风", "糖尿病前期", "胃炎", "甲状腺问题", "无明显病史"]

    private let activityLevels = ["久坐", "轻活动", "中等活动", "高强度活动"]
    private let trainingExps = ["新手", "中级", "高级"]
    private let trainingTimes = ["早上", "中午", "晚上"]
    private let trainingTypes = ["力量训练", "有氧", "HIIT", "体重训练"]
    private let aiStyles = ["严谨", "灵活", "亲近", "不近人情"]

    private var currentStep: Step {
        Step(rawValue: stepIndex) ?? .goalPlan
    }

    private var isDark: Bool {
        colorScheme == .dark
    }

    private var textPrimary: Color {
        AppPalette.themedTextPrimary(for: colorScheme)
    }

    private var textSecondary: Color {
        AppPalette.themedTextSecondary(for: colorScheme)
    }

    private var textTertiary: Color {
        AppPalette.themedTextTertiary(for: colorScheme)
    }

    private var previewIsDark: Bool {
        selectedThemeAppearance == .dark || (selectedThemeAppearance == .system && isDark)
    }

    private var progress: Double {
        Double(stepIndex + 1) / Double(Step.allCases.count)
    }

    private var showInlineContinueButton: Bool {
        currentStep == .height || currentStep == .weight || currentStep == .done
    }

    private var showBottomFooter: Bool {
        !showInlineContinueButton
    }

    private var canMoveForward: Bool {
        switch currentStep {
        case .identity:
            return !userName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .diet:
            return !selectedDietHabits.isEmpty
        case .trainingAI:
            return !selectedTrainingTypes.isEmpty
        default:
            return true
        }
    }

    private var displayWeight: Double {
        weightUnit == .kg ? weightKg : weightKg * 2.2046226218
    }

    private var displayWeightBinding: Binding<Double> {
        Binding<Double>(
            get: { displayWeight },
            set: { newValue in
                if weightUnit == .kg {
                    weightKg = max(30, min(180, newValue))
                } else {
                    weightKg = max(30, min(180, newValue / 2.2046226218))
                }
            }
        )
    }

    private var bmi: Double {
        let meters = max(120.0, heightCm) / 100.0
        return weightKg / (meters * meters)
    }

    private var bmiSummary: (text: String, color: Color) {
        switch bmi {
        case ..<18.5: return ("偏瘦", Color(hex: 0x2EA8FF))
        case 18.5..<25: return ("正常", Color(hex: 0x22C55E))
        case 25..<30: return ("超重", Color(hex: 0xF59E0B))
        case 30..<35: return ("肥胖", Color(hex: 0xEF4444))
        default: return ("重度肥胖", Color(hex: 0xB91C1C))
        }
    }

    private var ageValue: Int {
        let currentYear = Calendar.current.component(.year, from: Date())
        return max(12, currentYear - birthYear)
    }

    private var years: [Int] {
        let currentYear = Calendar.current.component(.year, from: Date())
        let maxYear = max(1950, currentYear - 12)
        return Array(1950...maxYear).reversed()
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppPalette.themedPageGradient(for: colorScheme).ignoresSafeArea()

                VStack(spacing: 12) {
                    header

                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 12) {
                            stepContent
                                .foregroundStyle(textPrimary)
                            if showInlineContinueButton {
                                inlineContinueButton
                            }
                            Color.clear.frame(height: showBottomFooter ? 0 : 22)
                        }
                        .padding(.horizontal, 4)
                        .padding(.bottom, 16)
                    }

                    if showBottomFooter {
                        footer
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            loadFromState()
            applyThemePreview()
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    if stepIndex > 0 {
                        stepIndex -= 1
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(stepIndex == 0 ? textTertiary : AppPalette.deepGreen)
                        .frame(width: 38, height: 38)
                        .background(AppPalette.themedCardBackground(for: colorScheme).opacity(0.92), in: Circle())
                        .overlay(Circle().stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))
                }
                .disabled(stepIndex == 0)

                VStack(alignment: .leading, spacing: 2) {
                    Text(currentStep.title)
                        .font(.system(size: 24, weight: .black))
                    Text("第 \(stepIndex + 1) / \(Step.allCases.count) 步")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(textSecondary)
                }
                Spacer()
            }

            ProgressView(value: progress)
                .tint(AppPalette.deepGreen)
                .scaleEffect(x: 1, y: 1.4, anchor: .center)
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case .goalPlan:
            goalPlanStep
        case .height:
            heightStep
        case .weight:
            weightStep
        case .identity:
            identityStep
        case .diet:
            dietStep
        case .disease:
            diseaseStep
        case .trainingAI:
            trainingAIStep
        case .theme:
            themeStep
        case .done:
            doneStep
        }
    }

    private var goalPlanStep: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(selectedThemeAccent.secondary)
                        Text("开始构建你的专属计划")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(textSecondary)
                    }
                    Text("你想优先实现哪种状态？")
                        .font(.system(size: 24, weight: .black))
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(Array(goals), id: \.self) { goal in
                        goalOptionButton(goal)
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("你的节奏")
                        .font(.system(size: 17, weight: .bold))
                    HStack(spacing: 8) {
                        ForEach(Array(paces), id: \.self) { pace in
                            pacePill(pace)
                        }
                    }
                }
            }
        }
    }

    private func pacePill(_ pace: String) -> some View {
        let selected = selectedPace == pace
        return Button {
            selectedPace = pace
        } label: {
                Text(pace)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(selected ? .white : textSecondary)
                    .padding(.horizontal, 16)
                    .frame(height: 38)
                    .background(
                        Capsule()
                            .fill(selected ? AnyShapeStyle(AppPalette.primaryHeroGradient) : AnyShapeStyle(AppPalette.themedCardAltBackground(for: colorScheme)))
                    )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func goalOptionButton(_ goal: String) -> some View {
        let selected = selectedGoal == goal
        return Button {
            withAnimation(.easeOut(duration: 0.18)) {
                selectedGoal = goal
            }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: goalIcon(goal))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(selected ? .white : goalTint(goal))
                    Spacer()
                }
                Text(goal)
                    .font(.system(size: 17, weight: .bold))
                Text(goalHint(goal))
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(2)
            }
            .foregroundStyle(selected ? .white : textPrimary)
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 90, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(selected ? AnyShapeStyle(AppPalette.primaryHeroGradient) : AnyShapeStyle(AppPalette.themedCardAltBackground(for: colorScheme)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(selected ? Color.white.opacity(0.65) : AppPalette.themedBorder(for: colorScheme), lineWidth: 1)
            )
            .shadow(color: selected ? AppPalette.green.opacity(0.22) : Color.clear, radius: 10, x: 0, y: 6)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var heightStep: some View {
        AppCard {
            VStack(spacing: 10) {
                Text("\(Int(heightCm)) cm")
                    .font(.system(size: 48, weight: .black, design: .rounded))
                    .foregroundStyle(textPrimary)

                Text("拖动右侧卡尺，人物会逐步上移并完整展示")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(textSecondary)

                heightScene
                    .frame(height: 500)
            }
        }
    }

    private var weightStep: some View {
        AppCard {
            VStack(spacing: 14) {
                Image("tizhong")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 140)

                HStack(spacing: 0) {
                    weightUnitButton(.kg)
                    weightUnitButton(.lbs)
                }
                .padding(4)
                .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .frame(width: 210)

                Text(String(format: "%.1f %@", displayWeight, weightUnit.title))
                    .font(.system(size: 56, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: 0x2085F0))

                HStack(spacing: 6) {
                    Text("BMI")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(textSecondary)
                    Text(String(format: "%.1f", bmi))
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundStyle(Color(hex: 0x2085F0))
                    Text(bmiSummary.text)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(bmiSummary.color)
                }

                bmiColorCard

                OnboardingWeightRuler(value: displayWeight)
                    .frame(height: 54)

                Slider(value: displayWeightBinding, in: weightUnit.range, step: 0.1)
                    .tint(AppPalette.green)

                Text("根据你的身高 \(Int(heightCm))cm 自动评估体重区间")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(textSecondary)
            }
        }
    }

    private func weightUnitButton(_ target: WeightUnit) -> some View {
        let selected = weightUnit == target
        return Button {
            weightUnit = target
        } label: {
            Text(target.title)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(selected ? .white : textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(selected ? AnyShapeStyle(AppPalette.primaryHeroGradient) : AnyShapeStyle(Color.clear))
                )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var bmiColorCard: some View {
        let minValue = 15.0
        let maxValue = 40.0
        let normalized = CGFloat(max(0.0, min(1.0, (bmi - minValue) / (maxValue - minValue))))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("BMI 区间")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(textSecondary)
                Spacer()
                Text("\(bmiSummary.text)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(bmiSummary.color)
            }

            GeometryReader { geo in
                let width = geo.size.width
                let indicatorX = width * normalized
                ZStack(alignment: .leading) {
                    HStack(spacing: 0) {
                        Rectangle().fill(Color(hex: 0x42A5FF)).frame(maxWidth: .infinity)
                        Rectangle().fill(Color(hex: 0x26C35B)).frame(maxWidth: .infinity)
                        Rectangle().fill(Color(hex: 0xF6BE2B)).frame(maxWidth: .infinity)
                        Rectangle().fill(Color(hex: 0xF08327)).frame(maxWidth: .infinity)
                        Rectangle().fill(Color(hex: 0xDD3D3D)).frame(maxWidth: .infinity)
                    }
                    .frame(height: 10)
                    .clipShape(Capsule())

                    Circle()
                        .fill(Color.white)
                        .frame(width: 16, height: 16)
                        .overlay(Circle().stroke(Color(hex: 0x1D2A44), lineWidth: 2))
                        .position(x: indicatorX, y: 5)
                }
            }
            .frame(height: 16)

            HStack {
                Text("偏瘦")
                Spacer()
                Text("正常")
                Spacer()
                Text("超重")
                Spacer()
                Text("肥胖")
                Spacer()
                Text("重度")
            }
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(textSecondary)
        }
        .padding(12)
        .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))
    }

    private func genderOption(image: String, title: String, value: String) -> some View {
        let selected = selectedGender == value
        return Button {
            selectedGender = value
        } label: {
            VStack(spacing: 6) {
                Image(image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 64)
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(selected ? .white : textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(selected ? AnyShapeStyle(AppPalette.primaryHeroGradient) : AnyShapeStyle(AppPalette.themedCardAltBackground(for: colorScheme)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(selected ? Color.white.opacity(0.55) : AppPalette.themedBorder(for: colorScheme), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var identityStep: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("怎么称呼你？")
                    .font(.system(size: 22, weight: .black))

                Text("性别")
                    .font(.system(size: 17, weight: .bold))
                HStack(spacing: 10) {
                    genderOption(image: "riceball_boy", title: "男", value: "男")
                    genderOption(image: "riceball_girl", title: "女", value: "女")
                }

                TextField("输入你的昵称", text: $userName)
                    .font(.system(size: 18, weight: .semibold))
                    .padding(.horizontal, 14)
                    .frame(height: 50)
                    .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))

                Text("出生年月")
                    .font(.system(size: 17, weight: .bold))

                HStack(spacing: 12) {
                    Picker("年", selection: $birthYear) {
                        ForEach(years, id: \.self) { y in
                            Text("\(y)年").tag(y)
                        }
                }
                .pickerStyle(.wheel)
                .frame(maxWidth: .infinity)
                .frame(height: 136)

                    Picker("月", selection: $birthMonth) {
                        ForEach(1...12, id: \.self) { m in
                            Text("\(m)月").tag(m)
                        }
                }
                .pickerStyle(.wheel)
                .frame(width: 120)
                .frame(height: 136)
            }
            .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))

                HStack(spacing: 8) {
                    Text("年龄")
                        .font(.system(size: 16, weight: .semibold))
                    Text("\(ageValue)")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundStyle(AppPalette.deepGreen)
                    Text("岁")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(textSecondary)
                }
            }
        }
    }

    private var dietStep: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("饮食习惯与偏好")
                    .font(.system(size: 22, weight: .black))

                Text("饮食偏好")
                    .font(.system(size: 17, weight: .bold))
                wrapChips(items: dietHabits, selected: $selectedDietHabits)

                Text("常见过敏原")
                    .font(.system(size: 17, weight: .bold))
                wrapChips(items: allergies, selected: $selectedAllergies)

                VStack(alignment: .leading, spacing: 6) {
                    Text("不吃的食物（逗号分隔）")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(textSecondary)
                    TextField("例如：猪肉, 香菜", text: $excludedFoodsInput)
                        .padding(.horizontal, 12)
                        .frame(height: 46)
                        .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("其他过敏源")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(textSecondary)
                    TextField("例如：芒果", text: $customAllergyInput)
                        .padding(.horizontal, 12)
                        .frame(height: 46)
                        .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))
                }
            }
        }
    }

    private var diseaseStep: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("疾病史（可选）")
                    .font(.system(size: 22, weight: .black))

                Text("我们会据此调整饮食与训练建议强度")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(textSecondary)

                wrapChips(items: diseases, selected: $selectedDiseases)

                VStack(alignment: .leading, spacing: 6) {
                    Text("其他疾病补充（逗号分隔）")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(textSecondary)
                    TextField("例如：轻度贫血, 偏头痛", text: $customDiseaseInput)
                        .padding(.horizontal, 12)
                        .frame(height: 46)
                        .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))
                }
            }
        }
    }

    private var trainingAIStep: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("训练与大胡子偏好")
                    .font(.system(size: 22, weight: .black))

                VStack(spacing: 12) {
                    compareCard(
                        image: "bearded_workout_before",
                        title: "健身前",
                        subtitle: "基础状态：先把习惯建立起来",
                        delay: 0.0
                    )
                    compareCard(
                        image: "dahuzi_shengao",
                        title: "健身后",
                        subtitle: "进阶形态：训练与饮食开始协同",
                        delay: 0.08
                    )
                }
                .overlay(alignment: .bottom) {
                    Text("同一个大胡子：周一立 Flag，三周后真坚持")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(textSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppPalette.themedCardAltBackground(for: colorScheme), in: Capsule())
                        .offset(y: 12)
                }
                .padding(.bottom, 12)

                Text("活动水平")
                    .font(.system(size: 16, weight: .bold))
                singleChoiceRow(items: activityLevels, selected: $selectedActivityLevel)

                Text("训练经验")
                    .font(.system(size: 16, weight: .bold))
                singleChoiceRow(items: trainingExps, selected: $selectedTrainingExp)

                Text("偏好训练时间")
                    .font(.system(size: 16, weight: .bold))
                singleChoiceRow(items: trainingTimes, selected: $selectedTrainingTime)

                Text("训练类型偏好")
                    .font(.system(size: 16, weight: .bold))
                wrapChips(items: trainingTypes, selected: $selectedTrainingTypes)

                Text("大胡子建议风格")
                    .font(.system(size: 16, weight: .bold))
                singleChoiceRow(items: aiStyles, selected: $selectedAIStyle)

                VStack(alignment: .leading, spacing: 6) {
                    Text("提醒频率：\(Int(reminderFrequency)) 次/天")
                        .font(.system(size: 14, weight: .bold))
                    Slider(value: $reminderFrequency, in: 1...8, step: 1)
                        .tint(AppPalette.deepGreen)
                }

                Toggle("允许大胡子使用你的记录优化建议", isOn: $dataUsageConsent)
                Toggle("启用每日健康提醒", isOn: $dailyTipsEnabled)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.46, dampingFraction: 0.86)) {
                trainingCompareAnimated = true
            }
        }
        .onDisappear {
            trainingCompareAnimated = false
        }
    }

    private func compareCard(image: String, title: String, subtitle: String, delay: Double) -> some View {
        VStack(spacing: 8) {
            Image(image)
                .resizable()
                .scaledToFit()
                .frame(height: 180)
            Text(title)
                .font(.system(size: 20, weight: .black))
            Text(subtitle)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppPalette.themedBorder(for: colorScheme), lineWidth: 1))
        .shadow(color: Color(hex: 0x1F7FEF).opacity(0.08), radius: 10, x: 0, y: 6)
        .opacity(trainingCompareAnimated ? 1 : 0)
        .offset(y: trainingCompareAnimated ? 0 : 24)
        .animation(.spring(response: 0.46, dampingFraction: 0.86).delay(delay), value: trainingCompareAnimated)
    }

    private var themeStep: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("选择你喜欢的视觉主题")
                    .font(.system(size: 22, weight: .black))

                VStack(alignment: .leading, spacing: 8) {
                    Text("主色")
                        .font(.system(size: 16, weight: .bold))
                    HStack(spacing: 10) {
                        ForEach(ThemeAccent.allCases, id: \.self) { accent in
                            themeAccentButton(accent)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("显示模式")
                        .font(.system(size: 16, weight: .bold))
                    HStack(spacing: 8) {
                        ForEach(ThemeAppearance.allCases, id: \.self) { mode in
                            themeModeButton(mode)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("实时预览")
                        .font(.system(size: 16, weight: .bold))
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(
                                previewIsDark
                                    ? LinearGradient(
                                        colors: [Color(hex: 0x0E1A2A), Color(hex: 0x16263A), Color(hex: 0x0E1A2A)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    : LinearGradient(
                                        colors: [
                                            selectedThemeAccent.pageStart,
                                            selectedThemeAccent.pageMiddle,
                                            selectedThemeAccent.pageEnd
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                            )

                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(selectedThemeAccent.primary)
                                    .frame(width: 34, height: 34)
                                    .overlay(Image(systemName: "leaf.fill").font(.system(size: 15, weight: .bold)).foregroundStyle(.white))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("元气食光")
                                        .font(.system(size: 16, weight: .black))
                                        .foregroundStyle(previewIsDark ? Color(hex: 0xE7F1FF) : Color(hex: 0x13243E))
                                    Text("主题实时生效")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(previewIsDark ? Color(hex: 0x8FA8C6) : Color(hex: 0x607A98))
                                }
                                Spacer()
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [selectedThemeAccent.primary, selectedThemeAccent.secondary],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: 74, height: 28)
                                    .overlay(
                                        Text("应用")
                                            .font(.system(size: 12, weight: .bold))
                                            .foregroundStyle(.white)
                                    )
                            }

                            HStack(spacing: 8) {
                                previewMetric(value: "1491", title: "可吃热量")
                                previewMetric(value: "82.0", title: "当前体重")
                                previewMetric(value: "400", title: "饮水 ml")
                            }

                            HStack(spacing: 8) {
                                Capsule()
                                    .fill(previewIsDark ? Color.white.opacity(0.12) : Color.white.opacity(0.78))
                                    .frame(height: 30)
                                    .overlay(
                                        HStack(spacing: 4) {
                                            Image(systemName: "house.fill")
                                            Text("首页")
                                        }
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(selectedThemeAccent.secondary)
                                    )
                                Spacer()
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [selectedThemeAccent.primary, selectedThemeAccent.secondary],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 34, height: 34)
                                    .overlay(Image(systemName: "camera.fill").font(.system(size: 14, weight: .bold)).foregroundStyle(.white))
                            }
                        }
                        .padding(14)
                    }
                    .frame(height: 180)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(previewIsDark ? Color.white.opacity(0.15) : Color(hex: 0xDCE7F6), lineWidth: 1))
                    .shadow(color: selectedThemeAccent.primary.opacity(0.18), radius: 14, x: 0, y: 8)
                }
            }
        }
    }

    private func previewMetric(value: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 15, weight: .black, design: .rounded))
                .foregroundStyle(previewIsDark ? Color(hex: 0xE7F1FF) : Color(hex: 0x13243E))
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(previewIsDark ? Color(hex: 0x9AB0CA) : Color(hex: 0x6C819B))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background((previewIsDark ? Color.white.opacity(0.10) : Color.white.opacity(0.78)), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(previewIsDark ? Color.white.opacity(0.14) : Color.white.opacity(0.6), lineWidth: 1))
    }

    private func themeAccentButton(_ accent: ThemeAccent) -> some View {
        let selected = selectedThemeAccent == accent
        return Button {
            selectedThemeAccent = accent
            applyThemePreview()
        } label: {
            VStack(spacing: 7) {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [accent.primary, accent.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 42, height: 42)
                    .overlay(
                        Circle()
                            .stroke(selected ? Color(hex: 0x0F172A) : Color.clear, lineWidth: 2)
                    )
                Text(accent.title)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(selected ? accent.secondary : textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(selected ? accent.soft.opacity(isDark ? 0.3 : 1.0) : AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func themeModeButton(_ mode: ThemeAppearance) -> some View {
        let selected = selectedThemeAppearance == mode
        return Button {
            selectedThemeAppearance = mode
            applyThemePreview()
        } label: {
            Text(mode.title)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(selected ? .white : textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(
                            selected
                                ? LinearGradient(
                                    colors: [selectedThemeAccent.primary, selectedThemeAccent.secondary],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                                : LinearGradient(
                                    colors: [AppPalette.themedCardAltBackground(for: colorScheme), AppPalette.themedCardAltBackground(for: colorScheme)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                        )
                )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var doneStep: some View {
        AppCard {
            VStack(spacing: 14) {
                Image("onboarding_hero")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                Text("欢迎来到元气食光")
                    .font(.system(size: 30, weight: .black))

                Text("你的专属设置已就绪，点击下方按钮立即开始。")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(textSecondary)

                VStack(alignment: .leading, spacing: 6) {
                    summaryRow("目标", selectedGoal)
                    summaryRow("节奏", selectedPace)
                    summaryRow("身高/体重", "\(Int(heightCm))cm / \(Int(round(weightKg)))kg")
                    summaryRow("主题", "\(selectedThemeAccent.title) · \(selectedThemeAppearance.title)")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(AppPalette.themedCardAltBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private func summaryRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(textPrimary)
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            if stepIndex > 0 {
                Button("上一步") {
                    stepIndex -= 1
                }
                .buttonStyle(AppSecondaryButtonStyle())
            }

            Button(stepIndex == Step.allCases.count - 1 ? "欢迎使用" : "下一步") {
                if stepIndex == Step.allCases.count - 1 {
                    finishOnboarding()
                } else {
                    stepIndex += 1
                }
            }
            .buttonStyle(AppPrimaryButtonStyle())
            .disabled(!canMoveForward)
            .opacity(canMoveForward ? 1 : 0.55)
        }
        .padding(.bottom, 10)
    }

    private var inlineContinueButton: some View {
        Button(currentStep == .done ? "欢迎使用" : "继续") {
            if currentStep == .done {
                finishOnboarding()
            } else {
                stepIndex = min(Step.allCases.count - 1, stepIndex + 1)
            }
        }
        .buttonStyle(AppPrimaryButtonStyle())
        .disabled(!canMoveForward)
        .opacity(canMoveForward ? 1 : 0.55)
        .padding(.horizontal, 4)
        .padding(.top, 6)
    }

    private func wrapChips(items: [String], selected: Binding<Set<String>>) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 8)], spacing: 8) {
            ForEach(Array(items), id: \.self) { item in
                chipButton(item: item, selected: selected)
            }
        }
    }

    private func singleChoiceRow(items: [String], selected: Binding<String>) -> some View {
        HStack(spacing: 8) {
            ForEach(Array(items), id: \.self) { item in
                singleChoiceButton(item: item, selected: selected)
            }
        }
    }

    private func chipButton(item: String, selected: Binding<Set<String>>) -> some View {
        let isSelected = selected.wrappedValue.contains(item)
        return Button {
            if item == "无明显病史" {
                if isSelected {
                    selected.wrappedValue.remove(item)
                } else {
                    selected.wrappedValue = [item]
                }
            } else {
                selected.wrappedValue.remove("无明显病史")
                if isSelected {
                    selected.wrappedValue.remove(item)
                } else {
                    selected.wrappedValue.insert(item)
                }
            }
        } label: {
            Text(item)
                .font(.system(size: 14, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(isSelected ? .white : textSecondary)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(
                    Capsule()
                        .fill(isSelected ? AnyShapeStyle(AppPalette.primaryHeroGradient) : AnyShapeStyle(AppPalette.themedCardAltBackground(for: colorScheme)))
                )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func singleChoiceButton(item: String, selected: Binding<String>) -> some View {
        let isSelected = selected.wrappedValue == item
        return Button {
            selected.wrappedValue = item
        } label: {
            Text(item)
                .font(.system(size: 14, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(isSelected ? .white : textSecondary)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isSelected ? AnyShapeStyle(AppPalette.primaryHeroGradient) : AnyShapeStyle(AppPalette.themedCardAltBackground(for: colorScheme)))
                )
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var heightScene: some View {
        GeometryReader { geo in
            let normalized = CGFloat(max(0, min(1, (heightCm - 120) / 110)))
            let avatarWidth = min(geo.size.width * 0.62, 300)
            let avatarHeight = geo.size.height * 0.84
            let avatarYOffset = 70 - normalized * 104
            let avatarTopY = geo.size.height - 24 - avatarHeight + avatarYOffset
            let markerY = max(16, min(geo.size.height - 22, avatarTopY - 10))
            let revealFactor = CGFloat(0.52) + normalized * CGFloat(0.48)

            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: CGPoint(x: 24, y: markerY))
                    path.addLine(to: CGPoint(x: geo.size.width - 72, y: markerY))
                }
                .stroke(Color(hex: 0x2C8FF6), style: StrokeStyle(lineWidth: 3, lineCap: .round))

                Text("\(Int(heightCm)) cm")
                    .font(.system(size: 21, weight: .black, design: .rounded))
                    .foregroundStyle(textPrimary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(AppPalette.themedCardBackground(for: colorScheme).opacity(0.92), in: Capsule())
                    .position(x: 98, y: markerY - 21)

                VStack {
                    Spacer(minLength: 0)
                    Image("dahuzi_shengao")
                        .resizable()
                        .scaledToFit()
                        .frame(width: avatarWidth, height: avatarHeight, alignment: .bottom)
                        .mask(
                            VStack(spacing: 0) {
                                Rectangle()
                                    .frame(height: avatarHeight * revealFactor)
                                Spacer(minLength: 0)
                            }
                            .frame(width: avatarWidth, height: avatarHeight, alignment: .top)
                        )
                        .offset(y: avatarYOffset)
                        .animation(.interactiveSpring(response: 0.32, dampingFraction: 0.86), value: heightCm)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                .padding(.leading, 10)

                OnboardingHeightRuler(heightCm: heightCm)

                Rectangle()
                    .fill(Color.clear)
                    .frame(width: 92)
                    .frame(maxHeight: .infinity)
                    .position(x: geo.size.width - 46, y: geo.size.height / 2)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { gesture in
                                updateHeightFromDrag(y: gesture.location.y, totalHeight: geo.size.height)
                            }
                    )
            }
        }
    }

    private func yForHeight(_ cm: Double, totalHeight: CGFloat) -> CGFloat {
        let top: CGFloat = 14
        let bottom: CGFloat = 22
        let clamped = max(120, min(230, cm))
        let ratio = (clamped - 120) / 110
        let usable = max(1, totalHeight - top - bottom)
        return totalHeight - bottom - CGFloat(ratio) * usable
    }

    private func updateHeightFromDrag(y: CGFloat, totalHeight: CGFloat) {
        let top: CGFloat = 14
        let bottom: CGFloat = 22
        let usable = max(1, totalHeight - top - bottom)
        let raw = Double((totalHeight - bottom - y) / usable)
        let ratio = max(0, min(1, raw))
        heightCm = (120 + ratio * 110).rounded()
    }

    private func goalHint(_ goal: String) -> String {
        switch goal {
        case "健康维持": return "保持代谢稳定与体能平衡"
        case "科学减脂": return "优先减少脂肪并保留肌肉"
        case "增肌塑形": return "强化力量并提升线条感"
        case "体重管理": return "关注体重趋势与长期习惯"
        default: return ""
        }
    }

    private func goalIcon(_ goal: String) -> String {
        switch goal {
        case "健康维持": return "heart.text.square.fill"
        case "科学减脂": return "flame.fill"
        case "增肌塑形": return "figure.strengthtraining.traditional"
        case "体重管理": return "scalemass.fill"
        default: return "target"
        }
    }

    private func goalTint(_ goal: String) -> Color {
        switch goal {
        case "健康维持": return Color(hex: 0x22C55E)
        case "科学减脂": return Color(hex: 0xFB923C)
        case "增肌塑形": return Color(hex: 0xA855F7)
        case "体重管理": return Color(hex: 0x0EA5E9)
        default: return Color(hex: 0x6A7F99)
        }
    }

    private func loadFromState() {
        let s = appState.settings
        userName = s.userName
        selectedGender = s.gender == "女" ? "女" : "男"

        let nowYear = Calendar.current.component(.year, from: Date())
        let maxBirthYear = max(1950, nowYear - 12)

        selectedGoal = goals.contains(s.goalType) ? s.goalType : "科学减脂"
        selectedPace = paces.contains(s.goalPace) ? s.goalPace : "标准"

        heightCm = Double(max(120, min(230, s.height)))
        weightKg = Double(max(30, min(180, s.weight)))

        if let birth = parseBirthDate(s.birthDateISO) {
            let year = Calendar.current.component(.year, from: birth)
            birthYear = max(1950, min(maxBirthYear, year))
            birthMonth = Calendar.current.component(.month, from: birth)
        } else {
            birthYear = max(1950, min(maxBirthYear, nowYear - max(12, s.age)))
            birthMonth = 1
        }

        selectedDietHabits = Set(s.dietPreferences)
        selectedAllergies = Set(s.allergyItems)
        selectedDiseases = Set(s.diseaseHistory.filter { diseases.contains($0) })
        customDiseaseInput = s.diseaseHistory.filter { !diseases.contains($0) }.joined(separator: ",")

        let knownExcluded = Set(selectedAllergies)
        let customExcluded = s.excludedFoods.filter { !knownExcluded.contains($0) }
        excludedFoodsInput = customExcluded.joined(separator: ",")
        customAllergyInput = s.allergyItems.filter { !allergies.contains($0) }.joined(separator: ",")

        selectedActivityLevel = activityLevels.contains(s.activityLevel) ? s.activityLevel : "中等活动"
        selectedTrainingExp = trainingExps.contains(s.trainingExperience) ? s.trainingExperience : "中级"
        selectedTrainingTime = trainingTimes.contains(s.preferredTrainingTime) ? s.preferredTrainingTime : "晚上"
        selectedTrainingTypes = Set(s.trainingTypePreference.isEmpty ? ["力量训练"] : s.trainingTypePreference)
        selectedAIStyle = aiStyles.contains(s.aiSuggestionStyle) ? s.aiSuggestionStyle : "亲近"
        reminderFrequency = max(1, min(8, Double(s.reminderFrequency)))
        dataUsageConsent = s.dataUsageConsent
        dailyTipsEnabled = s.dailyTipsEnabled

        selectedThemeAccent = ThemeAccent(rawValue: s.themeAccent) ?? themeManager.accent
        selectedThemeAppearance = ThemeAppearance(rawValue: s.themeAppearance) ?? themeManager.appearance
    }

    private func finishOnboarding() {
        let customExcluded = splitCommaInput(excludedFoodsInput)
        let customAllergies = splitCommaInput(customAllergyInput)
        let customDiseases = splitCommaInput(customDiseaseInput)

        var allAllergies = selectedAllergies
        customAllergies.forEach { allAllergies.insert($0) }

        var mergedExcluded = Set(customExcluded)
        allAllergies.forEach { mergedExcluded.insert($0) }

        appState.settings.goalType = selectedGoal
        appState.settings.goalPace = selectedPace

        appState.settings.height = Int(round(heightCm))
        appState.settings.weight = Int(round(weightKg))

        let trimmedName = userName.trimmingCharacters(in: .whitespacesAndNewlines)
        appState.settings.userName = trimmedName.isEmpty ? "大胡子" : trimmedName
        appState.settings.gender = selectedGender

        appState.settings.birthDateISO = birthDateISO()
        appState.settings.age = ageValue

        appState.settings.dietPreferences = Array(selectedDietHabits).sorted()
        appState.settings.allergyItems = Array(allAllergies).sorted()
        appState.settings.excludedFoods = Array(mergedExcluded).sorted()
        var mergedDiseases = selectedDiseases
        customDiseases.forEach { mergedDiseases.insert($0) }
        if mergedDiseases.contains("无明显病史"), mergedDiseases.count > 1 {
            mergedDiseases.remove("无明显病史")
        }
        appState.settings.diseaseHistory = mergedDiseases.contains("无明显病史") ? [] : Array(mergedDiseases).sorted()

        appState.settings.activityLevel = selectedActivityLevel
        appState.settings.trainingExperience = selectedTrainingExp
        appState.settings.preferredTrainingTime = selectedTrainingTime
        appState.settings.trainingTypePreference = Array(selectedTrainingTypes).sorted()
        appState.settings.aiSuggestionStyle = selectedAIStyle
        appState.settings.reminderFrequency = Int(reminderFrequency)
        appState.settings.dataUsageConsent = dataUsageConsent
        appState.settings.dailyTipsEnabled = dailyTipsEnabled

        appState.settings.themeAccent = selectedThemeAccent.rawValue
        appState.settings.themeAppearance = selectedThemeAppearance.rawValue

        appState.settings.calorieTarget = suggestedCalorieTarget()
        appState.settings.macroProtein = suggestedProteinTarget()
        appState.settings.macroCarbs = suggestedCarbsTarget()
        appState.settings.macroFat = suggestedFatTarget()

        themeManager.apply(accent: selectedThemeAccent, appearance: selectedThemeAppearance, persist: true)

        appState.recordTodayWeight(kg: weightKg)
        appState.completeOnboarding()
    }

    private func applyThemePreview() {
        themeManager.apply(accent: selectedThemeAccent, appearance: selectedThemeAppearance, persist: false)
    }

    private func splitCommaInput(_ text: String) -> [String] {
        text
            .replacingOccurrences(of: "，", with: ",")
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func birthDateISO() -> String {
        let month = max(1, min(12, birthMonth))
        return String(format: "%04d-%02d-01", birthYear, month)
    }

    private func parseBirthDate(_ text: String) -> Date? {
        guard !text.isEmpty else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "yyyy-MM-dd"
        return f.date(from: text)
    }

    private func suggestedCalorieTarget() -> Int {
        let base = Int(weightKg * 30)
        let goalAdjust: Int
        switch selectedGoal {
        case "科学减脂": goalAdjust = -300
        case "增肌塑形": goalAdjust = 260
        case "体重管理": goalAdjust = -80
        default: goalAdjust = 0
        }
        let paceAdjust: Int
        switch selectedPace {
        case "温和": paceAdjust = 0
        case "积极": paceAdjust = selectedGoal == "增肌塑形" ? 140 : -160
        default: paceAdjust = selectedGoal == "科学减脂" ? -80 : 40
        }
        return max(1200, min(3800, base + goalAdjust + paceAdjust))
    }

    private func suggestedProteinTarget() -> Int {
        let factor: Double
        switch selectedGoal {
        case "增肌塑形": factor = 2.1
        case "科学减脂": factor = 1.9
        default: factor = 1.6
        }
        return Int(max(70, min(260, round(weightKg * factor))))
    }

    private func suggestedCarbsTarget() -> Int {
        let factor: Double
        switch selectedGoal {
        case "科学减脂": factor = 2.6
        case "增肌塑形": factor = 3.8
        default: factor = 3.1
        }
        return Int(max(90, min(420, round(weightKg * factor))))
    }

    private func suggestedFatTarget() -> Int {
        let factor: Double = selectedGoal == "科学减脂" ? 0.8 : 1.0
        return Int(max(35, min(120, round(weightKg * factor))))
    }
}

private struct OnboardingHeightRuler: View {
    @Environment(\.colorScheme) private var colorScheme
    let heightCm: Double

    private var markTextColor: Color {
        colorScheme == .dark ? Color(hex: 0x7F95B2) : Color(hex: 0x93A2B9)
    }

    private var majorLineColor: Color {
        colorScheme == .dark ? Color(hex: 0x5E7593) : Color(hex: 0xAAB5C8)
    }

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let marks = stride(from: 230, through: 120, by: -10)

            ZStack(alignment: .topTrailing) {
                ForEach(Array(marks), id: \.self) { mark in
                    let y = yForValue(Double(mark), totalHeight: size.height)
                    Text("\(mark)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(markTextColor)
                        .position(x: size.width - 70, y: y)

                    Path { path in
                        path.move(to: CGPoint(x: size.width - 54, y: y))
                        path.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    .stroke(majorLineColor, lineWidth: 1)
                }

                ForEach(0..<111, id: \.self) { idx in
                    let value = 230 - idx
                    let y = yForValue(Double(value), totalHeight: size.height)
                    let tick: CGFloat = idx % 10 == 0 ? 28 : (idx % 5 == 0 ? 18 : 11)
                    Path { p in
                        p.move(to: CGPoint(x: size.width - tick, y: y))
                        p.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    .stroke(majorLineColor.opacity(idx % 10 == 0 ? 0.78 : 0.44), lineWidth: 1)
                }
            }
        }
    }

    private func yForValue(_ value: Double, totalHeight: CGFloat) -> CGFloat {
        let top: CGFloat = 14
        let bottom: CGFloat = 22
        let ratio = (value - 120) / 110
        let usable = max(1, totalHeight - top - bottom)
        return totalHeight - bottom - CGFloat(ratio) * usable
    }
}

private struct OnboardingWeightRuler: View {
    @Environment(\.colorScheme) private var colorScheme
    let value: Double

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
                            .fill((colorScheme == .dark ? Color(hex: 0x7E92AB) : Color(hex: 0xA9B7CB)).opacity(isMajor ? 0.9 : 0.5))
                            .frame(width: 2, height: isMajor ? 20 : 10)
                    }
                }

                VStack(spacing: 6) {
                    Rectangle()
                        .fill(AppPalette.green)
                        .frame(width: 3, height: 32)
                    Circle()
                        .fill(AppPalette.green)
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
                .foregroundStyle(colorScheme == .dark ? Color(hex: 0x90A3BC) : Color(hex: 0x7C8FA7))
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
    }
}
