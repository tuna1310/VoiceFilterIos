import SwiftUI
import AVFoundation

public struct CameraPreviewView: UIViewRepresentable {
    public let previewLayer: AVCaptureVideoPreviewLayer?

    public init(previewLayer: AVCaptureVideoPreviewLayer?) {
        self.previewLayer = previewLayer
    }

    public func makeUIView(context: Context) -> PreviewContainerView {
        let view = PreviewContainerView()
        view.backgroundColor = .black
        if let previewLayer = previewLayer {
            view.layer.addSublayer(previewLayer)
        }
        return view
    }

    public func updateUIView(_ uiView: PreviewContainerView, context: Context) {
        if let previewLayer = previewLayer, previewLayer.superlayer !== uiView.layer {
            uiView.layer.sublayers?.forEach { if $0 is AVCaptureVideoPreviewLayer { $0.removeFromSuperlayer() } }
            uiView.layer.addSublayer(previewLayer)
        }
    }

    public class PreviewContainerView: UIView {
        public override func layoutSubviews() {
            super.layoutSubviews()
            layer.sublayers?.forEach { sub in
                if sub is AVCaptureVideoPreviewLayer {
                    sub.frame = bounds
                }
            }
        }
    }
}
