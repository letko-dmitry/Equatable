//
//  Equatable.swift
//  Equatable
//
//  Created by Dzmitry Letko on 17/02/2025.
//

/**
 Makes a final class or an actor `Equatable` by comparing its stored instance properties.

 The generated `==` returns `true` for the same instance, then compares every stored instance property in
 declaration order: `let` and `var` properties, `lazy` ones, ones with `willSet` or `didSet` observers and ones with a
 property wrapper. Static and computed properties are skipped. `==` gets the access level of the type, with `private`
 widened to `fileprivate`.

 ```swift
 import Equatable

 @Equatable
 final class Account {
     let id: Int
     var name: String
 }
 ```

 - Important: A class must be `final`, since a subclass would inherit an `==` that ignores its own properties; the
   diagnostic offers a fix-it that adds `final`. An actor's `==` is nonisolated, so every stored `var` of an actor has
   to be `nonisolated(unsafe)`; declare the others with `let`.

 - Important: When the type lists `Equatable` itself, only `==` is added. When it gets `Equatable` from a superclass or
   from an extension, the macro reports an error and adds nothing.

 - Note: Properties inside `#if` and properties declared with a tuple pattern, `var (a, b) = (0, 0)`, are not compared.
 */
@attached(extension, conformances: Equatable, names: named(==))
public macro Equatable() = #externalMacro(module: "EquatableMacros", type: "Equatable")
