import Reflection_Test_Support
import Testing

#if !hasFeature(Embedded)
    enum `Reflection.Laws Tests` {}

    extension `Reflection.Laws Tests` {
        @Suite struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Reflection.Laws Tests`.Test.Unit {
        struct Point {
            var x: Int
            var y: Int
        }

        struct Named {
            var name: String
        }

        @Test
        func `numbers, truth values and strings read as their literals`() {
            #expect(Reflection.Laws.number(42))
            #expect(Reflection.Laws.number(-2.5))
            #expect(Reflection.Laws.number(UInt8(7)))
            #expect(Reflection.Laws.number(true))
            #expect(Reflection.Laws.string("a \"quoted\"\nline"))
        }

        @Test
        func `an optional reads as what it holds`() {
            #expect(Reflection.Laws.optional(Optional(3)))
            #expect(Reflection.Laws.optional(Int?.none))
            #expect(Reflection.Laws.optional(Optional(Point(x: 1, y: 2))))
        }

        @Test
        func `a set and a dictionary read the same whatever their hashing`() {
            #expect(Reflection.Laws.set(Set(0..<50)))
            #expect(Reflection.Laws.set(Set(["b", "a", "c"])))
            #expect(Reflection.Laws.dictionary(Dictionary(uniqueKeysWithValues: (0..<50).map { ($0, "\($0)") })))
        }

        @Test
        func `several parts go one to a line, indented`() {
            #expect(Reflection.Laws.parts(Point(x: 1, y: 2)))
            #expect(Reflection.Laws.parts(Named(name: "a")))
            #expect(Reflection.Laws.parts([Point(x: 1, y: 2), Point(x: 3, y: 4)]))
            #expect(Reflection.Laws.parts(["a": [1, 2], "b": [3]]))
        }

        @Test
        func `a type's name drops its module and uses the short forms`() {
            #expect(Reflection.Laws.name(Int.self))
            #expect(Reflection.Laws.name(Point.self))
            #expect(Reflection.Laws.name([String: Int?].self))
        }
    }
#endif
