import Foundation
import SwiftUI

struct APIEnvelope<T: Decodable>: Decodable {
    let code: Int
    let message: String
    let data: T?
}

struct EmptyPayload: Decodable {}

struct AuthSession: Codable {
    var status: String = "none"
    var token: String = ""
    var userId: Int?

    var isLoggedIn: Bool {
        status == "logged_in" && !token.isEmpty
    }
}

struct ProfileSettings: Codable {
    var height: Int = 175
    var weight: Int = 68
    var age: Int = 28
    var gender: String = "男"
    var userName: String = "大胡子"

    var goalType: String = "增肌"
    var goalPace: String = "标准"
    var dietPreferences: [String] = ["高蛋白"]
    var excludedFoods: [String] = []
    var allergyItems: [String] = []
    var diseaseHistory: [String] = []
    var birthDateISO: String = ""

    var calorieTarget: Int = 2400
    var macroProtein: Int = 160
    var macroCarbs: Int = 260
    var macroFat: Int = 70

    var shakeToScanEnabled: Bool = true
    var shakeSensitivity: Double = 2.6
    var discoverDevMode: Bool = false
    var isSubscriber: Bool = false
    var subscriptionSku: String = ""
    var weeklyTrainingDays: Int = 4
    var cheatFrequency: Int = 1
    var trainingExperience: String = "中级"
    var activityLevel: String = "中等活动"
    var preferredTrainingTime: String = "晚上"
    var trainingTypePreference: [String] = ["力量训练"]
    var aiSuggestionStyle: String = "亲近"
    var reminderFrequency: Int = 2
    var dataUsageConsent: Bool = true
    var mealReminderEnabled: Bool = true
    var mealReminderTime: String = "08:00"
    var trainingReminderEnabled: Bool = true
    var trainingReminderTime: String = "19:00"
    var waterReminderEnabled: Bool = false
    var waterReminderInterval: Int = 60
    var dailyTipsEnabled: Bool = true
    var themeAccent: String = ThemeAccent.blue.rawValue
    var themeAppearance: String = ThemeAppearance.system.rawValue

    func toServerPayload() -> [String: Any] {
        [
            "height": height,
            "weight": weight,
            "age": age,
            "gender": gender,
            "user_name": userName,
            "goal_type": goalType,
            "goal_pace": goalPace,
            "diet_preferences": dietPreferences,
            "excluded_foods": excludedFoods,
            "allergy_items": allergyItems,
            "disease_history": diseaseHistory,
            "birth_date": birthDateISO,
            "weekly_training_days": weeklyTrainingDays,
            "cheat_frequency": cheatFrequency,
            "training_experience": trainingExperience,
            "activity_level": activityLevel,
            "preferred_training_time": preferredTrainingTime,
            "training_type_preference": trainingTypePreference,
            "calorie_target": calorieTarget,
            "macro_targets": [
                "protein": macroProtein,
                "carbs": macroCarbs,
                "fat": macroFat
            ],
            "ai_suggestion_style": aiSuggestionStyle,
            "reminder_frequency": reminderFrequency,
            "data_usage_consent": dataUsageConsent,
            "meal_reminder_enabled": mealReminderEnabled,
            "meal_reminder_time": mealReminderTime,
            "training_reminder_enabled": trainingReminderEnabled,
            "training_reminder_time": trainingReminderTime,
            "water_reminder_enabled": waterReminderEnabled,
            "water_reminder_interval": waterReminderInterval,
            "daily_tips_enabled": dailyTipsEnabled,
            "shake_to_scan_enabled": shakeToScanEnabled,
            "shake_sensitivity": shakeSensitivity,
            "theme_accent": themeAccent,
            "theme_appearance": themeAppearance
        ]
    }

