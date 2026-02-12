import Foundation
import SwiftUI
import Combine
import UIKit

@MainActor
final class AppState: ObservableObject {
    @Published var isBootstrapped = false
    @Published var onboardingCompleted = false
    @Published var session: AuthSession = .init()
    @Published var settings: ProfileSettings = .init()
    @Published var usage: UsageSnapshot = .init()
    @Published var mealRecords: [MealRecord] = []
    @Published var chatMessages: [ChatMessage] = []
    @Published var latestScanResult: MenuScanResult?
    @Published var discoverPlanMeals: [DiscoverMeal] = []
    @Published var discoverRecommendations: [DiscoverMeal] = []
    @Published var searchMeals: [DiscoverMeal] = []
    @Published var waterGoalMl: Int = 2100
    @Published var waterCupMl: Int = 200
    @Published var waterIntakeMl: Int = 0
    @Published var waterLogs: [WaterLog] = []
    @Published var waterDateKey: String = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var avatarPreviewURL: URL?

    private let api = APIClient.shared

    func bootstrap() async {
        session = LocalStore.load(AuthSession.self, key: "auth_session", fallback: .init())
        settings = LocalStore.load(ProfileSettings.self, key: "profile_settings", fallback: .init())
        usage = LocalStore.load(UsageSnapshot.self, key: "usage_snapshot", fallback: .init())
        mealRecords = LocalStore.load([MealRecord].self, key: "meal_records", fallback: [])
        chatMessages = LocalStore.load([ChatMessage].self, key: "chat_messages", fallback: [])
        waterGoalMl = LocalStore.defaults.object(forKey: "water_goal_ml") as? Int ?? 2100
        waterCupMl = LocalStore.defaults.object(forKey: "water_cup_ml") as? Int ?? 200
        waterIntakeMl = LocalStore.defaults.object(forKey: "water_intake_ml") as? Int ?? 0
        waterDateKey = LocalStore.defaults.string(forKey: "water_date_key") ?? Self.dayKey(Date())
        waterLogs = LocalStore.load([WaterLog].self, key: "water_logs", fallback: [])
        onboardingCompleted = LocalStore.defaults.bool(forKey: "onboarding_completed")
        ensureWaterDateCurrent()

        await NotificationService.shared.requestAuthorization()

        if session.isLoggedIn {
            async let settingsTask: Void = refreshSettingsFromServer()
            async let usageTask: Void = refreshUsage()
            async let mealsTask: Void = refreshMeals()
            async let chatTask: Void = refreshChatHistory()
            _ = await (settingsTask, usageTask, mealsTask, chatTask)
        }
        await NotificationService.shared.sync(settings: settings)
        isBootstrapped = true
    }

    func completeOnboarding() {
        onboardingCompleted = true
        LocalStore.defaults.set(true, forKey: "onboarding_completed")
        persistSettings()
        Task { await syncSettings() }
    }

