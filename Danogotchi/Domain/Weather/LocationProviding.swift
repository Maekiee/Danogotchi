import Foundation

@MainActor
protocol LocationProviding: Sendable {
    func currentCoordinate() async throws -> Coordinate
}
