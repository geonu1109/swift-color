# swift-color

[English](README.md) · **한국어**

Swift용 색 공간 라이브러리입니다. 색 공간마다 값 타입이 따로 있고, 어느 공간이든 서로 변환할 수 있습니다.

```swift
import Color

var brand = OKLCH(lightness: 0.6, chroma: 0.15, hue: .degrees(250))
brand.hue += .degrees(30)

brand.gamutMapped(to: SRGB.self).hexString
```

지원하는 색 공간은 `SRGB`, `LinearSRGB`, `DisplayP3`, `HSL`, `HSV`, `OKLab`, `OKLCH`, `XYZ`이고, 직접 추가할 수도 있습니다.

## 설치

Swift Package Manager를 씁니다. `Package.swift`에 추가합니다.

```swift
dependencies: [
    .package(url: "https://github.com/geonu1109/swift-color.git", from: "2.0.0"),
],
```

그다음 타깃에 필요한 프로덕트를 넣습니다.

```swift
.target(name: "YourTarget", dependencies: [
    .product(name: "Color", package: "swift-color"),
    .product(name: "ColorUI", package: "swift-color"),
]),
```

| 프로덕트 | 내용 |
|---|---|
| `Color` | 색 공간, 변환, 색 영역 매핑, 색 비교 |
| `ColorUI` | SwiftUI, UIKit, AppKit, CoreGraphics 색으로 변환 |

Xcode에서는 **File ▸ Add Package Dependencies…** 에서 저장소 URL을 붙여 넣습니다.

## 사용법

### 만들고 고치기

```swift
let blue = SRGB(hex: "#3B82F6")!

var accent = blue.converted(to: OKLCH.self)
accent.lightness = 0.8
accent.chroma *= 0.5
accent.hue += .degrees(180)
accent.alpha = 0.9
```

`SRGB.red` 등은 표준 sRGB 색입니다. `OKLCH.red` 등은 lightness와 chroma가 모두 같아서 비슷한 밝기로 보입니다.

### 변환하기

```swift
let p3 = blue.converted(to: DisplayP3.self)
let hsl: HSL = blue.converted()
```

RGB 공간이 표현할 수 없는 색은 성분이 `0...1`을 벗어난 채로 유지됩니다. 그래서 변환해도 색 정보를 잃지 않습니다.

### 화면에 맞추기

```swift
let vivid = OKLCH(lightness: 0.7, chroma: 0.4, hue: .degrees(140))

vivid.isInGamut(of: SRGB.self)              // false
vivid.gamutMapped(to: SRGB.self)            // lightness와 hue를 유지하도록 chroma를 줄임
vivid.converted(to: SRGB.self).clamped()    // 성분별로 자름. 더 빠름
```

### 섞기

```swift
let red = OKLCH.red

red.mixed(with: .blue, amount: 0.5)
red.mixed(with: .blue, amount: 0.5, along: .longer)   // 색상환을 먼 쪽으로 돌아감
```

두 색은 같은 색 공간이어야 하고, 어느 공간에서 섞는지에 따라 중간색이 달라집니다. `OKLCH`는 선명함을 유지하고, `OKLab`은 두 색 사이를 직선으로 잇습니다. 무채색에는 hue가 없으므로, 무채색과 섞으면 다른 색의 hue를 유지합니다.

### 비교하기

```swift
blue.contrastRatio(to: SRGB.white)   // WCAG, 1...21
blue.difference(to: OKLCH.blue)      // ΔEOK, 약 0.02부터 눈에 띔
```

### 색온도 바꾸기

```swift
blue.adapted(from: 6500, to: 4000)    // 따뜻하게
blue.adapted(from: 6500, to: 10000)   // 차갑게
XYZ(temperature: 3000)                // 3000K 조명의 흰색
```

온도 단위는 켈빈이고 `1667...25000`으로 제한됩니다. 결과가 RGB 공간의 색 영역을 벗어날 수 있으니 화면에 표시하기 전에 `gamutMapped(to:)`를 씁니다.

### UI 프레임워크에서 쓰기

```swift
import Color
import ColorUI
import SwiftUI

struct Badge: View {
    var body: some View {
        Text("New").foregroundStyle(Color(OKLCH.blue))
    }
}
```

`UIColor(_:)`, `NSColor(_:)`, `cgColor`도 같은 방식입니다. 결과는 Display P3 색이라 광색역 색이 선명하게 유지되고, P3로도 표현할 수 없는 색은 맞춰서 줄입니다. `UIColor`와 `NSColor`는 `SRGB(_:)`로 다시 읽을 수 있습니다.

hue는 `LinearAlgebra`의 `Angle`입니다. `.degrees(250)`은 `import Color`만으로 쓸 수 있고, 타입 이름을 직접 적을 때는 `import LinearAlgebra`를 추가합니다.

### 색 공간 추가하기

CIE XYZ(D65)와 오가는 방법만 정의하면 다른 모든 공간과 변환됩니다.

```swift
struct CMY: ColorProtocol {
    var cyan, magenta, yellow: Double
    var alpha: Double

    var xyz: XYZ {
        SRGB(red: 1 - cyan, green: 1 - magenta, blue: 1 - yellow, alpha: alpha).xyz
    }

    func mixed(with other: CMY, amount: Double) -> CMY {
        CMY(xyz: SRGB(xyz: xyz).mixed(with: SRGB(xyz: other.xyz), amount: amount).xyz)
    }
}

extension CMY {
    init(xyz: XYZ) {
        let rgb = SRGB(xyz: xyz)
        self.init(cyan: 1 - rgb.red, magenta: 1 - rgb.green, yellow: 1 - rgb.blue, alpha: rgb.alpha)
    }
}
```

## 값의 범위

- `alpha`는 `0...1`, `OKLCH.chroma`는 `0` 이상으로 유지됩니다. hue는 한 바퀴를 넘으면 접히므로 370°는 10°와 같습니다.
- 나머지 성분은 넣은 값을 그대로 둡니다.
- 모든 색 공간의 기준 흰색은 D65입니다.

## 요구 사항

Swift 6.3+ · macOS 26 / iOS 26 / tvOS 26 / watchOS 26 / visionOS 26. 의존성은 `swift-linear-algebra` 하나뿐입니다.

## 라이선스

[MIT](LICENSE)
