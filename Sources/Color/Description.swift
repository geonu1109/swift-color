/// A CSS-like description, such as `oklch(0.7 0.15 250 / 1)`.
func describe(_ space: String, _ components: Double..., alpha: Double) -> String {
    "\(space)(\(components.map(formatted).joined(separator: " ")) / \(formatted(alpha)))"
}

/// Rounds to three decimal places and drops a trailing `.0`.
private func formatted(_ value: Double) -> String {
    let rounded = (value * 1000).rounded() / 1000
    return Int(exactly: rounded).map(String.init) ?? "\(rounded)"
}
