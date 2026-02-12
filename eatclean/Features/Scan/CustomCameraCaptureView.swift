import SwiftUI
import AVFoundation
import PhotosUI
import UIKit
import Combine

struct CustomCameraCaptureView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @StateObject private var camera = LiveCameraManager()
    @State private var flashEnabled = false
    @State private var showGalleryPicker = false
    @State private var showHelpSheet = false
    @State private var showNoteEditor = false
    @State private var showScanComposer = false
    @State private var seedImages: [UIImage] = []
    @State private var noteText = ""
    @State private var shutterScale: CGFloat = 1.0

    var body: some View {
        ZStack {
            cameraLayer
                .ignoresSafeArea()

            Color.black.opacity(0.26)
                .ignoresSafeArea()

            viewfinderOverlay

            VStack(spacing: 0) {
                topBar
                Spacer()
                if !seedImages.isEmpty {
                    selectionHintBar
                }
                bottomPanel
            }

            if camera.permissionDenied {
                permissionFallback
            }

            if showNoteEditor {
                noteEditorOverlay
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }
        }
        .statusBarHidden(false)
        .onAppear { camera.start() }
        .onDisappear { camera.stop() }
        .onReceive(camera.$capturedImage) { image in
            guard let image else { return }
            seedImages.append(image.resized(maxSide: 1600))
            let impact = UIImpactFeedbackGenerator(style: .medium)
            impact.impactOccurred()
        }
        .sheet(isPresented: $showGalleryPicker) {
            CameraGalleryPicker(selectionLimit: 0) { images in
                guard !images.isEmpty else { return }
                seedImages.append(contentsOf: images.map { $0.resized(maxSide: 1600) })
            }
        }
        .sheet(isPresented: $showHelpSheet) {
            CameraHelpSheet()
        }
        .fullScreenCover(isPresented: $showScanComposer) {
            ScanView(initialMode: .food, initialImages: seedImages, initialNote: noteText)
                .environmentObject(appState)
        }
    }

    private var cameraLayer: some View {
        Group {
            if camera.permissionDenied {
                LinearGradient(
                    colors: [Color(hex: 0x121826), Color(hex: 0x1B2840)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                CameraPreviewContainer(session: camera.session)
            }
        }
    }

    private var topBar: some View {
        HStack {
            topControlButton(icon: "xmark") { dismiss() }
            Spacer()
            topControlButton(icon: flashEnabled ? "bolt.fill" : "bolt.slash.fill") {
                flashEnabled.toggle()
            }
            Spacer()
            topControlButton(icon: "questionmark") { showHelpSheet = true }
        }
        .padding(.horizontal, 26)
        .padding(.top, 10)
    }

    private func topControlButton(icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 66, height: 66)
                .background(Color.white.opacity(0.16), in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
    }

    private var viewfinderOverlay: some View {
        GeometryReader { geo in
            let frameWidth = geo.size.width - 68
            let frameHeight = min(geo.size.height * 0.45, frameWidth * 1.04)
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .stroke(Color(hex: 0x47F2B2), lineWidth: 5)
                .background(
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                )
                .shadow(color: Color(hex: 0x2EEFA9).opacity(0.52), radius: 14, x: 0, y: 0)
                .frame(width: frameWidth, height: frameHeight)
                .position(x: geo.size.width / 2, y: geo.size.height * 0.5)
        }
        .ignoresSafeArea()
    }

    private var bottomPanel: some View {
        VStack(spacing: 18) {
            HStack {
                sideToolButton(title: "相册", icon: "photo.on.rectangle") {
                    showGalleryPicker = true
                }

                Spacer(minLength: 8)

                captureButton

                Spacer(minLength: 8)

                sideToolButton(title: "描述", icon: "text.justify") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        showNoteEditor = true
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 22)
        }
        .padding(.top, 14)
        .background(
            LinearGradient(
                colors: [Color.black.opacity(0.54), Color.black.opacity(0.90)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    private func sideToolButton(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(width: 86)
            .padding(.vertical, 8)
        }
    }

    private var captureButton: some View {
        Button {
            if seedImages.isEmpty {
                guard !camera.permissionDenied else { return }
                withAnimation(.spring(response: 0.25, dampingFraction: 0.72)) {
                    shutterScale = 0.9
                }
                camera.capturePhoto(flashEnabled: flashEnabled)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        shutterScale = 1.0
                    }
                }
            } else {
                let impact = UIImpactFeedbackGenerator(style: .soft)
                impact.impactOccurred()
                showScanComposer = true
            }
        } label: {
            ZStack {
                if seedImages.isEmpty {
                    Circle()
                        .stroke(Color.white.opacity(0.94), lineWidth: 7)
                        .frame(width: 102, height: 102)
                    Circle()
                        .fill(Color.white)
                        .frame(width: 82, height: 82)
                } else {
                    Circle()
                        .stroke(Color.white.opacity(0.92), lineWidth: 6)
                        .frame(width: 102, height: 102)
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x34C0FF), Color(hex: 0x1F7FEF)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 82, height: 82)
                    Image(systemName: "checkmark")
                        .font(.system(size: 34, weight: .black))
                        .foregroundStyle(.white)
                }
            }
            .scaleEffect(shutterScale)
        }
    }

    private var selectionHintBar: some View {
        HStack(spacing: 10) {
            Text("已选择 \(seedImages.count) 张图片")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Color.black.opacity(0.34), in: Capsule())

            if !noteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text("已添加描述")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x7FFFE2))
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(Color.black.opacity(0.34), in: Capsule())
            }

            Spacer()

            Button("清空") {
                seedImages.removeAll()
            }
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(.white.opacity(0.95))
            .padding(.horizontal, 12)
            .frame(height: 32)
            .background(Color.white.opacity(0.18), in: Capsule())
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 10)
    }

    private var permissionFallback: some View {
        VStack(spacing: 14) {
            Image(systemName: "camera.metering.none")
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(.white)
            Text("请在系统设置中开启相机权限")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
            Button("打开设置") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Color(hex: 0x1D7EEB))
            .frame(width: 120, height: 42)
            .background(Color.white, in: Capsule())
        }
        .padding(24)
        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var noteEditorOverlay: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        showNoteEditor = false
                    }
                }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("补充描述")
                        .font(.system(size: 21, weight: .black))
                        .foregroundStyle(Color(hex: 0x10233F))
                    Spacer()
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            showNoteEditor = false
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color(hex: 0x5E738E))
                            .frame(width: 30, height: 30)
                            .background(Color(hex: 0xEAF2FD), in: Circle())
                    }
                }

                Text("例如：今天是训练后晚餐，少油、不要太辣。")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color(hex: 0x617793))

                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(hex: 0xF4F8FF))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: 0xD9E6F7), lineWidth: 1))
                        .frame(height: 138)

                    TextEditor(text: $noteText)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .frame(height: 138)
                        .background(Color.clear)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color(hex: 0x12263F))

                    if noteText.isEmpty {
                        Text("输入口味偏好、用餐场景、禁忌食材等")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color(hex: 0x96A8BF))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 16)
                            .allowsHitTesting(false)
                    }
                }

                HStack {
                    Spacer()
                    Text("\(noteText.count)/120")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x7E92AB))
                }

                HStack(spacing: 10) {
                    Button("取消") {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            showNoteEditor = false
                        }
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(hex: 0x43617F))
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(Color(hex: 0xEAF1FC), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Button("保存描述") {
                        if noteText.count > 120 {
                            noteText = String(noteText.prefix(120))
                        }
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            showNoteEditor = false
                        }
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: 0x35B3FF), Color(hex: 0x1F7FEF)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                }
            }
            .padding(18)
            .frame(maxWidth: 360)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(hex: 0xDCE7F5), lineWidth: 1))
            .shadow(color: Color.black.opacity(0.2), radius: 28, x: 0, y: 14)
            .padding(.horizontal, 24)
        }
    }
}

