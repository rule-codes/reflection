public enum Reflection {}

#if !hasFeature(Embedded)
    extension Reflection {
        public static func text<Subject>(of subject: Subject) -> String {
            if isNumberOrTruth(Subject.self) { return String(describing: subject) }
            return text(subject, in: Scope())
        }

        public static func name(of type: Any.Type) -> String {
            Name.short(_typeName(type, qualified: true))
        }
    }

    extension Reflection {
        private static func text(_ value: Any, in scope: Scope) -> String {
            switch value {
            case let string as String:
                return string.debugDescription

            case let character as Character:
                return String(character).debugDescription

            default:
                break
            }
            let mirror = Mirror(reflecting: value)
            switch mirror.displayStyle {
            case .optional:
                guard let wrapped = mirror.children.first else { return "nil" }
                return text(wrapped.value, in: scope)

            case .collection:
                return block(
                    open: "[",
                    close: "]",
                    empty: "[]",
                    children: mirror.children.enumerated().map { ("[\($0.offset)]: ", $0.element.value) },
                    in: scope
                )

            case .set:
                let elements = mirror.children.map { text($0.value, in: scope.inner) }.sorted()
                guard !elements.isEmpty else { return "Set([])" }
                return "Set([\n" + elements.map { "\(scope.indent)  \($0)" }.joined(separator: ",\n") + "\n\(scope.indent)])"

            case .dictionary:
                let entries = mirror.children.map { entry($0, in: scope.inner) }.sorted { $0 < $1 }
                guard !entries.isEmpty else { return "[:]" }
                return "[\n" + entries.map { "\(scope.indent)  \($0.key)\($0.value)" }.joined(separator: ",\n") + "\n\(scope.indent)]"

            case .enum:
                guard let payload = mirror.children.first else {
                    return ".\(String(describing: value))"
                }
                let name = payload.label ?? String(describing: value)
                let fields = Mirror(reflecting: payload.value)
                if fields.displayStyle == .tuple {
                    return ".\(name)"
                        + block(
                            open: "(",
                            close: ")",
                            empty: "()",
                            children: fields.children.map { ($0.label.flatMap(tupleLabel) ?? "", $0.value) },
                            in: scope
                        )
                }
                return ".\(name)" + block(open: "(", close: ")", empty: "()", children: [("", payload.value)], in: scope)

            case .tuple:
                return block(
                    open: "(",
                    close: ")",
                    empty: "()",
                    children: mirror.children.map { ($0.label.flatMap(tupleLabel) ?? "", $0.value) },
                    in: scope
                )

            case .struct, .class:
                let name = name(of: type(of: value))
                let isObject = mirror.displayStyle == .class
                guard let scope = isObject ? scope.opening(ObjectIdentifier(value as AnyObject)) : scope else { return "\(name)(...)" }
                return name
                    + block(
                        open: "(",
                        close: ")",
                        empty: "()",
                        children: mirror.children.map { ($0.label.map { "\($0): " } ?? "", $0.value) },
                        in: scope
                    )

            default:
                return String(describing: value)
            }
        }

        private static func entry(_ child: Mirror.Child, in scope: Scope) -> (key: String, value: String) {
            let pair = Mirror(reflecting: child.value).children.makeIterator()
            guard child.label == nil, let key = pair.next(), let value = pair.next() else {
                return (child.label.map { "\($0): " } ?? "", text(child.value, in: scope))
            }
            return ("\(text(key.value, in: scope)): ", text(value.value, in: scope))
        }

        private static func isNumberOrTruth<Subject>(_ type: Subject.Type) -> Bool {
            switch type {
            case is Int.Type, is Int8.Type, is Int16.Type, is Int32.Type, is Int64.Type,
                is UInt.Type, is UInt8.Type, is UInt16.Type, is UInt32.Type, is UInt64.Type,
                is Double.Type, is Float.Type, is Bool.Type:
                true

            default:
                false
            }
        }

        private static func tupleLabel(_ label: String) -> String? {
            label.hasPrefix(".") ? nil : "\(label): "
        }

        private static func block(
            open: String,
            close: String,
            empty: String,
            children: [(String, Any)],
            in scope: Scope
        ) -> String {
            guard !children.isEmpty else { return empty }
            let nested = scope.inner
            let inner = children.map { "\($0.0)\(text($0.1, in: nested))" }
            if inner.count == 1, !inner[0].contains("\n") {
                return "\(open)\(inner[0])\(close)"
            }
            return "\(open)\n" + inner.map { "\(scope.indent)  \($0)" }.joined(separator: ",\n") + "\n\(scope.indent)\(close)"
        }
    }
#endif
