import Foundation

enum Benchmark {
    static func measure<T>(_ block: () throws -> T) rethrows -> (result: T, ms: Double) {
        let start = DispatchTime.now().uptimeNanoseconds
        let result = try block()
        let end = DispatchTime.now().uptimeNanoseconds
        return (result, Double(end - start) / 1_000_000)
    }

    static func measureAsync<T>(_ block: () async throws -> T) async rethrows -> (result: T, ms: Double) {
        let start = DispatchTime.now().uptimeNanoseconds
        let result = try await block()
        let end = DispatchTime.now().uptimeNanoseconds
        return (result, Double(end - start) / 1_000_000)
    }
}
