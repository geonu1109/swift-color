import Color

extension ColorProtocol {
    /// The color handed to every UI framework.
    var displayable: DisplayP3 { gamutMapped(to: DisplayP3.self) }
}