private struct CameraHelpSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 14) {
                Text("使用提示")
                    .font(.system(size: 22, weight: .black))
                Text("1. 将食物放在绿色取景框内。")
                Text("2. 点击中间快门完成拍摄。")
                Text("3. 点击描述可补充文字信息。")
                Text("4. 点击相册从本地导入照片。")
                Spacer()
            }
            .font(.system(size: 16, weight: .medium))
            .padding(20)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

private final class LiveCameraManager: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()

    @Published var permissionDenied = false
    @Published var capturedImage: UIImage?

    private let output = AVCapturePhotoOutput()
    private let queue = DispatchQueue(label: "eatclean.camera.session")
    private var configured = false

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            permissionDenied = false
            configureAndStartSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.permissionDenied = !granted
                    if granted {
                        self.configureAndStartSession()
                    }
                }
            }
        default:
            permissionDenied = true
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    func capturePhoto(flashEnabled: Bool) {
        queue.async {
            guard self.session.isRunning else { return }
            let settings = AVCapturePhotoSettings()
            if self.supportsFlash(flashEnabled ? .on : .off) {
                settings.flashMode = flashEnabled ? .on : .off
            }
            settings.isHighResolutionPhotoEnabled = true
            self.output.capturePhoto(with: settings, delegate: self)
        }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else { return }

        DispatchQueue.main.async {
            self.capturedImage = image
        }
    }

    private func configureAndStartSession() {
        queue.async {
            if !self.configured {
                self.configured = self.configureSession()
            }
            guard self.configured else { return }
            if !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    private func configureSession() -> Bool {
        session.beginConfiguration()
        session.sessionPreset = .photo

        defer { session.commitConfiguration() }

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera) else {
            return false
        }

        if session.canAddInput(input) {
            session.addInput(input)
        } else {
            return false
        }

        if session.canAddOutput(output) {
            session.addOutput(output)
        } else {
            return false
        }

        output.maxPhotoQualityPrioritization = .quality
        return true
    }

    private func supportsFlash(_ mode: AVCaptureDevice.FlashMode) -> Bool {
        output.supportedFlashModes.contains(mode)
    }
}

