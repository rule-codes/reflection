public import Reflection

extension Reflection {

    @frozen public enum Laws {}
}

#if !hasFeature(Embedded)
    extension Reflection.Laws {

        public static func number<Subject: CustomStringConvertible>(_ subject: Subject) -> Bool {
            Reflection.text(of: subject) == subject.description
        }

        public static func string(_ subject: String) -> Bool {
            Reflection.text(of: subject) == subject.debugDescription
                && Reflection.text(of: Character("a")) == "\"a\""
        }

        public static func optional<Wrapped>(_ subject: Wrapped?) -> Bool {
            Reflection.text(of: subject as Any) == (subject.map { Reflection.text(of: $0) } ?? "nil")
        }

        public static func set<Element: Hashable>(_ subject: Set<Element>) -> Bool {
            var other = Set<Element>(minimumCapacity: subject.count * 8 + 64)
            for element in subject.reversed() { other.insert(element) }
            return Reflection.text(of: subject) == Reflection.text(of: other)
        }

        public static func dictionary<Key: Hashable, Value>(_ subject: [Key: Value]) -> Bool {
            var other = [Key: Value](minimumCapacity: subject.count * 8 + 64)
            for (key, value) in subject.reversed() { other[key] = value }
            return Reflection.text(of: subject) == Reflection.text(of: other)
        }

        public static func parts<Subject>(_ subject: Subject) -> Bool {
            let text = Reflection.text(of: subject)
            let lines = text.split(separator: "\n", omittingEmptySubsequences: false)
            guard lines.count > 1 else { return true }
            return lines.dropFirst().dropLast().allSatisfy { $0.hasPrefix("  ") }
                && lines.last?.hasPrefix(" ") == false
        }

        public static func name<Wrapped>(_ type: Wrapped.Type) -> Bool {
            let name = Reflection.name(of: type)
            return Reflection.name(of: Wrapped?.self) == name + "?"
                && Reflection.name(of: [Wrapped].self) == "[" + name + "]"
                && Reflection.name(of: [Int: Wrapped].self) == "[Int: " + name + "]"
                && !name.hasPrefix(String(reflecting: type).prefix { $0 != "." } + ".")
        }
    }
#endif
