import Foundation

@MainActor
public protocol LocationProviding: Sendable {
    func currentCoordinate() async throws -> Coordinate
}
