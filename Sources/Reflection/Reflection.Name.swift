#if !hasFeature(Embedded)
    internal import Byte

    extension Reflection {
        enum Name {}
    }

    extension Reflection.Name {
        static func short(_ name: String) -> String {
            withTemporaryAllocation(of: Byte.self, capacity: name.utf8.count) { source in
                withTemporaryAllocation(of: Byte.self, capacity: name.utf8.count) { target in
                    append(name, to: &source)
                    repeat { shorten(source.span, into: &target) } while shorten(target.span, into: &source)
                    modules(source.span, into: &target)
                    spaces(target.span, into: &source)
                    return source.span.withUnsafeBufferPointer { bytes in
                        unsafe bytes.withMemoryRebound(to: UInt8.self) { unsafe String(decoding: $0, as: UTF8.self) }
                    }
                }
            }
        }
    }

    extension Reflection.Name {
        @discardableResult
        private static func shorten(_ source: Span<Byte>, into target: inout OutputSpan<Byte>) -> Bool {
            rewrite(source, into: &target) { rest, target in
                if skip("(unknown context at $", in: &rest) { return !take(from: &rest, while: isHex).isEmpty && skip(").", in: &rest) }
                guard skip("Swift.", in: &rest) else { return false }
                if skip("Optional<", in: &rest) { return close(&rest, into: &target, open: "", close: "?") }
                if skip("Array<", in: &rest) { return close(&rest, into: &target, open: "[", close: "]") }
                guard skip("Dictionary<", in: &rest) else { return false }
                let key = take(from: &rest) { $0.bitPattern != UInt8(ascii: ",") && $0.bitPattern != UInt8(ascii: "<") }
                guard !key.isEmpty, skip(", ", in: &rest) else { return false }
                let value = take(from: &rest, while: isPlain)
                guard !value.isEmpty, skip(">", in: &rest) else { return false }
                append("[", to: &target)
                append(key, to: &target)
                append(": ", to: &target)
                append(value, to: &target)
                append("]", to: &target)
                return true
            }
        }

        private static func close(
            _ rest: inout Span<Byte>,
            into target: inout OutputSpan<Byte>,
            open: String,
            close: String
        ) -> Bool {
            let argument = take(from: &rest, while: isPlain)
            guard !argument.isEmpty, skip(">", in: &rest) else { return false }
            append(open, to: &target)
            append(argument, to: &target)
            append(close, to: &target)
            return true
        }

        private static func modules(_ source: Span<Byte>, into target: inout OutputSpan<Byte>) {
            var startsPath = true
            rewrite(source, into: &target) { rest, target in
                var path = rest
                let isQualified = startsPath && dropModule(from: &path)
                if isQualified { rest = path }
                let kept = token(from: &rest)
                startsPath = !kept.isEmpty && !isWord(kept[0]) && kept[0].bitPattern != UInt8(ascii: ".") && kept[0].bitPattern != UInt8(ascii: "`")
                if isQualified { append(kept, to: &target) }
                return isQualified
            }
        }

        private static func spaces(_ source: Span<Byte>, into target: inout OutputSpan<Byte>) {
            var isRaw = false
            rewrite(source, into: &target) { rest, target in
                if skip("`", in: &rest) {
                    isRaw = !isRaw
                    append("`", to: &target)
                    return true
                }
                guard isRaw else { return false }
                if skip("\u{A0}", in: &rest) {
                    append(" ", to: &target)
                } else {
                    append(character(from: &rest), to: &target)
                }
                return true
            }
        }
    }

    extension Reflection.Name {
        @discardableResult
        @inline(__always)
        private static func rewrite(
            _ source: Span<Byte>,
            into target: inout OutputSpan<Byte>,
            _ form: (inout Span<Byte>, inout OutputSpan<Byte>) -> Bool
        ) -> Bool {
            target.removeAll()
            var rest = source
            var found = false
            while !rest.isEmpty {
                var next = rest
                if form(&next, &target) {
                    rest = next
                    found = true
                } else {
                    append(token(from: &rest), to: &target)
                }
            }
            return found
        }

        @inline(__always)
        private static func append(_ text: String, to target: inout OutputSpan<Byte>) {
            text.utf8.span.bytes { append($0, to: &target) }
        }

        @inline(__always)
        private static func append(_ bytes: Span<Byte>, to target: inout OutputSpan<Byte>) {
            for index in bytes.indices { target.append(bytes[index]) }
        }

        @_lifetime(copy rest)
        @inline(__always)
        private static func token(from rest: inout Span<Byte>) -> Span<Byte> {
            let word = take(from: &rest, while: isWord)
            return word.isEmpty ? character(from: &rest) : word
        }

        @_lifetime(copy rest)
        @inline(__always)
        private static func character(from rest: inout Span<Byte>) -> Span<Byte> {
            take(from: &rest, limit: 1) { _ in true }
        }

        @_lifetime(copy rest)
        @inline(__always)
        private static func take(from rest: inout Span<Byte>, limit: Int = .max, while isPart: (Byte) -> Bool) -> Span<Byte> {
            let bytes = rest
            var count = 0
            while count < bytes.count, count < limit, isPart(bytes[count]) { count += 1 }
            let head = bytes.extracting(first: count)
            rest = bytes.extracting(droppingFirst: count)
            return head
        }

        @inline(__always)
        private static func skip(_ literal: String, in rest: inout Span<Byte>) -> Bool {
            let bytes = rest
            var count = 0
            for byte in literal.utf8 {
                guard count < bytes.count, bytes[count].bitPattern == byte else { return false }
                count += 1
            }
            rest = bytes.extracting(droppingFirst: count)
            return true
        }

        @inline(__always)
        private static func dropModule(from rest: inout Span<Byte>) -> Bool {
            guard !take(from: &rest, while: isWord).isEmpty, skip(".", in: &rest) else { return false }
            let path = rest
            return !path.isEmpty && (isWord(path[0]) || path[0].bitPattern == UInt8(ascii: "`"))
        }

        @inline(__always)
        private static func isPlain(_ byte: Byte) -> Bool {
            byte.bitPattern != UInt8(ascii: "<") && byte.bitPattern != UInt8(ascii: ">")
        }

        @inline(__always)
        private static func isWord(_ byte: Byte) -> Bool {
            switch byte.bitPattern {
            case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"), UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "_"), 0x80...:
                true

            default:
                false
            }
        }

        private static func isHex(_ byte: Byte) -> Bool {
            switch byte.bitPattern {
            case UInt8(ascii: "a")...UInt8(ascii: "f"), UInt8(ascii: "A")...UInt8(ascii: "F"), UInt8(ascii: "0")...UInt8(ascii: "9"):
                true

            default:
                false
            }
        }
    }
#endif
