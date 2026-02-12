import SwiftUI
import PhotosUI
import UIKit

struct ScanView: View {
    enum Mode: String, CaseIterable {
        case menu = "菜单扫描"
        case food = "拍照记录"
    }

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @State private var mode: Mode = .menu
    @State private var note = ""
    @State private var images: [UIImage] = []
    @State private var showPhotoLibrary = false
    @State private var showCamera = false
    @State private var isSubmitting = false

    init(initialMode: Mode = .food, initialImages: [UIImage] = [], initialNote: String = "") {
        _mode = State(initialValue: initialMode)
        _images = State(initialValue: initialImages)
        _note = State(initialValue: initialNote)
    }

    var body: some View {
        NavigationView {
            ZStack {
                AppPalette.pageGradient.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 12) {
                        topBar
                        modePicker
                        usageHint
                        imageArea
                        noteArea
                        submitButton
                        resultArea
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 40)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showCamera) {
                CameraPicker { img in
                    if let img { images.append(img.resized(maxSide: 1600)) }
                }
            }
            .sheet(isPresented: $showPhotoLibrary) {
                PhotoLibraryPicker(selectionLimit: 6) { pickedImages in
                    guard !pickedImages.isEmpty else { return }
                    images.append(contentsOf: pickedImages.map { $0.resized(maxSide: 1600) })
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var modePicker: some View {
        AppCard {
            HStack(spacing: 10) {
                modeButton(.menu)
                modeButton(.food)
            }
        }
    }

    private func modeButton(_ target: Mode) -> some View {
        let selected = mode == target
        return Button(target.rawValue) {
            mode = target
        }
        .font(.system(size: 15, weight: .semibold))
        .foregroundStyle(selected ? AppPalette.textPrimary : AppPalette.textSecondary)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(selected ? AppPalette.primarySoft : AppPalette.cardAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(selected ? AppPalette.green.opacity(0.45) : AppPalette.border, lineWidth: 1)
        )
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(AppPalette.textPrimary)
                    .frame(width: 34, height: 34)
                    .background(AppPalette.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppPalette.border, lineWidth: 1))
            }
            Spacer()
            Text("扫描")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(AppPalette.textPrimary)
            Spacer()
            Color.clear.frame(width: 34, height: 34)
        }
    }

    private var usageHint: some View {
        AppCard {
            let usage = mode == .menu ? appState.usage.menuScan : appState.usage.mealRecord
            HStack {
                Text(mode == .menu ? "菜单扫描额度" : "餐食记录额度")
                    .foregroundStyle(AppPalette.textSecondary)
                Spacer()
                Text(usage.unlimited ? "无限" : "剩余 \(usage.remaining)")
                    .foregroundStyle(usage.unlimited || usage.remaining > 0 ? AppPalette.deepGreen : AppPalette.danger)
                    .font(.system(size: 15, weight: .semibold))
            }
        }
    }

    private var imageArea: some View {
        AppCard {
            VStack(spacing: 10) {
                HStack {
                    Button {
                        showPhotoLibrary = true
                    } label: {
                        Label("相册", systemImage: "photo.on.rectangle.angled")
                    }
                    .buttonStyle(AppSecondaryButtonStyle())
                    .frame(width: 130)

                    Button {
                        showCamera = true
                    } label: {
                        Label("拍照", systemImage: "camera.fill")
                    }
                    .buttonStyle(AppSecondaryButtonStyle())
                    .frame(width: 130)

                    Spacer()

                    if !images.isEmpty {
                        Button("清空") { images.removeAll() }
                            .foregroundStyle(AppPalette.danger)
                            .font(.system(size: 13, weight: .semibold))
                    }
                }

                if images.isEmpty {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppPalette.cardAlt)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppPalette.border, lineWidth: 1))
                        .frame(height: 220)
                        .overlay {
                            VStack(spacing: 8) {
                                Image("riceball_camera")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 96, height: 96)
                                Text(mode == .menu ? "添加菜单照片，识别推荐菜品" : "添加食物照片，自动生成记录")
                                    .foregroundStyle(AppPalette.textSecondary)
                                    .font(.subheadline)
                            }
                        }
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(Array(images.enumerated()), id: \.offset) { idx, img in
                                ZStack(alignment: .topTrailing) {
                                    Image(uiImage: img)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 156, height: 156)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                    Button {
                                        images.remove(at: idx)
                                    } label: {
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 22))
                                            .foregroundStyle(.white, .black.opacity(0.65))
                                    }
                                    .offset(x: 7, y: -7)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var noteArea: some View {
        AppCard {
            TextField(mode == .menu ? "备注（例如：我准备晚餐）" : "备注（例如：训练后加餐）", text: $note)
                .textFieldStyle(.roundedBorder)
        }
    }

    private var submitButton: some View {
        Button {
            Task {
                isSubmitting = true
                let dataList = images.compactMap { $0.jpegData(compressionQuality: 0.85) }
                if mode == .menu {
                    await appState.scanMenu(imageDataList: dataList, note: note)
                } else {
                    await appState.createFoodRecord(imageDataList: dataList, note: note)
                }
                isSubmitting = false
            }
        } label: {
            HStack {
                if isSubmitting { ProgressView().tint(.white) }
                Text(mode == .menu ? "开始扫描" : "提交记录")
            }
        }
        .buttonStyle(AppPrimaryButtonStyle())
        .disabled(images.isEmpty || isSubmitting)
    }

    @ViewBuilder
    private var resultArea: some View {
        if mode == .menu, let result = appState.latestScanResult {
            AppCard {
                AppSectionTitle(title: "扫描结果")
                if !result.summary.isEmpty {
                    Text(result.summary)
                        .font(.subheadline)
                }
                if !result.recognizedText.isEmpty {
                    Text(result.recognizedText)
                        .font(.caption)
                        .foregroundStyle(AppPalette.textSecondary)
                        .padding(.top, 2)
                }
                Divider().padding(.vertical, 2)
                ForEach(result.items) { item in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name).font(.subheadline.weight(.semibold))
                            Text(item.scoreLabel.isEmpty ? "评分 \(item.score)" : item.scoreLabel)
                                .font(.caption)
                                .foregroundStyle(AppPalette.textSecondary)
                        }
                        Spacer()
                        Text("\(item.kcal) kcal")
                            .font(.subheadline)
                    }
                    .padding(.vertical, 4)
                }
            }
        }
    }
}

private struct PhotoLibraryPicker: UIViewControllerRepresentable {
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
        let onPick: ([UIImage]) -> Void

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
            var output: [UIImage] = []
            let lock = NSLock()

            for result in results {
                if result.itemProvider.canLoadObject(ofClass: UIImage.self) {
                    group.enter()
                    result.itemProvider.loadObject(ofClass: UIImage.self) { object, _ in
                        if let image = object as? UIImage {
                            lock.lock()
                            output.append(image)
                            lock.unlock()
                        }
                        group.leave()
                    }
                }
            }

            group.notify(queue: .main) {
                self.onPick(output)
            }
        }
    }
}

private struct CameraPicker: UIViewControllerRepresentable {
    let onPick: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPick: (UIImage?) -> Void

        init(onPick: @escaping (UIImage?) -> Void) {
            self.onPick = onPick
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onPick(info[.originalImage] as? UIImage)
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onPick(nil)
            picker.dismiss(animated: true)
        }
    }
}
