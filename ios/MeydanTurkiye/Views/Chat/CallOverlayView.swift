import SwiftUI
import AVFoundation

struct CallOverlayView: View {
    @EnvironmentObject private var store: MeydanStore

    var body: some View {
        let state = store.callState
        let peer = state.peer ?? UserProfile(id: "", displayName: "Kullanıcı", username: "kullanici")

        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x0A1020), Color(hex: 0x101C36), Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if state.isVideoCall && state.isCameraOn {
                LiveCameraPreview(useFrontCamera: state.useFrontCamera)
                    .ignoresSafeArea()
                    .opacity(0.88)
            }

            VStack(spacing: 24) {
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: state.isVideoCall ? "video.fill" : "phone.fill")
                        Text(state.isVideoCall ? "Görüntülü Arama" : "Sesli Arama")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.45))
                    .clipShape(Capsule())

                    Spacer()

                    if state.isVideoCall {
                        Button {
                            store.callState.useFrontCamera.toggle()
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath.camera.fill")
                                .font(.system(size: 18))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.black.opacity(0.45))
                                .clipShape(Circle())
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)

                Spacer()

                VStack(spacing: 12) {
                    UserAvatar(name: peer.displayName, avatarUrl: peer.avatarUrl, size: 96)
                        .shadow(color: .black.opacity(0.35), radius: 12)

                    Text(peer.displayName)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(.white)

                    Text(statusText(for: state))
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.82))
                }

                Spacer()

                if state.status == .incomingRinging {
                    HStack(spacing: 48) {
                        callCircleButton(icon: "phone.down.fill", label: "Reddet", bg: MeydanColors.crimson) {
                            store.declineOrEndCall()
                        }
                        callCircleButton(icon: "phone.fill", label: "Kabul Et", bg: MeydanColors.emerald) {
                            store.acceptCall()
                        }
                    }
                    .padding(.bottom, 42)
                } else {
                    HStack(spacing: 22) {
                        callCircleButton(
                            icon: state.isMuted ? "mic.slash.fill" : "mic.fill",
                            label: "Mikrofon",
                            bg: state.isMuted ? .white : Color.white.opacity(0.22),
                            fg: state.isMuted ? .black : .white
                        ) {
                            store.callState.isMuted.toggle()
                        }

                        callCircleButton(
                            icon: state.isSpeakerOn ? "speaker.wave.3.fill" : "speaker.slash.fill",
                            label: "Hoparlör",
                            bg: state.isSpeakerOn ? .white : Color.white.opacity(0.22),
                            fg: state.isSpeakerOn ? .black : .white
                        ) {
                            store.callState.isSpeakerOn.toggle()
                        }

                        if state.isVideoCall {
                            callCircleButton(
                                icon: state.isCameraOn ? "video.fill" : "video.slash.fill",
                                label: "Kamera",
                                bg: state.isCameraOn ? Color.white.opacity(0.22) : .white,
                                fg: state.isCameraOn ? .white : .black
                            ) {
                                store.callState.isCameraOn.toggle()
                            }
                        }

                        callCircleButton(icon: "phone.down.fill", label: "Kapat", bg: MeydanColors.crimson) {
                            store.declineOrEndCall()
                        }
                    }
                    .padding(.bottom, 42)
                }
            }
        }
    }

    private func statusText(for state: CallUiState) -> String {
        switch state.status {
        case .idle: return ""
        case .outgoingRinging: return "Çalıyor..."
        case .incomingRinging: return "Gelen \(state.isVideoCall ? "görüntülü" : "sesli") arama..."
        case .connected:
            let m = state.elapsedSeconds / 60
            let s = state.elapsedSeconds % 60
            return String(format: "%02d:%02d", m, s)
        }
    }

    private func callCircleButton(icon: String, label: String, bg: Color, fg: Color = .white, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(fg)
                    .frame(width: 60, height: 60)
                    .background(bg)
                    .clipShape(Circle())
                Text(label)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.88))
            }
        }
        .buttonStyle(.plain)
    }
}

struct LiveCameraPreview: UIViewRepresentable {
    let useFrontCamera: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> PreviewContainerView {
        let view = PreviewContainerView()
        context.coordinator.configure(in: view, front: useFrontCamera)
        return view
    }

    func updateUIView(_ uiView: PreviewContainerView, context: Context) {
        context.coordinator.updateCamera(front: useFrontCamera)
    }

    static func dismantleUIView(_ uiView: PreviewContainerView, coordinator: Coordinator) {
        coordinator.stop()
    }

    final class PreviewContainerView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    final class Coordinator {
        private let session = AVCaptureSession()
        private var currentFront = true
        private let queue = DispatchQueue(label: "meydan.call.camera")

        func configure(in view: PreviewContainerView, front: Bool) {
            currentFront = front
            view.previewLayer.session = session
            view.previewLayer.videoGravity = .resizeAspectFill
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard granted else { return }
                self?.setupSession(front: front)
            }
        }

        func updateCamera(front: Bool) {
            guard front != currentFront else { return }
            currentFront = front
            setupSession(front: front)
        }

        private func setupSession(front: Bool) {
            queue.async { [weak self] in
                guard let self else { return }
                self.session.beginConfiguration()
                for input in self.session.inputs {
                    self.session.removeInput(input)
                }
                let position: AVCaptureDevice.Position = front ? .front : .back
                if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
                   let input = try? AVCaptureDeviceInput(device: device),
                   self.session.canAddInput(input) {
                    self.session.addInput(input)
                }
                self.session.commitConfiguration()
                if !self.session.isRunning {
                    self.session.startRunning()
                }
            }
        }

        func stop() {
            queue.async { [weak self] in
                if self?.session.isRunning == true {
                    self?.session.stopRunning()
                }
            }
        }
    }
}
