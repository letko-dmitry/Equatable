# Equatable

<p align="left">
<img src="https://img.shields.io/badge/Swift-6.2%2B-F05138?logo=swift&logoColor=white" alt="Swift 6.2+">
<img src="https://img.shields.io/badge/Platforms-macOS%2013%2C%20iOS%2016%2C%20watchOS%209-lightgrey" alt="Platforms">
<img src="https://img.shields.io/badge/License-MIT-blue" alt="MIT License">
</p>

A macro that makes final classes and actors `Equatable`. Swift synthesizes `==` for structs and enums; `@Equatable` writes the same comparison for reference types, at compile time.

```swift
import Equatable

@Equatable
final class Account {
    let id: Int
    var name: String

    init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

Account(id: 1, name: "Ann") == Account(id: 1, name: "Ann") // true
```

## Requirements

| Swift | Platforms                              |
|-------|----------------------------------------|
| 6.2+  | macOS 13.0+, iOS 16.0+, watchOS 9.0+   |

## Installation

```swift
dependencies: [
    .package(url: "https://github.com/letko-dmitry/Equatable.git", from: "1.0.0")
]
```

```swift
.target(
    name: "MyApp",
    dependencies: [
        .product(name: "Equatable", package: "Equatable")
    ]
)
```

## How It Works

`@Equatable` adds an extension with an `==` that returns `true` for the same instance and otherwise compares every stored instance property, in declaration order:

```swift
extension Account: Equatable {
    static func == (lhs: Account, rhs: Account) -> Bool {
        if lhs === rhs {
            return true
        }

        return lhs.id == rhs.id &&
        lhs.name == rhs.name
    }
}
```

- `let` and `var` properties are compared, `lazy` ones too, as are properties with `willSet`/`didSet` observers or a property wrapper. Static and computed properties are skipped. A type without stored properties compares by identity.
- `==` repeats the access level of the type: `public` and `package` stay, `private` becomes `fileprivate`.
- A comparison that reads a `nonisolated(unsafe)` property starts with `unsafe`, so a module built with strict memory safety gets no warning from it.
- When the type already lists `Equatable`, the macro adds only `==`. A class that lists `Hashable` gets its `==` too; write `hash(into:)` yourself.

## What the Compiler Will Stop You On

Mistakes are reported on your declaration, not inside generated code. A type will not build if:

- `@Equatable` sits on a class that is not `final`: a subclass would inherit an `==` that ignores its properties. A fix-it adds `final`.
- `@Equatable` sits on a struct or an enum: declare `Equatable` and Swift synthesizes `==`.
- the type gets `Equatable` from a superclass, such as `NSObject`, or from an extension: `@Equatable` only implements `==` for `Equatable` declared on the type itself.
- an actor has a stored `var` that is actor-isolated: the nonisolated `==` cannot read it. Declare it with `let`, or `nonisolated(unsafe)`.

## Concurrency and Isolation

An actor's `==` is nonisolated, so actors compare from any context.

In a module whose default isolation is `MainActor` (Swift 6.2 `defaultIsolation`, which new Xcode app targets turn on), a class and its conformance are main-actor isolated: `==` reads `var` properties, and comparisons run on the main actor. Comparing such a class from a nonisolated context does not compile; declare the class `nonisolated` to compare it there.

## Behaviour to Design Around

- **The same instance is always equal to itself**, even when a property is not, such as a `Double.nan`.
- **`#if` hides a property.** A stored property inside a conditional-compilation block is not compared, without a diagnostic.
- **A tuple pattern hides its properties.** `var (a, b) = (0, 0)` is not compared; declare one property per line.
- **Strict memory safety still sees unsafe types.** A property of an unsafe type, such as `UnsafeRawPointer`, makes the generated `==` warn: the macro can only mark the `nonisolated(unsafe)` reads it sees in the source.

## Playground

A runnable example lives in [`Sources/Playground/main.swift`](Sources/Playground/main.swift). Run it with:

```sh
swift run EquatablePlayground
```

## License

Equatable is available under the MIT license. See [LICENSE](LICENSE) for details.
