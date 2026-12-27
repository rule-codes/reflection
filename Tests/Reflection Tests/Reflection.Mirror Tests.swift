import Reflection
import Testing

#if !hasFeature(Embedded)
    enum `Reflection.Mirror Tests` {}

    extension `Reflection.Mirror Tests` {
        @Suite struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Reflection.Mirror Tests`.Test.Unit {
        struct Unlabeled: CustomReflectable, CustomStringConvertible {
            let style: Mirror.DisplayStyle
            let children: [Any]

            var description: String { "unlabeled" }

            var customMirror: Mirror { Mirror(self, unlabeledChildren: children, displayStyle: style) }
        }

        @Test
        func `parts without labels are written without them`() {
            let pair = Unlabeled(style: .tuple, children: [1, 2])
            #expect(Reflection.text(of: Unlabeled(style: .enum, children: [3])) == ".unlabeled(3)")
            #expect(Reflection.text(of: Unlabeled(style: .enum, children: [pair])) == ".unlabeled(\n  1,\n  2\n)")
            #expect(Reflection.text(of: Unlabeled(style: .struct, children: [1])).hasSuffix("Unlabeled(1)"))
        }

        struct Labeled: CustomReflectable {
            let style: Mirror.DisplayStyle
            let children: KeyValuePairs<String, Any>

            var customMirror: Mirror { Mirror(self, children: children, displayStyle: style) }
        }

        @Test
        func `a dictionary whose parts are not pairs is written part by part`() {
            #expect(Reflection.text(of: Unlabeled(style: .dictionary, children: [2, 1])) == "[\n  1,\n  2\n]")
            #expect(Reflection.text(of: Unlabeled(style: .dictionary, children: [Int?.some(1) as Any])) == "[\n  1\n]")
            #expect(Reflection.text(of: Labeled(style: .dictionary, children: ["b": 2, "a": 1])) == "[\n  a: 1,\n  b: 2\n]")
        }

        @Test
        func `a dictionary and a set without parts`() {
            #expect(Reflection.text(of: [Int: Int]()) == "[:]")
            #expect(Reflection.text(of: Set<Int>()) == "Set([])")
        }

        final class Link {
            var next: Link?
        }

        @Test
        func `an object that holds itself ends where it is met again`() {
            let name = Reflection.name(of: Link.self)
            let first = Link()
            #expect(Reflection.text(of: first) == "\(name)(next: nil)")
            let second = Link()
            first.next = second
            second.next = first
            #expect(Reflection.text(of: first) == "\(name)(next: \(name)(next: \(name)(...)))")
            second.next = nil
            #expect(Reflection.text(of: [first, second]) == "[\n  [0]: \(name)(next: \(name)(next: nil)),\n  [1]: \(name)(next: nil)\n]")
        }
    }
#endif
