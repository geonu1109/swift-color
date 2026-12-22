// `OKLCH.hue` and friends are `Angle` values, and `mixed(with:amount:in:along:)`
// takes an `Arc`, so both names appear in `Color`'s public API and have to be
// nameable by anyone importing it. Re-exporting keeps `import Color` sufficient
// while still letting a project depend on `Geometry` alone.
@_exported import Geometry
