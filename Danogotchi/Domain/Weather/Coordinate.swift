import Foundation

/// CoreLocation에 의존하지 않는 위경도 좌표
public struct Coordinate: Sendable {
    let latitude: Double
    let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}
