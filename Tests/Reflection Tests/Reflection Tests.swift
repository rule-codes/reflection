import Testing

@testable import Reflection

extension Reflection {
    @Suite
    struct Text {
        struct Point {
            var x: Int
            var y: Int
        }

        struct Single {
            var name: String
        }

        enum Shape {
            case circle(radius: Int)
            case empty
        }

        @Test
        func `a struct with one field reads on one line`() {
            #expect(Reflection.text(of: Single(name: "a")).hasSuffix("Single(name: \"a\")"))
        }

        @Test
        func `a struct with several fields reads one field per line`() {
            let text = Reflection.text(of: Point(x: 1, y: 2))
            #expect(text.hasSuffix("Point(\n  x: 1,\n  y: 2\n)"))
        }

        @Test
        func `enums, optionals, arrays, sets and dictionaries`() {
            #expect(Reflection.text(of: Shape.circle(radius: 3)) == ".circle(radius: 3)")
            #expect(Reflection.text(of: Shape.empty) == ".empty")
            #expect(Reflection.text(of: Int?.none as Any) == "nil")
            #expect(Reflection.text(of: [Int]()) == "[]")
            #expect(Reflection.text(of: [7]) == "[[0]: 7]")
            #expect(Reflection.text(of: ["b": 2, "a": 1]) == "[\n  \"a\": 1,\n  \"b\": 2\n]")
            #expect(Reflection.text(of: Set([3, 1, 2])) == "Set([\n  1,\n  2,\n  3\n])")
            #expect(Reflection.text(of: (1, label: "a")) == "(\n  1,\n  label: \"a\"\n)")
        }

        @Test
        func `type names drop modules and use the short forms`() {
            #expect(Reflection.name(of: Int?.self) == "Int?")
            #expect(Reflection.name(of: [String].self) == "[String]")
            #expect(Reflection.name(of: [String: [Int?]].self) == "[String: [Int?]]")
            #expect(Reflection.name(of: Int.self) == "Int")
            #expect(Reflection.name(of: Result<[Int], Never>.self) == "Result<[Int], Never>")
            #expect(Reflection.name(of: ((Int) -> String).self) == "(Int) -> String")
        }

        struct `Raw Name` {
            var count = 1
        }

        @Test
        func `raw identifiers keep their spaces`() {
            #expect(Reflection.name(of: `Raw Name`.self).hasSuffix("`Raw Name`"))
            #expect(Reflection.text(of: `Raw Name`()).contains("`Raw Name`(count: 1)"))
        }

        static func reference(_ type: Any.Type) -> String {
            var name = String(reflecting: type)
            name.replace(#/\(unknown context at \$[0-9a-fA-F]+\)\./#, with: "")
            for _ in 0..<10 {
                let abbreviated =
                    name
                    .replacing(#/\bSwift\.Optional<([^><]+)>/#) { "\($0.1)?" }
                    .replacing(#/\bSwift\.Array<([^><]+)>/#) { "[\($0.1)]" }
                    .replacing(#/\bSwift\.Dictionary<([^,<]+), ([^><]+)>/#) { "[\($0.1): \($0.2)]" }
                if abbreviated == name { break }
                name = abbreviated
            }
            return name.replacing(#/(^|[^\w.`])\w+\.(?=[\w`])/#) { String($0.1) }
        }

        @Test
        func `type names read as the regular expressions of the reference make them`() {
            struct Local: Hashable {}
            let types: [Any.Type] = [
                Int.self, Point.self, [Point?].self, [String: [Point]].self, Local.self, [Local: Int]?.self,
                (Int, label: Point).self, ((Point) -> [Int?]).self, Shape?.self, [[Int]: [Int: String]].self,
                Set<Local?>.self, Result<[Local], Never>.self, Optional<Optional<Int>>.self, Any.self, (any Swift.Error).self,
            ]
            for type in types {
                #expect(Reflection.name(of: type) == Self.reference(type), "\(String(reflecting: type))")
            }
        }

        @Test
        func `numbers and truth values read as they print`() {
            #expect(Reflection.text(of: 5) == "5")
            #expect(Reflection.text(of: UInt8(3)) == "3")
            #expect(Reflection.text(of: 1.5) == "1.5")
            #expect(Reflection.text(of: true) == "true")
        }
    }
}
