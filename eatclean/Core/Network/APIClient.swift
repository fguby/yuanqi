import Foundation
import CryptoKit

enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(String)
    case missingToken
    case uploadFailed

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "无效的接口地址"
        case .invalidResponse: return "服务返回异常"
        case .serverError(let msg): return msg
        case .missingToken: return "请先登录"
        case .uploadFailed: return "图片上传失败"
        }
    }
}

final class APIClient {
    static let shared = APIClient()

    let jsonDecoder: JSONDecoder
    let jsonEncoder: JSONEncoder

    private init() {
        jsonDecoder = JSONDecoder()
        jsonDecoder.dateDecodingStrategy = .iso8601
        jsonEncoder = JSONEncoder()
        jsonEncoder.dateEncodingStrategy = .iso8601
    }

    var baseURL: String {
        if let configured = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
           !configured.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return configured
        }
        return "http://118.196.47.83/api/v1"
    }

    func get<T: Decodable>(_ path: String, token: String? = nil) async throws -> T {
        try await request(path: path, method: "GET", body: Optional<[String: String]>.none, token: token)
    }

    func post<T: Decodable>(_ path: String, body: Any? = nil, token: String? = nil) async throws -> T {
        try await request(path: path, method: "POST", body: body, token: token)
    }

    private func request<T: Decodable>(path: String, method: String, body: Any?, token: String?) async throws -> T {
        guard let url = URL(string: baseURL + path) else { throw APIError.invalidURL }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 30
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token, !token.isEmpty {
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw APIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.serverError(Self.readMessage(from: data) ?? "请求失败 (\(http.statusCode))")
        }
        let envelope = try jsonDecoder.decode(APIEnvelope<T>.self, from: data)
        guard envelope.code == 0 else {
            throw APIError.serverError(envelope.message)
        }
        guard let payload = envelope.data else {
            if T.self == EmptyPayload.self {
                return EmptyPayload() as! T
            }
            throw APIError.invalidResponse
        }
        return payload
    }

    private static func readMessage(from data: Data) -> String? {
        guard let raw = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let value = raw["message"] as? String, !value.isEmpty { return value }
        if let value = raw["error"] as? String, !value.isEmpty { return value }
        return nil
    }

    func uploadImagesToOSS(
        imageDataList: [Data],
        category: String,
        token: String,
        userId: Int?
    ) async throws -> [String] {
        guard !token.isEmpty else { throw APIError.missingToken }
        if imageDataList.isEmpty { return [] }

        let sts: OSSSTS = try await get("/oss/sts", token: token)
        var urls: [String] = []
        for (idx, data) in imageDataList.enumerated() {
            let objectKey = "\(category)/\(userId ?? 0)/\(Int(Date().timeIntervalSince1970))_\(idx).jpg"
            try await putObject(sts: sts, objectKey: objectKey, body: data, contentType: "image/jpeg")
            let endpoint = sts.endpoint.hasPrefix("http") ? sts.endpoint : "https://\(sts.endpoint)"
            let clean = endpoint.replacingOccurrences(of: "//+", with: "//", options: .regularExpression)
            urls.append("\(clean)/\(sts.bucket)/\(objectKey)")
        }
        return urls
    }

    private func putObject(sts: OSSSTS, objectKey: String, body: Data, contentType: String) async throws {
        let endpoint = sts.endpoint.hasPrefix("http") ? sts.endpoint : "https://\(sts.endpoint)"
        let encodedKey = objectKey.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? objectKey

        guard let url = URL(string: "\(endpoint)/\(sts.bucket)/\(encodedKey)") else {
            throw APIError.invalidURL
        }

        let gmtFormatter = DateFormatter()
        gmtFormatter.locale = Locale(identifier: "en_US_POSIX")
        gmtFormatter.timeZone = TimeZone(secondsFromGMT: 0)
        gmtFormatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
        let date = gmtFormatter.string(from: Date())

        let canonicalHeaders = "x-oss-security-token:\(sts.securityToken)\n"
        let canonicalResource = "/\(sts.bucket)/\(objectKey)"
        let stringToSign = "PUT\n\n\(contentType)\n\(date)\n\(canonicalHeaders)\(canonicalResource)"
        let signature = Self.hmacSHA1Base64(stringToSign, key: sts.accessKeySecret)

        var req = URLRequest(url: url)
        req.httpMethod = "PUT"
        req.timeoutInterval = 60
        req.httpBody = body
        req.setValue(contentType, forHTTPHeaderField: "Content-Type")
        req.setValue(date, forHTTPHeaderField: "Date")
        req.setValue(sts.securityToken, forHTTPHeaderField: "x-oss-security-token")
        req.setValue("OSS \(sts.accessKeyId):\(signature)", forHTTPHeaderField: "Authorization")

        let (_, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw APIError.uploadFailed
        }
    }

    private static func hmacSHA1Base64(_ value: String, key: String) -> String {
        let keyData = Data(key.utf8)
        let valueData = Data(value.utf8)
        let signature = HMAC<Insecure.SHA1>.authenticationCode(for: valueData, using: SymmetricKey(data: keyData))
        return Data(signature).base64EncodedString()
    }
}
