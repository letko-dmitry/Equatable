//
//  Equatable.swift
//  Equatable
//
//  Created by Dzmitry Letko on 17/02/2025.
//

public import SwiftSyntax
public import SwiftSyntaxMacros

import SwiftDiagnostics
import SwiftSyntaxBuilder

public enum Equatable: ExtensionMacro {
    public static func expansion(of node: SwiftSyntax.AttributeSyntax, attachedTo declaration: some SwiftSyntax.DeclGroupSyntax, providingExtensionsOf type: some SwiftSyntax.TypeSyntaxProtocol, conformingTo protocols: [SwiftSyntax.TypeSyntax], in context: some SwiftSyntaxMacros.MacroExpansionContext) throws -> [SwiftSyntax.ExtensionDeclSyntax] {
        guard validatePlacement(of: declaration, at: node, in: context) else { return [] }

        let type = type.trimmed

        // The compiler leaves `Equatable` out of `protocols` when the type lists it, inherits it from a superclass, or gets it from an extension.
        guard !protocols.isEmpty || declaration.inheritanceClause?.inheritedTypes.contains(where: \.isEquatable) == true else {
            let message = MacroExpansionErrorMessage("`\(type)` conforms to `Equatable` through a superclass or an extension; `@Equatable` only implements `==` for `Equatable` declared on the type itself")

            context.diagnose(Diagnostic(node: node, message: message))

            return []
        }

        let variables = declaration.memberBlock.members
            .compactMap { $0.decl.as(VariableDeclSyntax.self) }
            .filter { !$0.modifiers.contains(.static, .class) && $0.bindings.contains(where: \.isStored) }

        if declaration.is(ActorDeclSyntax.self) {
            let isolated = variables.filter { $0.bindingSpecifier.tokenKind == .keyword(.var) && !$0.modifiers.contains(.nonisolated) }

            for variable in isolated {
                let names = variable.bindings.map(\.pattern.trimmedDescription).joined(separator: ", ")
                let message = MacroExpansionErrorMessage("Actor-isolated `var \(names)` can't be read by the nonisolated `==`; declare it with `let`")

                context.diagnose(Diagnostic(node: variable.bindingSpecifier, message: message))
            }

            guard isolated.isEmpty else { return [] }
        }

        let properties = variables
            .flatMap(\.bindings)
            .filter(\.isStored)
            .compactMap { $0.pattern.as(IdentifierPatternSyntax.self) }
            .map(\.identifier.text)

        return try [
            ExtensionDeclSyntax("extension \(type)\(raw: protocols.isEmpty ? "" : ": Equatable")") {
                try FunctionDeclSyntax("\(accessModifiers(of: declaration))static func == (lhs: \(type), rhs: \(type)) -> Bool") {
                    if properties.isEmpty {
                        "lhs === rhs"
                    } else {
                        "if lhs === rhs { return true }\n\n"
                        "return \(raw: unsafeMarker(for: variables))\(raw: properties.lazy.map { "lhs.\($0) == rhs.\($0)" }.joined(separator: " &&\n"))"
                    }
                }
            }
        ]
    }
}

// MARK: - private
private extension Equatable {
    static func validatePlacement(of declaration: some DeclGroupSyntax, at node: AttributeSyntax, in context: some MacroExpansionContext) -> Bool {
        if let classDecl = declaration.as(ClassDeclSyntax.self), !classDecl.modifiers.contains(.final) {
            let message = MacroExpansionErrorMessage("`@Equatable` can only be applied to a final class, since `==` inherited by a subclass would ignore the subclass's properties")
            let fixIts = classDecl.modifiers.contains(.open) ? [] : [finalFixIt(for: classDecl)]

            context.diagnose(Diagnostic(node: classDecl.classKeyword, message: message, fixIts: fixIts))

            return false
        }

        guard declaration.is(ClassDeclSyntax.self) || declaration.is(ActorDeclSyntax.self) else {
            let message = MacroExpansionErrorMessage(
                "`@Equatable` can only be applied to a final class or an actor; structs and enums get a synthesized `==` by conforming to `Equatable`"
            )

            context.diagnose(Diagnostic(node: node, message: message))

            return false
        }

        return true
    }

    static func accessModifiers(of declaration: some DeclGroupSyntax) -> DeclModifierListSyntax {
        // `private` becomes `fileprivate`: a `private` `==` would be less visible than the conformance it implements.
        let keywords: [TokenKind: TokenKind] = [
            .keyword(.public): .keyword(.public),
            .keyword(.package): .keyword(.package),
            .keyword(.private): .keyword(.fileprivate),
            .keyword(.fileprivate): .keyword(.fileprivate)
        ]

        return DeclModifierListSyntax {
            declaration.modifiers.compactMap { modifier in
                keywords[modifier.name.tokenKind].map { tokenKind in
                    DeclModifierSyntax(name: TokenSyntax(tokenKind, leadingTrivia: .newline, trailingTrivia: .space, presence: .present))
                }
            }
        }
    }

    // Strict memory safety reports every read of a `nonisolated(unsafe)` property, and only the expansion can mark it.
    static func unsafeMarker(for variables: [VariableDeclSyntax]) -> String {
        #if canImport(SwiftSyntax602)
        variables.contains { $0.modifiers.contains(where: \.isNonisolatedUnsafe) } ? "unsafe " : ""
        #else
        "" // swift-syntax before 602 parses `unsafe` as an identifier
        #endif
    }

    static func finalFixIt(for classDecl: ClassDeclSyntax) -> FixIt {
        var finalClassDecl = classDecl
        finalClassDecl.modifiers.append(DeclModifierSyntax(name: .keyword(.final, leadingTrivia: classDecl.classKeyword.leadingTrivia, trailingTrivia: .space)))
        finalClassDecl.classKeyword.leadingTrivia = []

        return FixIt(message: MacroExpansionFixItMessage("Add `final`"), changes: [.replace(oldNode: Syntax(classDecl), newNode: Syntax(finalClassDecl))])
    }
}

// MARK: - private
private extension DeclModifierListSyntax {
    func contains(_ keywords: Keyword...) -> Bool {
        contains { modifier in
            keywords.contains { modifier.name.tokenKind == .keyword($0) }
        }
    }
}

// MARK: - private
private extension DeclModifierSyntax {
    var isNonisolatedUnsafe: Bool {
        name.tokenKind == .keyword(.nonisolated) && detail?.detail.text == "unsafe"
    }
}

// MARK: - private
private extension PatternBindingSyntax {
    var isStored: Bool {
        switch accessorBlock?.accessors {
        case nil: true
        case .getter: false
        case .accessors(let accessors): accessors.allSatisfy { [.keyword(.willSet), .keyword(.didSet)].contains($0.accessorSpecifier.tokenKind) }
        }
    }
}

// MARK: - private
private extension InheritedTypeSyntax {
    var isEquatable: Bool {
        ["Equatable", "Swift.Equatable"].contains(type.trimmedDescription)
    }
}
