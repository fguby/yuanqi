import SwiftUI
import AuthenticationServices

struct RootContainerView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            if !appState.isBootstrapped {
                SplashView()
            } else if !appState.onboardingCompleted {
                OnboardingFlowView()
            } else {
                MainTabView()
            }
        }
        .alert("提示", isPresented: Binding(
            get: { appState.errorMessage != nil },
            set: { newValue in if !newValue { appState.errorMessage = nil } }
        )) {
            Button("确定", role: .cancel) { appState.errorMessage = nil }
        } message: {
            Text(appState.errorMessage ?? "")
        }
    }
}

private struct AuthGatewayView: View {
    enum Mode {
        case login
        case register
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var mode: Mode = .login
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colorScheme == .dark
                    ? [Color(hex: 0x0C1624), Color(hex: 0x15243A)]
                    : [Color(hex: 0xF4F8FE), Color(hex: 0xECF3FB)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer(minLength: 26)

                VStack(spacing: 6) {
                    Text("元气食光")
                        .font(.system(size: 34, weight: .black))
                        .foregroundStyle(colorScheme == .dark ? Color(hex: 0xEAF2FF) : Color(hex: 0x18304B))
                    Text(mode == .login ? "欢迎回来，继续你的计划" : "创建账号，开启科学饮食")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(colorScheme == .dark ? Color(hex: 0x9EB0C9) : Color(hex: 0x6A7D96))
                }

                VStack(alignment: .leading, spacing: 14) {
                    modeSwitch
                    fieldBlock(title: "邮箱", text: $email, secure: false)
                    fieldBlock(title: "密码", text: $password, secure: true)
                    if mode == .register {
                        fieldBlock(title: "确认密码", text: $confirmPassword, secure: true)
                    }
                    submitButton
                    appleButton
                }
                .padding(18)
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(colorScheme == .dark ? Color(hex: 0x162437) : Color.white)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(colorScheme == .dark ? Color.white.opacity(0.10) : Color(hex: 0xDFE7F3), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.24 : 0.08), radius: 16, x: 0, y: 8)
                .padding(.horizontal, 20)

                Spacer()

                Text(mode == .login ? "还没有账号？切换到注册即可创建。" : "已有账号？切换到登录即可进入。")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(colorScheme == .dark ? Color(hex: 0x8EA1BB) : Color(hex: 0x7B8CA2))
                    .padding(.bottom, 14)
            }
        }
    }

    private var modeSwitch: some View {
        HStack(spacing: 10) {
            Button("邮箱登录") { mode = .login }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(mode == .login ? AppPalette.deepGreen : Color(hex: 0x70819A))
                .background(mode == .login ? AppPalette.primarySoft : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            Button("注册账号") { mode = .register }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(mode == .register ? AppPalette.deepGreen : Color(hex: 0x70819A))
                .background(mode == .register ? AppPalette.primarySoft : Color.clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(4)
        .background((colorScheme == .dark ? Color.white.opacity(0.06) : Color(hex: 0xF3F6FB)), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    @ViewBuilder
    private func fieldBlock(title: String, text: Binding<String>, secure: Bool) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(colorScheme == .dark ? Color(hex: 0xB8C7DA) : Color(hex: 0x5E728C))
            Group {
                if secure {
                    SecureField("请输入\(title)", text: text)
                } else {
                    TextField("请输入\(title)", text: text)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                }
            }
            .font(.system(size: 16, weight: .semibold))
            .padding(.horizontal, 14)
            .frame(height: 50)
            .background((colorScheme == .dark ? Color(hex: 0x1D2E46) : Color(hex: 0xF5F8FC)), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(colorScheme == .dark ? Color.white.opacity(0.08) : Color(hex: 0xDEE8F4), lineWidth: 1)
            )
        }
    }

    private var submitButton: some View {
        Button {
            Task {
                if mode == .register, password != confirmPassword {
                    appState.errorMessage = "两次密码输入不一致"
                    return
                }
                await appState.login(account: email, password: password, isRegister: mode == .register)
            }
        } label: {
            HStack {
                if appState.isLoading { ProgressView().tint(.white) }
                Text(mode == .login ? "登录" : "注册并登录")
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(
                LinearGradient(
                    colors: [AppPalette.green, AppPalette.deepGreen],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
        }
    }

    private var appleButton: some View {
        SignInWithAppleButton(.signIn) { request in
            request.requestedScopes = [.fullName, .email]
        } onCompletion: { result in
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
        .signInWithAppleButtonStyle(colorScheme == .dark ? .white : .black)
        .frame(height: 48)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct SplashView: View {
    var body: some View {
        ZStack {
            AppPalette.pageGradient.ignoresSafeArea()

            VStack(spacing: 10) {
                Spacer()
                Image("slogan")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 220)
                Text("干净饮食，即使在外就餐。")
                    .font(.system(size: 18, weight: .light))
                    .foregroundStyle(AppPalette.textSecondary)
                Spacer()

                Capsule()
                    .fill(AppPalette.border)
                    .frame(width: 220, height: 3)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(AppPalette.green)
                            .frame(width: 126, height: 3)
                    }

                RoundedRectangle(cornerRadius: 999)
                    .fill(AppPalette.border)
                    .frame(width: 128, height: 5)
                    .padding(.bottom, 12)
            }
            .padding(.horizontal, 24)
        }
    }
}
