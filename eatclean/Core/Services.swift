import Foundation
import UserNotifications
import StoreKit
import CoreMotion
import UIKit
import Combine

@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private init() {}

    func requestAuthorization() async {
        do {
            _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            print("notification auth error: \(error)")
        }
    }

    func sync(settings: ProfileSettings) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["meal", "training"])

        if settings.mealReminderEnabled {
            await scheduleDaily(id: "meal", title: "饮食提醒", body: "该记录今天的饮食了", time: settings.mealReminderTime)
        }
        if settings.trainingReminderEnabled {
            await scheduleDaily(id: "training", title: "训练提醒", body: "别忘了完成训练计划", time: settings.trainingReminderTime)
        }
    }

    private func scheduleDaily(id: String, title: String, body: String, time: String) async {
        let parts = time.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]) else { return }

        var date = DateComponents()
        date.hour = hour
        date.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body

        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            print("notification schedule error: \(error)")
        }
    }
}

@MainActor
final class SubscriptionService: ObservableObject {
    static let shared = SubscriptionService()

    @Published var products: [Product] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private init() {}

    var productIds: [String] {
        if let ids = Bundle.main.object(forInfoDictionaryKey: "SUBSCRIPTION_PRODUCT_IDS") as? String {
            return ids.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        }
        return ["com.midoriya.eatclean.yearly", "com.midoriya.eatclean.monthly"]
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        do {
            products = try await Product.products(for: productIds)
                .sorted(by: { $0.price < $1.price })
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func purchase(_ product: Product, appState: AppState) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    let token = ""
                    await appState.verifySubscription(productId: product.id, transactionId: String(transaction.id), token: token)
                    await transaction.finish()
                }
            case .userCancelled:
                break
            case .pending:
                errorMessage = "购买处理中"
            @unknown default:
                errorMessage = "未知购买状态"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func restore(appState: AppState) async {
        do {
            try await AppStore.sync()
            for await result in Transaction.currentEntitlements {
                if case .verified(let transaction) = result {
                    await appState.restoreSubscription(productId: transaction.productID, transactionId: String(transaction.id), token: "")
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

final class ShakeService {
    static let shared = ShakeService()

    private let motion = CMMotionManager()
    private var action: (() -> Void)?
    private var enabled = false
    private var threshold: Double = 2.6

    private init() {}

    func start(threshold: Double, action: @escaping () -> Void) {
        guard !motion.isAccelerometerActive else { return }
        self.enabled = true
        self.threshold = threshold
        self.action = action
        motion.accelerometerUpdateInterval = 0.2
        motion.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self, self.enabled, let data else { return }
            let x = abs(data.acceleration.x)
            let y = abs(data.acceleration.y)
            let z = abs(data.acceleration.z)
            let magnitude = max(x, max(y, z))
            if magnitude > self.threshold {
                self.action?()
            }
        }
    }

    func stop() {
        enabled = false
        motion.stopAccelerometerUpdates()
    }
}

extension UIImage {
    func resized(maxSide: CGFloat = 1600) -> UIImage {
        let maxLength = max(size.width, size.height)
        guard maxLength > maxSide else { return self }
        let scale = maxSide / maxLength
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
