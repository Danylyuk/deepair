//
//  HandPoseDetector.swift
//  DeepAir
//
//  VNDetectHumanHandPoseRequest, одна рука (§3A.5). Дістає центроїд доступних
//  точок руки в нормалізованих координатах Vision (0…1).
//

import Vision
import CoreMedia

struct HandObservation {
    /// Нормалізована позиція опорної точки (центроїд), система Vision (0…1).
    let point: CGPoint
    let timestamp: TimeInterval
}

final class HandPoseDetector {

    private let request: VNDetectHumanHandPoseRequest = {
        let r = VNDetectHumanHandPoseRequest()
        r.maximumHandCount = 1
        return r
    }()

    /// Прогнати один кадр. Повертає опорну точку або nil, якщо руки немає.
    /// Викликати на фоновій черзі (де приходять sampleBuffer).
    func detect(in sampleBuffer: CMSampleBuffer) -> HandObservation? {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return nil }
        let timestamp = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sampleBuffer))

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        guard let observation = request.results?.first else { return nil }

        guard let tip = indexTip(of: observation) else { return nil }
        return HandObservation(point: tip, timestamp: timestamp)
    }

    /// Кінчик ВКАЗІВНОГО пальця (керування «ніби пультом», §user-feedback).
    /// Фолбек на центроїд, якщо кінчик не впевнений (рука під кутом тощо).
    private func indexTip(of observation: VNHumanHandPoseObservation) -> CGPoint? {
        if let tip = try? observation.recognizedPoint(.indexTip),
           tip.confidence >= CameraTuning.minConfidence {
            return tip.location
        }
        return centroid(of: observation)
    }

    /// Центроїд усіх точок руки з достатньою впевненістю (фолбек).
    private func centroid(of observation: VNHumanHandPoseObservation) -> CGPoint? {
        guard let points = try? observation.recognizedPoints(.all) else { return nil }

        var sumX: CGFloat = 0
        var sumY: CGFloat = 0
        var count: CGFloat = 0

        for (_, point) in points where point.confidence >= CameraTuning.minConfidence {
            sumX += point.location.x
            sumY += point.location.y
            count += 1
        }

        guard count > 0 else { return nil }
        return CGPoint(x: sumX / count, y: sumY / count)
    }
}
