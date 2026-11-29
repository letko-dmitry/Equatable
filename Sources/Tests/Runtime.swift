//
//  Runtime.swift
//  Equatable
//
//  Created by Dzmitry Letko on 29/11/2026.
//

import Equatable
import Testing

struct RuntimeTests {
    @Test func `objects are equal when their stored properties are`() {
        let point = Point(x: 1, y: 2)

        #expect(point == Point(x: 1, y: 2))
        #expect(point != Point(x: 1, y: 3))
        #expect(point != Point(x: 2, y: 2))
    }

    @Test func `an object equals itself even when a property does not`() {
        let measurement = Measurement(value: .nan)
        let same = measurement

        #expect(measurement == same)
        #expect(measurement != Measurement(value: .nan))
    }

    @Test func `an actor compares its nonisolated properties`() {
        let session = Session(id: 1, cache: 2)

        #expect(session == Session(id: 1, cache: 2))
        #expect(session != Session(id: 1, cache: 3))
        #expect(session != Session(id: 2, cache: 2))
    }

    // The compiler still asks for `Equatable` when it comes with `Hashable`, so the type gets its `==`.
    @Test func `a hashable class uses the generated ==`() {
        #expect(Set([Tag(name: "a"), Tag(name: "a"), Tag(name: "b")]).count == 2)
    }
}

// MARK: - private
@Equatable
private final class Point {
    static let origin = 0

    let x: Int
    var y: Int {
        didSet { }
    }

    var sum: Int {
        x + y
    }

    init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }
}

@Equatable
private final class Measurement {
    let value: Double

    init(value: Double) {
        self.value = value
    }
}

@Equatable
private actor Session {
    let id: Int
    nonisolated(unsafe) var cache: Int

    init(id: Int, cache: Int) {
        self.id = id
        unsafe self.cache = cache
    }
}

@Equatable
private final class Tag: Hashable {
    let name: String

    init(name: String) {
        self.name = name
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(name)
    }
}
