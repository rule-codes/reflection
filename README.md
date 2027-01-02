# reflection

Use this package when you need the text and the type name of any Swift value, with the unstable parts of a type name rewritten.

Class: atom.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/reflection", branch: "main")`
- `.product(name: "Reflection", package: "reflection")`
- `.product(name: "Reflection Test Support", package: "reflection")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `Reflection` (library)
- `Reflection Test Support` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Reflection

- `Reflection` (enum)

### Reflection_Test_Support

- `Reflection.Laws` (enum)

## Laws

- `Reflection.Laws.dictionary(_:)`
- `Reflection.Laws.name(_:)`
- `Reflection.Laws.number(_:)`
- `Reflection.Laws.optional(_:)`
- `Reflection.Laws.parts(_:)`
- `Reflection.Laws.set(_:)`
- `Reflection.Laws.string(_:)`
