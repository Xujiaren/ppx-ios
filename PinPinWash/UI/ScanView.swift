import SwiftUI
import AVFoundation

final class ScanModel: NSObject, ObservableObject, AVCaptureMetadataOutputObjectsDelegate {
    let session = AVCaptureSession()
    private var onResult: ((String) -> Void)?
    private var done = false

    func start(_ onResult: @escaping (String) -> Void) {
        self.onResult = onResult
        self.done = false
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configure()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted { DispatchQueue.main.async { self.configure() } }
            }
        default:
            break
        }
    }

    private func configure() {
        DispatchQueue.global(qos: .userInitiated).async {
            self.session.beginConfiguration()
            if let device = AVCaptureDevice.default(for: .video),
               let input = try? AVCaptureDeviceInput(device: device),
               self.session.canAddInput(input) {
                self.session.addInput(input)
            }
            let output = AVCaptureMetadataOutput()
            if self.session.canAddOutput(output) {
                self.session.addOutput(output)
                output.setMetadataObjectsDelegate(self, queue: .main)
                if output.availableMetadataObjectTypes.contains(.qr) {
                    output.metadataObjectTypes = [.qr]
                }
            }
            self.session.commitConfiguration()
            self.session.startRunning()
        }
    }

    func stop() {
        DispatchQueue.global(qos: .userInitiated).async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard !done,
              let obj = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              obj.type == .qr,
              let value = obj.stringValue else { return }
        done = true
        onResult?(value)
    }
}

struct ScannerPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        v.previewLayer.session = session
        v.previewLayer.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}
}

struct ScanView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = ScanModel()
    let onResult: (String) -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScannerPreview(session: model.session).ignoresSafeArea()
            VStack {
                HStack(spacing: 0) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left").font(.system(size: 22)).foregroundColor(.white)
                            .frame(width: 44, height: 44)
                    }
                    Spacer()
                }.padding(.leading, 8)
                Spacer()
                Text("请扫二维码")
                    .font(.system(size: 15))
                    .foregroundColor(.white)
                    .padding(.bottom, 120)
            }
        }
        .onAppear {
            model.start { value in
                dismiss()
                onResult(value)
            }
        }
        .onDisappear { model.stop() }
    }
}