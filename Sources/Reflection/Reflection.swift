@frozen public enum Reflection {}

#if !hasFeature(Embedded)
    extension Reflection {
        public static func text<Subject>(of subject: Subject) -> String {
            if isNumberOrTruth(Subject.self) { return String(describing: subject) }
            return text(subject, indent: "")
        }

        public static func name(of type: Any.Type) -> String {
            let name = _typeName(type, qualified: true)
            let count = name.utf8.count
            return withUnsafeTemporaryAllocation(of: UInt8.self, capacity: count) { first in
                withUnsafeTemporaryAllocation(of: UInt8.self, capacity: count) { second in
                    var source = unsafe first
                    var target = unsafe second
                    var length = 0
                    for byte in name.utf8 {
                        unsafe source[length] = byte
                        length += 1
                    }
                    var changed = false
                    func step(_ rewrite: (UnsafeMutableBufferPointer<UInt8>, Int, UnsafeMutableBufferPointer<UInt8>) -> Int?) -> Bool {
                        guard let written = unsafe rewrite(source, length, target) else { return false }
                        unsafe swap(&source, &target)
                        length = written
                        changed = true
                        return true
                    }
                    _ = unsafe step(Name.unknownContexts)
                    for _ in 0..<10 {
                        let optional = unsafe step(Name.optionals)
                        let array = unsafe step(Name.arrays)
                        let dictionary = unsafe step(Name.dictionaries)
                        guard optional || array || dictionary else { break }
                    }
                    _ = unsafe step(Name.modules)
                    _ = unsafe step(Name.spaces)
                    guard changed else { return name }
                    return unsafe String(decoding: UnsafeBufferPointer(rebasing: source[..<length]), as: UTF8.self)
                }
            }
        }
    }

    extension Reflection {
        private static func text(_ value: Any, indent: String) -> String {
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
                return text(wrapped.value, indent: indent)

            case .collection:
                return block(
                    open: "[",
                    close: "]",
                    empty: "[]",
                    children: mirror.children.enumerated().map { ("[\($0.offset)]: ", $0.element.value) },
                    indent: indent
                )

            case .set:
                let elements = mirror.children.map { text($0.value, indent: indent + "  ") }.sorted()
                guard !elements.isEmpty else { return "Set([])" }
                return "Set([\n" + elements.map { "\(indent)  \($0)" }.joined(separator: ",\n") + "\n\(indent)])"

            case .dictionary:
                let entries = mirror.children
                    .map { child -> (String, String) in
                        let pair = Array(Mirror(reflecting: child.value).children)
                        return (text(pair[0].value, indent: indent + "  "), text(pair[1].value, indent: indent + "  "))
                    }
                    .sorted { $0.0 < $1.0 }
                guard !entries.isEmpty else { return "[:]" }
                return "[\n" + entries.map { "\(indent)  \($0.0): \($0.1)" }.joined(separator: ",\n") + "\n\(indent)]"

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
                            indent: indent
                        )
                }
                return ".\(name)" + block(open: "(", close: ")", empty: "()", children: [("", payload.value)], indent: indent)

            case .tuple:
                return block(
                    open: "(",
                    close: ")",
                    empty: "()",
                    children: mirror.children.map { ($0.label.flatMap(tupleLabel) ?? "", $0.value) },
                    indent: indent
                )

            case .struct, .class:
                return name(of: type(of: value))
                    + block(
                        open: "(",
                        close: ")",
                        empty: "()",
                        children: mirror.children.map { ($0.label.map { "\($0): " } ?? "", $0.value) },
                        indent: indent
                    )

            default:
                return String(describing: value)
            }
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
            indent: String
        ) -> String {
            guard !children.isEmpty else { return empty }
            let inner = children.map { "\($0.0)\(text($0.1, indent: indent + "  "))" }
            if inner.count == 1, !inner[0].contains("\n") {
                return "\(open)\(inner[0])\(close)"
            }
            return "\(open)\n" + inner.map { "\(indent)  \($0)" }.joined(separator: ",\n") + "\n\(indent)\(close)"
        }
    }
#endif