    static func fromServer(_ dict: [String: Any], fallback: ProfileSettings) -> ProfileSettings {
        var value = fallback
        value.height = (dict["height"] as? Int) ?? fallback.height
        value.weight = (dict["weight"] as? Int) ?? fallback.weight
        value.age = (dict["age"] as? Int) ?? fallback.age
        value.gender = (dict["gender"] as? String) ?? fallback.gender
        value.userName = (dict["user_name"] as? String) ?? fallback.userName
        value.goalType = (dict["goal_type"] as? String) ?? fallback.goalType
        value.goalPace = (dict["goal_pace"] as? String) ?? fallback.goalPace
        value.dietPreferences = (dict["diet_preferences"] as? [String]) ?? fallback.dietPreferences
        value.excludedFoods = (dict["excluded_foods"] as? [String]) ?? fallback.excludedFoods
        value.allergyItems = (dict["allergy_items"] as? [String]) ?? fallback.allergyItems
        value.diseaseHistory = (dict["disease_history"] as? [String]) ?? fallback.diseaseHistory
        value.birthDateISO = (dict["birth_date"] as? String) ?? fallback.birthDateISO
        value.weeklyTrainingDays = (dict["weekly_training_days"] as? Int) ?? fallback.weeklyTrainingDays
        value.cheatFrequency = (dict["cheat_frequency"] as? Int) ?? fallback.cheatFrequency
        value.trainingExperience = (dict["training_experience"] as? String) ?? fallback.trainingExperience
        value.activityLevel = (dict["activity_level"] as? String) ?? fallback.activityLevel
        value.preferredTrainingTime = (dict["preferred_training_time"] as? String) ?? fallback.preferredTrainingTime
        value.trainingTypePreference = (dict["training_type_preference"] as? [String]) ?? fallback.trainingTypePreference
        value.calorieTarget = (dict["calorie_target"] as? Int) ?? fallback.calorieTarget
        if let macro = dict["macro_targets"] as? [String: Any] {
            value.macroProtein = (macro["protein"] as? Int) ?? fallback.macroProtein
            value.macroCarbs = (macro["carbs"] as? Int) ?? fallback.macroCarbs
            value.macroFat = (macro["fat"] as? Int) ?? fallback.macroFat
        }
        value.aiSuggestionStyle = (dict["ai_suggestion_style"] as? String) ?? fallback.aiSuggestionStyle
        value.reminderFrequency = (dict["reminder_frequency"] as? Int) ?? fallback.reminderFrequency
        value.dataUsageConsent = (dict["data_usage_consent"] as? Bool) ?? fallback.dataUsageConsent
        value.mealReminderEnabled = (dict["meal_reminder_enabled"] as? Bool) ?? fallback.mealReminderEnabled
        value.mealReminderTime = (dict["meal_reminder_time"] as? String) ?? fallback.mealReminderTime
        value.trainingReminderEnabled = (dict["training_reminder_enabled"] as? Bool) ?? fallback.trainingReminderEnabled
        value.trainingReminderTime = (dict["training_reminder_time"] as? String) ?? fallback.trainingReminderTime
        value.waterReminderEnabled = (dict["water_reminder_enabled"] as? Bool) ?? fallback.waterReminderEnabled
        value.waterReminderInterval = (dict["water_reminder_interval"] as? Int) ?? fallback.waterReminderInterval
        value.dailyTipsEnabled = (dict["daily_tips_enabled"] as? Bool) ?? fallback.dailyTipsEnabled
        value.shakeToScanEnabled = (dict["shake_to_scan_enabled"] as? Bool) ?? fallback.shakeToScanEnabled
        value.shakeSensitivity = (dict["shake_sensitivity"] as? Double) ?? fallback.shakeSensitivity
        value.themeAccent = (dict["theme_accent"] as? String) ?? fallback.themeAccent
        value.themeAppearance = (dict["theme_appearance"] as? String) ?? fallback.themeAppearance
        return value
    }
}

struct UsageSummary: Codable {
    var used: Int
    var limit: Int
    var remaining: Int
    var unlimited: Bool
}

struct UsageSnapshot: Codable {
    var menuScan: UsageSummary = .init(used: 0, limit: 1, remaining: 1, unlimited: false)
    var mealRecord: UsageSummary = .init(used: 0, limit: 1, remaining: 1, unlimited: false)
    var question: UsageSummary = .init(used: 0, limit: 1, remaining: 1, unlimited: false)
    var isSubscriber: Bool = false
}

