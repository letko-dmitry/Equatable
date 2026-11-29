//
//  DefaultMainActorIsolation.swift
//  Equatable
//
//  Created by Dzmitry Letko on 29/11/2026.
//

import Equatable
import Testing

// This module is compiled with `-default-isolation MainActor`, as new Xcode app targets are. A class and its
// `Equatable` conformance are main-actor isolated here, so its `==` may read `var` properties; a `nonisolated`
// expansion could not. A `nonisolated` class and an actor compare from anywhere.

struct DefaultMainActorIsolationTests {
    @Test func `a class compares on the main actor`() {
        let account = Account(id: 1, name: "a")

        #expect(account == Account(id: 1, name: "a"))
        #expect(account != Account(id: 1, name: "b"))
    }

    @Test nonisolated func `a nonisolated class compares from a nonisolated context`() {
        let note = Note(text: "a")

        #expect(note == Note(text: "a"))
        #expect(note != Note(text: "b"))
    }

    @Test nonisolated func `an actor compares from a nonisolated context`() {
        let session = Session(id: 1)

        #expect(session == Session(id: 1))
        #expect(session != Session(id: 2))
    }
}

// MARK: - private
@Equatable
private final class Account {
    let id: Int
    var name: String

    init(id: Int, name: String) {
        self.id = id
        self.name = name
    }
}

@Equatable
nonisolated private final class Note {
    var text: String

    init(text: String) {
        self.text = text
    }
}

@Equatable
private actor Session {
    let id: Int

    init(id: Int) {
        self.id = id
    }
}
