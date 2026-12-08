import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:test/test.dart';

import 'support/surface.dart';

/// The types [type] names, each type argument, parameter, return, field and
/// alias among them, whatever their library.
Set<Element> _named(DartType type) => {
  if (type.alias case final InstantiatedTypeAliasElement alias) ...{
    alias.element,
    ...alias.typeArguments.expand(_named),
  },
  ...switch (type) {
    InterfaceType(:final InterfaceElement element, :final typeArguments) => {
      element,
      ...typeArguments.expand(_named),
    },
    FunctionType(
      :final DartType returnType,
      :final List<FormalParameterElement> formalParameters,
    ) =>
      {
        ..._named(returnType),
        for (final FormalParameterElement parameter in formalParameters)
          ..._named(parameter.type),
      },
    RecordType(:final positionalFields, :final namedFields) => {
      for (final RecordTypeField field in [...positionalFields, ...namedFields])
        ..._named(field.type),
    },
    TypeParameterType(:final DartType bound) => _named(bound),
    DynamicType() || VoidType() || NeverType() || InvalidType() => const {},
    _ => throw StateError('a type the walk does not know: $type'),
  },
};

/// Each public member of [element] beside the types its signature names,
/// and a type's supertypes beside it.
Map<String, Set<Element>> _members(Element element) => switch (element) {
  InterfaceElement() => {
    '${element.name}: its supertypes': {
      for (final InterfaceType supertype in [
        ?element.supertype,
        ...element.interfaces,
        ...element.mixins,
      ])
        ..._named(supertype),
    },
    ..._executables(element.name!, [
      ...element.constructors,
      ...element.getters,
      ...element.setters,
      ...element.methods,
    ]),
  },
  ExtensionElement(:final DartType extendedType) => {
    '${element.name}: its extended type': _named(extendedType),
    ..._executables(element.name!, [
      ...element.getters,
      ...element.setters,
      ...element.methods,
    ]),
  },
  TypeAliasElement(:final DartType aliasedType) => {
    element.name!: _named(aliasedType),
  },
  ExecutableElement(:final FunctionType type) => {element.name!: _named(type)},
  TopLevelVariableElement(:final DartType type) => {
    element.name!: _named(type),
  },
  _ => throw StateError('an export the walk does not know: $element'),
};

/// Each public one of [members], of the type or extension [owner], beside
/// the types its signature names.
Map<String, Set<Element>> _executables(
  String owner,
  List<ExecutableElement> members,
) => {
  for (final ExecutableElement member in members)
    if (member.isPublic) '$owner.${member.name ?? 'new'}': _named(member.type),
};

void main() {
  test('LOA-9: Every type a public member of the library names is exported '
      'by `lib/muster.dart`.', () async {
    final LibraryElement surface = await musterSurface();
    final Set<Element> exported = {
      ...surface.exportNamespace.definedNames2.values,
    };
    expect(exported, isNotEmpty);
    final Map<String, List<String>> unexported = {
      for (final Element element in exported)
        for (final MapEntry<String, Set<Element>>(:key, :value) in _members(
          element,
        ).entries)
          if ([
                for (final Element named in value)
                  if ((named.library?.uri.toString() ?? '').startsWith(
                        'package:muster/',
                      ) &&
                      !exported.contains(named))
                    named.name!,
              ]
              case final List<String> names when names.isNotEmpty)
            key: names..sort(),
    };
    expect(unexported, isEmpty);
  });
}
