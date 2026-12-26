import CoreLocation
import Domain

public final class DefaultLocationProvider: NSObject, LocationProviding {
    private var manager: CLLocationManager?
    private var continuation: CheckedContinuation<Coordinate, Error>?

    override public init() {}

    public func currentCoordinate() async throws -> Coordinate {
        guard continuation == nil else { throw LocationError.requestInProgress }

        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            requestLocationIfAuthorized(makeManagerIfNeeded())
        }
    }

    private func makeManagerIfNeeded() -> CLLocationManager {
        if let manager { return manager }

        let created = CLLocationManager()
        created.delegate = self
        created.desiredAccuracy = kCLLocationAccuracyKilometer
        manager = created
        return created
    }

    private func requestLocationIfAuthorized(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            resume(with: .failure(LocationError.permissionDenied))
        @unknown default:
            resume(with: .failure(LocationError.permissionDenied))
        }
    }

    private func resume(with result: Result<Coordinate, Error>) {
        guard let continuation else { return }
        self.continuation = nil
        continuation.resume(with: result)
    }
}

/// CLLocationManager는 만든 스레드(메인)에서 콜백을 부름
extension DefaultLocationProvider: CLLocationManagerDelegate {
    public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard continuation != nil else { return }
        requestLocationIfAuthorized(manager)
    }

    public func locationManager(_: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        resume(with: .success(
            Coordinate(
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude
            )
        ))
    }

    public func locationManager(_: CLLocationManager, didFailWithError error: Error) {
        resume(with: .failure(DomainError.network(underlying: error)))
    }
}