private struct CameraPreviewContainer: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> CameraPreviewView {
        let view = CameraPreviewView()
        view.previewLayer.videoGravity = .resizeAspectFill
        view.previewLayer.session = session
        return view
    }

    func updateUIView(_ uiView: CameraPreviewView, context: Context) {
        if uiView.previewLayer.session !== session {
            uiView.previewLayer.session = session
        }
        uiView.previewLayer.connection?.videoOrientation = .portrait
    }
}

private final class CameraPreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    var previewLayer: AVCaptureVideoPreviewLayer {
        guard let layer = self.layer as? AVCaptureVideoPreviewLayer else {
            fatalError("Camera preview layer not available")
        }
        return layer
    }
}

private struct CameraGalleryPicker: UIViewControllerRepresentable {
    let selectionLimit: Int
    let onPick: ([UIImage]) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = selectionLimit
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        private let onPick: ([UIImage]) -> Void

        init(onPick: @escaping ([UIImage]) -> Void) {
            self.onPick = onPick
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard !results.isEmpty else {
                onPick([])
                return
            }

            let group = DispatchGroup()
            var images: [UIImage] = []
            let lock = NSLock()

            for result in results {
                guard result.itemProvider.canLoadObject(ofClass: UIImage.self) else { continue }
                group.enter()
                result.itemProvider.loadObject(ofClass: UIImage.self) { object, _ in
                    if let image = object as? UIImage {
                        lock.lock()
                        images.append(image)
                        lock.unlock()
                    }
                    group.leave()
                }
            }

            group.notify(queue: .main) {
                self.onPick(images)
            }
        }
    }
}
