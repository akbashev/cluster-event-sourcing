import SwiftCompilerPlugin
public import SwiftSyntax
import SwiftSyntaxBuilder
public import SwiftSyntaxMacros

public struct EventSourcedMacro: MemberMacro, ExtensionMacro {
  public static func expansion(
    of node: AttributeSyntax,
    providingMembersOf declaration: some DeclGroupSyntax,
    conformingTo protocols: [TypeSyntax],
    in context: some MacroExpansionContext
  ) throws -> [DeclSyntax] {
    [
      "public var sequenceNumber: Int64 = 0",
      "public var emitting = EmitQueue()",
    ]
  }

  public static func expansion(
    of node: AttributeSyntax,
    attachedTo declaration: some DeclGroupSyntax,
    providingExtensionsOf type: some TypeSyntaxProtocol,
    conformingTo protocols: [TypeSyntax],
    in context: some MacroExpansionContext
  ) throws -> [ExtensionDeclSyntax] {
    let decl: DeclSyntax = "extension \(type.trimmed): EventSourced {}"
    return [decl.cast(ExtensionDeclSyntax.self)]
  }
}

@main
struct EventSourcingPlugin: CompilerPlugin {
  let providingMacros: [any Macro.Type] = [
    EventSourcedMacro.self
  ]
}