struct MealDish: Codable, Identifiable {
    var id: String
    var name: String
    var restaurant: String
    var score: Int
    var scoreLabel: String
    var kcal: Int
    var protein: Int
    var carbs: Int
    var fat: Int
    var tag: String
    var recommended: Bool
    var components: [String]
    var reason: String

    init(
        id: String = UUID().uuidString,
        name: String,
        restaurant: String = "",
        score: Int = 72,
        scoreLabel: String = "待评估",
        kcal: Int = 0,
        protein: Int = 0,
        carbs: Int = 0,
        fat: Int = 0,
        tag: String = "",
        recommended: Bool = true,
        components: [String] = [],
        reason: String = ""
    ) {
        self.id = id
        self.name = name
        self.restaurant = restaurant
        self.score = score
        self.scoreLabel = scoreLabel
        self.kcal = kcal
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.tag = tag
        self.recommended = recommended
        self.components = components
        self.reason = reason
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        restaurant = try container.decodeIfPresent(String.self, forKey: .restaurant) ?? ""
        score = try container.decodeIfPresent(Int.self, forKey: .score) ?? 0
        scoreLabel = try container.decodeIfPresent(String.self, forKey: .scoreLabel) ?? ""
        kcal = try container.decodeIfPresent(Int.self, forKey: .kcal) ?? 0
        protein = try container.decodeIfPresent(Int.self, forKey: .protein) ?? 0
        carbs = try container.decodeIfPresent(Int.self, forKey: .carbs) ?? 0
        fat = try container.decodeIfPresent(Int.self, forKey: .fat) ?? 0
        tag = try container.decodeIfPresent(String.self, forKey: .tag) ?? ""
        recommended = try container.decodeIfPresent(Bool.self, forKey: .recommended) ?? true
        let componentsValue = try? container.decodeIfPresent([String].self, forKey: .components)
        let ingredientsValue = try? container.decodeIfPresent([String].self, forKey: .ingredients)
        components = componentsValue ?? ingredientsValue ?? []
        reason = try container.decodeIfPresent(String.self, forKey: .reason) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(restaurant, forKey: .restaurant)
        try container.encode(score, forKey: .score)
        try container.encode(scoreLabel, forKey: .scoreLabel)
        try container.encode(kcal, forKey: .kcal)
        try container.encode(protein, forKey: .protein)
        try container.encode(carbs, forKey: .carbs)
        try container.encode(fat, forKey: .fat)
        try container.encode(tag, forKey: .tag)
        try container.encode(recommended, forKey: .recommended)
        try container.encode(components, forKey: .components)
        try container.encode(reason, forKey: .reason)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case restaurant
        case score
        case scoreLabel
        case kcal
        case protein
        case carbs
        case fat
        case tag
        case recommended
        case components
        case ingredients
        case reason
    }
}

struct MealRecord: Codable, Identifiable {
    var id: String
    var createdAt: Date
    var dishes: [MealDish]
    var summary: String
    var ratings: [String: Int]

    var totalKcal: Int { dishes.reduce(0) { $0 + $1.kcal } }