    func login(account: String, password: String, isRegister: Bool) async {
        let endpoint = isRegister ? "/auth/register" : "/auth/login"
        let body: [String: Any] = [
            "platform": "account",
            "account": account,
            "password": password
        ]

        do {
            isLoading = true
            errorMessage = nil
            let payload: [String: AnyCodable] = try await api.post(endpoint, body: body)
            let token = payload["token"]?.stringValue ?? ""
            let status = payload["status"]?.stringValue ?? "logged_in"

            var userId: Int?
            if let user = payload["user"]?.dictionaryValue {
                userId = user["id"]?.intValue
            }

            guard !token.isEmpty else { throw APIError.serverError("登录成功但未返回 token") }
            session = .init(status: status, token: token, userId: userId)
            persistSession()

            if let settingsRaw = payload["settings"]?.dictionaryValue {
                settings = ProfileSettings.fromServer(settingsRaw.mapValues { $0.anyValue }, fallback: settings)
                persistSettings()
            }

            await refreshUsage()
            await refreshMeals()
            await refreshChatHistory()
            await NotificationService.shared.sync(settings: settings)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func loginWithApple(identityToken: String, userIdentifier: String?) async {
        let body: [String: Any] = [
            "platform": "ios",
            "apple_identity_token": identityToken,
            "apple_user_id": userIdentifier ?? ""
        ]

        do {
            isLoading = true
            let payload: [String: AnyCodable] = try await api.post("/auth/login", body: body)
            let token = payload["token"]?.stringValue ?? ""
            let status = payload["status"]?.stringValue ?? "logged_in"
            var userId: Int?
            if let user = payload["user"]?.dictionaryValue {
                userId = user["id"]?.intValue
            }
            guard !token.isEmpty else { throw APIError.serverError("Apple 登录失败：token 为空") }
            session = .init(status: status, token: token, userId: userId)
            persistSession()
            if let settingsRaw = payload["settings"]?.dictionaryValue {
                settings = ProfileSettings.fromServer(settingsRaw.mapValues { $0.anyValue }, fallback: settings)
                persistSettings()
            }
            await refreshUsage()
            await refreshMeals()
            await refreshChatHistory()
            await NotificationService.shared.sync(settings: settings)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func logout() {
        session = .init()
        usage = .init()
        persistSession()
        persistUsage()
        ShakeService.shared.stop()
    }

    func syncSettings() async {
        guard session.isLoggedIn else {
            persistSettings()
            return
        }
        do {
            _ = try await api.post("/user/settings", body: settings.toServerPayload(), token: session.token) as EmptyPayload
            persistSettings()
            await NotificationService.shared.sync(settings: settings)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshSettingsFromServer() async {
        guard session.isLoggedIn else { return }
        do {
            let resp: [String: AnyCodable] = try await api.get("/user/settings", token: session.token)
            if let raw = resp["settings"]?.dictionaryValue {
                settings = ProfileSettings.fromServer(raw.mapValues { $0.anyValue }, fallback: settings)
                persistSettings()
                await NotificationService.shared.sync(settings: settings)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshUsage() async {
        guard session.isLoggedIn else { return }
        let body: [String: Any] = [
            "type": "all",
            "client_time": Self.clientTime(Date())
        ]
        do {
            let resp: [String: AnyCodable] = try await api.post("/usage/check", body: body, token: session.token)
            if let subscriber = resp["is_subscriber"]?.boolValue {
                settings.isSubscriber = subscriber
            }
            if let rawUsage = resp["usage"]?.dictionaryValue {
                usage.menuScan = parseUsage(rawUsage["menu_scan"]?.dictionaryValue) ?? usage.menuScan
                usage.mealRecord = parseUsage(rawUsage["meal_record"]?.dictionaryValue) ?? usage.mealRecord
                usage.question = parseUsage(rawUsage["question"]?.dictionaryValue) ?? usage.question
                usage.isSubscriber = resp["is_subscriber"]?.boolValue ?? usage.isSubscriber
                persistUsage()
                persistSettings()
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshMeals() async {
        guard session.isLoggedIn else { return }
        do {
            let records: [MealRecord] = try await api.get("/meals?limit=50", token: session.token)
            mealRecords = records.sorted(by: { $0.createdAt > $1.createdAt })
            persistMeals()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshChatHistory() async {
        guard session.isLoggedIn else { return }
        do {
            let list: [[String: AnyCodable]] = try await api.get("/chat/messages?limit=100", token: session.token)
            var messages: [ChatMessage] = []
            let formatter = ISO8601DateFormatter()
            for item in list.reversed() {
                let role = item["role"]?.stringValue ?? "assistant"
                let text = item["text"]?.stringValue ?? ""
                let created = formatter.date(from: item["created_at"]?.stringValue ?? "") ?? Date()
                let imageURLs = item["image_urls"]?.stringArrayValue ?? []
                messages.append(.init(role: role, text: text, createdAt: created, imageURLs: imageURLs))
            }
            chatMessages = messages
            persistChat()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func sendChat(text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard session.isLoggedIn else {
            errorMessage = "请先登录后提问"
            return
        }
        guard canUse(.question) else {
            errorMessage = "今日提问次数已用完，开通订阅可无限使用"
            return
        }

        let userMsg = ChatMessage(role: "user", text: trimmed, createdAt: Date(), imageURLs: [])
        chatMessages.append(userMsg)
        persistChat()

        do {
            _ = try await api.post("/chat/messages", body: ["role": "user", "text": trimmed], token: session.token) as [String: AnyCodable]
            let completeBody: [String: Any] = [
                "text": trimmed,
                "mode": "chat",
                "client_time": Self.clientTime(Date())
            ]
            let replyResp: [String: AnyCodable] = try await api.post("/chat/complete", body: completeBody, token: session.token)
            let reply = replyResp["reply"]?.stringValue ?? ""
            if !reply.isEmpty {
                let assistant = ChatMessage(role: "assistant", text: reply, createdAt: Date(), imageURLs: [])
                chatMessages.append(assistant)
                persistChat()
                _ = try await api.post("/chat/messages", body: ["role": "assistant", "text": reply], token: session.token) as [String: AnyCodable]
            }
            await refreshUsage()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func scanMenu(imageDataList: [Data], note: String) async {
        guard session.isLoggedIn else {
            errorMessage = "请先登录后扫描"
            return
        }
        guard canUse(.menuScan) else {
            errorMessage = "今日菜单扫描次数已用完，开通订阅可无限使用"
            return
        }
        do {
            let urls = try await api.uploadImagesToOSS(
                imageDataList: imageDataList,
                category: "menu",
                token: session.token,
                userId: session.userId
            )
            let body: [String: Any] = [
                "image_urls": urls,
                "note": note,
                "client_time": Self.clientTime(Date())
            ]
            let resp: [String: AnyCodable] = try await api.post("/menu/scan", body: body, token: session.token)
            let recognizedText = resp["recognized_text"]?.stringValue ?? ""
            let summary = resp["summary"]?.stringValue ?? ""
            let actions = resp["actions"]?.stringArrayValue ?? []
            var items: [MealDish] = []
            if let rawItems = resp["items"]?.arrayValue,
               let data = try? JSONSerialization.data(withJSONObject: rawItems.map { $0.anyValue }),
               let decoded = try? APIClient.shared.jsonDecoder.decode([MealDish].self, from: data) {
                items = decoded
            }
            latestScanResult = .init(recognizedText: recognizedText, summary: summary, actions: actions, items: items)
            await refreshUsage()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func createFoodRecord(imageDataList: [Data], note: String) async {
        guard session.isLoggedIn else {
            errorMessage = "请先登录后记录"
            return
        }
        guard canUse(.mealRecord) else {
            errorMessage = "今日餐食记录次数已用完，开通订阅可无限使用"
            return
        }
        do {
            let urls = try await api.uploadImagesToOSS(
                imageDataList: imageDataList,
                category: "food",
                token: session.token,
                userId: session.userId
            )
            let body: [String: Any] = [
                "image_urls": urls,
                "note": note,
                "client_time": Self.clientTime(Date())
            ]
            let record: MealRecord = try await api.post("/meals/photo", body: body, token: session.token)
            mealRecords.insert(record, at: 0)
            persistMeals()
            await refreshUsage()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func fetchDiscover(weekday: Int) async {
        guard session.isLoggedIn else {
            errorMessage = "请先登录后查看发现页"
            return
        }
        let body: [String: Any] = [
            "plan_mode": "weekly",
            "weekday": weekday,
            "force_generate": settings.discoverDevMode,
            "client_time": Self.clientTime(Date())
        ]
        do {
            let resp: [String: AnyCodable] = try await api.post("/discover/recommendations", body: body, token: session.token)

            if let raw = resp["plan_meals"]?.arrayValue,
               let data = try? JSONSerialization.data(withJSONObject: raw.map { $0.anyValue }),
               let decoded = try? APIClient.shared.jsonDecoder.decode([DiscoverMeal].self, from: data) {
                discoverPlanMeals = decoded
            } else {
                discoverPlanMeals = []
            }

            if let raw = resp["recommendations"]?.arrayValue,
               let data = try? JSONSerialization.data(withJSONObject: raw.map { $0.anyValue }),
               let decoded = try? APIClient.shared.jsonDecoder.decode([DiscoverMeal].self, from: data) {
                discoverRecommendations = decoded
            } else {
                discoverRecommendations = []
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func replaceMeal(from meal: DiscoverMeal) async -> [DiscoverMeal] {
        guard session.isLoggedIn else {
            errorMessage = "请先登录后使用替换建议"
            return []
        }
        let mealPayload: [String: Any] = [
            "title": meal.title,
            "meal_type": meal.mealType,
            "calories": meal.calories,
            "protein": meal.protein,
            "carbs": meal.carbs,
            "fat": meal.fat,
            "ingredients": meal.ingredients,
            "instructions": meal.instructions,
            "benefits": meal.benefits,
            "time_minutes": meal.timeMinutes
        ]
        do {
            let resp: [String: AnyCodable] = try await api.post("/discover/replace", body: ["meal": mealPayload], token: session.token)
            if let raw = resp["meals"]?.arrayValue,
               let data = try? JSONSerialization.data(withJSONObject: raw.map { $0.anyValue }),
               let decoded = try? APIClient.shared.jsonDecoder.decode([DiscoverMeal].self, from: data) {
                await refreshUsage()
                return decoded
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        return []
    }

    func saveWeeklyMenus() async {
        guard session.isLoggedIn else { return }
        let plan = discoverPlanMeals.map { meal -> [String: Any] in
            [
                "id": meal.id,
                "title": meal.title,
                "meal_type": meal.mealType,
                "calories": meal.calories,
                "protein": meal.protein,
                "fat": meal.fat,
                "carbs": meal.carbs,
                "ingredients": meal.ingredients,
                "instructions": meal.instructions,
                "benefits": meal.benefits,
                "time_minutes": meal.timeMinutes
            ]
        }
        let rec = discoverRecommendations.map { meal -> [String: Any] in
            [
                "id": meal.id,
                "title": meal.title,
                "meal_type": meal.mealType,
                "calories": meal.calories,
                "protein": meal.protein,
                "fat": meal.fat,
                "carbs": meal.carbs,
                "ingredients": meal.ingredients,
                "instructions": meal.instructions,
                "benefits": meal.benefits,
                "time_minutes": meal.timeMinutes
            ]
        }

        let weekday = Calendar.current.component(.weekday, from: Date())
        let normalizedWeekday = ((weekday + 5) % 7) + 1

        let body: [String: Any] = [
            "weekday": normalizedWeekday,
            "client_time": Self.clientTime(Date()),
            "plan_meals": plan,
            "recommendations": rec
        ]

        do {
            _ = try await api.post("/discover/weekly/save", body: body, token: session.token) as EmptyPayload
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func generateWeeklyMenus() async {
        guard session.isLoggedIn else { return }
        let body: [String: Any] = [
            "plan_mode": "weekly",
            "client_time": Self.clientTime(Date())
        ]
        do {
            _ = try await api.post("/discover/weekly/generate", body: body, token: session.token) as EmptyPayload
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func searchFood(keyword: String) async {
        guard session.isLoggedIn else { return }
        let text = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            searchMeals = []
            return
        }
        do {
            let body: [String: Any] = ["keyword": text]
            let resp: [String: AnyCodable] = try await api.post("/food/search", body: body, token: session.token)
            if let raw = resp["items"]?.arrayValue ?? resp["meals"]?.arrayValue,
               let data = try? JSONSerialization.data(withJSONObject: raw.map { $0.anyValue }),
               let decoded = try? APIClient.shared.jsonDecoder.decode([DiscoverMeal].self, from: data) {
                searchMeals = decoded
            } else {
                searchMeals = []
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func updateAvatar(_ image: UIImage) async {
        guard session.isLoggedIn else { return }
        guard let data = image.resized(maxSide: 768).jpegData(compressionQuality: 0.82) else { return }
        do {
            let urls = try await api.uploadImagesToOSS(
                imageDataList: [data],
                category: "avatar",
                token: session.token,
                userId: session.userId
            )
            guard let url = urls.first else { return }
            let _: [String: AnyCodable] = try await api.post("/user/avatar", body: ["url": url], token: session.token)
            avatarPreviewURL = URL(string: url)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func verifySubscription(productId: String, transactionId: String, token: String) async {
        guard session.isLoggedIn else { return }
        let body: [String: Any] = [
            "sku": productId,
            "transaction_id": transactionId,
            "receipt": token
        ]
        do {
            let _: [String: AnyCodable] = try await api.post("/subscription/verify", body: body, token: session.token)
            settings.isSubscriber = true
            settings.subscriptionSku = productId
            persistSettings()
            await refreshUsage()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func restoreSubscription(productId: String, transactionId: String, token: String) async {
        guard session.isLoggedIn else { return }
        let body: [String: Any] = [
            "sku": productId,
            "transaction_id": transactionId,
            "receipt": token
        ]
        do {
            let _: [String: AnyCodable] = try await api.post("/subscription/restore", body: body, token: session.token)
            settings.isSubscriber = true
            settings.subscriptionSku = productId
            persistSettings()
            await refreshUsage()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    var totalTodayCalories: Int {
        let cal = Calendar.current
        return mealRecords.filter { cal.isDateInToday($0.createdAt) }.reduce(0) { $0 + $1.totalKcal }
    }

    var totalTodayProtein: Int {
        let cal = Calendar.current
        return mealRecords.filter { cal.isDateInToday($0.createdAt) }.reduce(0) { value, record in
            value + record.dishes.reduce(0, { $0 + $1.protein })
        }
    }

    var totalTodayCarbs: Int {
        let cal = Calendar.current
        return mealRecords.filter { cal.isDateInToday($0.createdAt) }.reduce(0) { value, record in
            value + record.dishes.reduce(0, { $0 + $1.carbs })
        }
    }

    var totalTodayFat: Int {
        let cal = Calendar.current
        return mealRecords.filter { cal.isDateInToday($0.createdAt) }.reduce(0) { value, record in
            value + record.dishes.reduce(0, { $0 + $1.fat })
        }
    }

    var waterProgress: Double {
        guard waterGoalMl > 0 else { return 0 }
        return min(1, Double(waterIntakeMl) / Double(waterGoalMl))
    }

    var waterRecommendedRangeText: String {
        let low = max(1200, waterGoalMl)
        let high = low + 700
        return "\(low)~\(high)"
    }

    func addWater(amountMl: Int? = nil) {
        ensureWaterDateCurrent()
        let amount = max(10, amountMl ?? waterCupMl)
        waterIntakeMl += amount
        waterLogs.insert(.init(createdAt: Date(), amountMl: amount), at: 0)
        persistWater()
    }

    func undoLastWater() {
        ensureWaterDateCurrent()
        guard let first = waterLogs.first else { return }
        waterLogs.removeFirst()
        waterIntakeMl = max(0, waterIntakeMl - first.amountMl)
        persistWater()
    }

    func updateWaterCup(ml: Int) {
        waterCupMl = max(100, min(2000, ml))
        persistWater()
    }

    func updateWaterGoal(ml: Int) {
        waterGoalMl = max(1200, min(6000, ml))
        persistWater()
    }

    func canUse(_ type: DailyUsageType) -> Bool {
        if settings.isSubscriber || usage.isSubscriber { return true }
        switch type {
        case .menuScan:
            return usage.menuScan.remaining > 0
        case .mealRecord:
            return usage.mealRecord.remaining > 0
        case .question:
            return usage.question.remaining > 0
        }
    }

    private func parseUsage(_ dict: [String: AnyCodable]?) -> UsageSummary? {
        guard let dict else { return nil }
        return .init(
            used: dict["used"]?.intValue ?? 0,
            limit: dict["limit"]?.intValue ?? 1,
            remaining: dict["remaining"]?.intValue ?? 1,
            unlimited: dict["unlimited"]?.boolValue ?? false
        )
    }

    private func persistSession() { LocalStore.save(session, key: "auth_session") }
    private func persistSettings() { LocalStore.save(settings, key: "profile_settings") }
    private func persistUsage() { LocalStore.save(usage, key: "usage_snapshot") }
    private func persistMeals() { LocalStore.save(mealRecords, key: "meal_records") }
    private func persistChat() { LocalStore.save(chatMessages, key: "chat_messages") }
    private func persistWater() {
        LocalStore.defaults.set(waterGoalMl, forKey: "water_goal_ml")
        LocalStore.defaults.set(waterCupMl, forKey: "water_cup_ml")
        LocalStore.defaults.set(waterIntakeMl, forKey: "water_intake_ml")
        LocalStore.defaults.set(waterDateKey, forKey: "water_date_key")
        LocalStore.save(waterLogs, key: "water_logs")
    }

    private func ensureWaterDateCurrent() {
        let today = Self.dayKey(Date())
        if waterDateKey != today {
            waterDateKey = today
            waterIntakeMl = 0
            waterLogs = []
            persistWater()
            return
        }

        let cal = Calendar.current
        waterLogs = waterLogs.filter { cal.isDateInToday($0.createdAt) }
        let recalculated = waterLogs.reduce(0) { $0 + $1.amountMl }
        if recalculated != waterIntakeMl {
            waterIntakeMl = recalculated
            persistWater()
        }
    }

    static func clientTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }

    static func dayKey(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "zh_CN")
        return formatter.string(from: date)
    }
}

enum DailyUsageType {
    case menuScan
    case mealRecord
    case question
}

struct WaterLog: Codable, Identifiable {
    let id: UUID
    let createdAt: Date
    let amountMl: Int

    init(id: UUID = UUID(), createdAt: Date, amountMl: Int) {
        self.id = id
        self.createdAt = createdAt
        self.amountMl = amountMl
    }
}

struct AnyCodable: Codable {
    let anyValue: Any

    var stringValue: String? { anyValue as? String }
    var intValue: Int? {
        if let value = anyValue as? Int { return value }
        if let value = anyValue as? Double { return Int(value) }
        if let value = anyValue as? String { return Int(value) }
        return nil
    }
    var boolValue: Bool? {
        if let value = anyValue as? Bool { return value }
        if let value = anyValue as? Int { return value > 0 }
        if let value = anyValue as? String {
            let normalized = value.lowercased()
            if ["true", "1", "yes", "active", "vip"].contains(normalized) { return true }
            if ["false", "0", "no", "inactive", "none"].contains(normalized) { return false }
        }
        return nil
    }
    var dictionaryValue: [String: AnyCodable]? { anyValue as? [String: AnyCodable] }
    var arrayValue: [AnyCodable]? { anyValue as? [AnyCodable] }
    var stringArrayValue: [String] {
        if let arr = anyValue as? [String] { return arr }
        if let arr = anyValue as? [Any] { return arr.map { "\($0)" } }
        return []
    }

    init(_ value: Any) {
        anyValue = value
    }

    init(from decoder: Decoder) throws {
        if let container = try? decoder.singleValueContainer() {
            if let value = try? container.decode(String.self) {
                anyValue = value
                return
            }
            if let value = try? container.decode(Int.self) {
                anyValue = value
                return
            }
            if let value = try? container.decode(Double.self) {
                anyValue = value
                return
            }
            if let value = try? container.decode(Bool.self) {
                anyValue = value
                return
            }
            if let value = try? container.decode([String: AnyCodable].self) {
                anyValue = value
                return
            }
            if let value = try? container.decode([AnyCodable].self) {
                anyValue = value
                return
            }
            if container.decodeNil() {
                anyValue = NSNull()
                return
            }
        }
        throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unsupported value"))
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch anyValue {
        case let value as String: try c.encode(value)
        case let value as Int: try c.encode(value)
        case let value as Double: try c.encode(value)
        case let value as Bool: try c.encode(value)
        case let value as [String: AnyCodable]: try c.encode(value)
        case let value as [AnyCodable]: try c.encode(value)
        default: try c.encodeNil()
        }
    }
}
