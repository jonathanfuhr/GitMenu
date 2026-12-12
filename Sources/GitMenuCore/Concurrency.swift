import Foundation

extension Collection where Element: Sendable {
    /// Wie `map`, aber nebenläufig mit höchstens `limit` gleichzeitigen Aufgaben.
    /// Die Reihenfolge des Ergebnisses entspricht der Eingabe.
    public func concurrentMap<T: Sendable>(
        limit: Int,
        _ transform: @escaping @Sendable (Element) async -> T
    ) async -> [T] {
        let elements = Array(self)
        return await withTaskGroup(of: (Int, T).self) { group in
            var results = [T?](repeating: nil, count: elements.count)
            var next = 0
            for _ in 0..<Swift.min(limit, elements.count) {
                let index = next, element = elements[index]
                group.addTask { (index, await transform(element)) }
                next += 1
            }
            for await (index, value) in group {
                results[index] = value
                if next < elements.count {
                    let index = next, element = elements[index]
                    group.addTask { (index, await transform(element)) }
                    next += 1
                }
            }
            return results.map { $0! }
        }
    }
}
