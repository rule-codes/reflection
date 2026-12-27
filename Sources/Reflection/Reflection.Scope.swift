#if !hasFeature(Embedded)
    extension Reflection {
        struct Scope {
            var indent = ""
            var open: [ObjectIdentifier] = []
        }
    }

    extension Reflection.Scope {
        var inner: Self { Self(indent: indent + "  ", open: open) }

        func opening(_ object: ObjectIdentifier) -> Self? {
            open.contains(object) ? nil : Self(indent: indent, open: open + [object])
        }
    }
#endif