    init(id: String, createdAt: Date, dishes: [MealDish], summary: String = "", ratings: [String: Int] = [:]) {
        self.id = id
        self.createdAt = createdAt
        self.dishes = dishes
        self.summary = summary
        self.ratings = ratings
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? container.decode(String.self, forKey: .id)) ?? UUID().uuidString
        if let value = try? container.decode(Date.self, forKey: .createdAt) {
            createdAt = value
        } else if let raw = try? container.decode(String.self, forKey: .createdAt),
                  let value = ISO8601DateFormatter().date(from: raw) {
            createdAt = value
        } else if let raw = try? container.decode(String.self, forKey: .recordedAt),
                  let value = ISO8601DateFormatter().date(from: raw) {
            createdAt = value
        } else if let raw = try? container.decode(String.self, forKey: .created_at),
                  let value = ISO8601DateFormatter().date(from: raw) {
            createdAt = value
        } else {
            createdAt = Date()
        }
        dishes = (try? container.decode([MealDish].self, forKey: .dishes)) ??
            (try? container.decode([MealDish].self, forKey: .items)) ?? []
        summary = (try? container.decode(String.self, forKey: .summary)) ?? ""
        ratings = (try? container.decode([String: Int].self, forKey: .ratings)) ?? [:]
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(dishes, forKey: .dishes)
        try container.encode(summary, forKey: .summary)
        try container.encode(ratings, forKey: .ratings)
    }

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt
        case created_at
        case recordedAt = "recorded_at"
        case dishes
        case items
        case summary
        case ratings
    }
}

struct ChatMessage: Codable, Identifiable {
    var id = UUID()
    var role: String
    var text: String
    var createdAt: Date
    var imageURLs: [String]

    var isUser: Bool { role == "user" }
}

struct DiscoverMeal: Codable, Identifiable {
    var id: String
    var title: String
    var mealType: String
    var calories: Int
    var protein: Int
    var fat: Int
    var carbs: Int
    var ingredients: [String]
    var instructions: String
    var benefits: String
    var timeMinutes: Int

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case name
        case mealType = "meal_type"
        case calories
        case protein
        case fat
        case carbs
        case ingredients
        case instructions
        case benefits
        case timeMinutes = "time_minutes"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        title = try c.decodeIfPresent(String.self, forKey: .title) ??
            c.decodeIfPresent(String.self, forKey: .name) ?? "推荐餐食"
        mealType = try c.decodeIfPresent(String.self, forKey: .mealType) ?? "推荐"
        calories = try c.decodeIfPresent(Int.self, forKey: .calories) ?? 0
        protein = try c.decodeIfPresent(Int.self, forKey: .protein) ?? 0
        fat = try c.decodeIfPresent(Int.self, forKey: .fat) ?? 0
        carbs = try c.decodeIfPresent(Int.self, forKey: .carbs) ?? 0
        ingredients = try c.decodeIfPresent([String].self, forKey: .ingredients) ?? []
        instructions = try c.decodeIfPresent(String.self, forKey: .instructions) ?? ""
        benefits = try c.decodeIfPresent(String.self, forKey: .benefits) ?? ""
        timeMinutes = try c.decodeIfPresent(Int.self, forKey: .timeMinutes) ?? 10
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(title, forKey: .title)
        try c.encode(mealType, forKey: .mealType)
        try c.encode(calories, forKey: .calories)
        try c.encode(protein, forKey: .protein)
        try c.encode(fat, forKey: .fat)
        try c.encode(carbs, forKey: .carbs)
        try c.encode(ingredients, forKey: .ingredients)
        try c.encode(instructions, forKey: .instructions)
        try c.encode(benefits, forKey: .benefits)
        try c.encode(timeMinutes, forKey: .timeMinutes)
    }

    init(
        id: String = UUID().uuidString,
        title: String,
        mealType: String,
        calories: Int,
        protein: Int,
        fat: Int,
        carbs: Int,
        ingredients: [String],
        instructions: String,
        benefits: String,
        timeMinutes: Int
    ) {
        self.id = id
        self.title = title
        self.mealType = mealType
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
        self.ingredients = ingredients
        self.instructions = instructions
        self.benefits = benefits
        self.timeMinutes = timeMinutes
    }
}

struct MenuScanResult: Codable {
    var recognizedText: String
    var summary: String
    var actions: [String]
    var items: [MealDish]
}

struct OSSSTS: Codable {
    var accessKeyId: String
    var accessKeySecret: String
    var securityToken: String
    var endpoint: String
    var bucket: String

    enum CodingKeys: String, CodingKey {
        case accessKeyId = "access_key_id"
        case accessKeySecret = "access_key_secret"
        case securityToken = "security_token"
        case endpoint
        case bucket
    }
}
