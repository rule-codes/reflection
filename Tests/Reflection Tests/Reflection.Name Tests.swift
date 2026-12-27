import Reflection
import Testing

#if !hasFeature(Embedded)
    enum `Reflection.Name Tests` {}

    extension `Reflection.Name Tests` {
        @Suite struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Reflection.Name Tests`.Test.Unit {
        struct `Å Name.swift` {}
        struct `é© Name` {}

        @Test
        func `an optional, array or dictionary of a generic type keeps its long form`() {
            #expect(Reflection.name(of: Set<Int>?.self) == "Optional<Set<Int>>")
            #expect(Reflection.name(of: [Set<Int>].self) == "Array<Set<Int>>")
            #expect(Reflection.name(of: [Int: Set<Int>].self) == "Dictionary<Int, Set<Int>>")
            #expect(Reflection.name(of: [Set<Int>: Int].self) == "Dictionary<Set<Int>, Int>")
        }

        @Test
        func `a tuple, a function and the empty tuple drop each module`() {
            #expect(Reflection.name(of: (Int, label: [String]).self) == "(Int, label: [String])")
            #expect(Reflection.name(of: (() -> Void).self) == "() -> ()")
            #expect(Reflection.name(of: Any.self) == "Any")
        }

        @Test
        func `nesting is written short at every depth`() {
            #expect(Reflection.name(of: [[[[[[[[[[[[Int]]]]]]]]]]]].self) == "[[[[[[[[[[[[Int]]]]]]]]]]]]")
        }

        @Test
        func `a raw identifier keeps its characters and its points`() {
            #expect(Reflection.name(of: `Å Name.swift`.self).hasSuffix(".`Å Name.swift`"))
            #expect(Reflection.name(of: Optional<`é© Name`>.self).hasSuffix(".`é© Name`?"))
        }

        @Test
        func `a type of a function drops the context that has no name`() {
            struct Local {}
            #expect(Reflection.name(of: Local.self) == "`Reflection.Name Tests`.Test.Unit.Local")
            #expect(Reflection.name(of: [Local].self) == "[`Reflection.Name Tests`.Test.Unit.Local]")
        }
    }
#endif
