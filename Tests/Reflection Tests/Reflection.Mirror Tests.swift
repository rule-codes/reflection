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
    }
#endif
