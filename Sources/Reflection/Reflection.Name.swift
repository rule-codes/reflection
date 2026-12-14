#if !hasFeature(Embedded)
    extension Reflection {
        enum Name {}
    }

    extension Reflection.Name {
        static func unknownContexts(_ source: UnsafeMutableBufferPointer<UInt8>, _ count: Int, _ target: UnsafeMutableBufferPointer<UInt8>) -> Int? {
            var index = 0
            var written = 0
            var found = false
            while index < count {
                if unsafe has("(unknown context at $", in: source, count, at: index) {
                    var end = index + 21
                    while end < count, unsafe isHex(source[end]) { end += 1 }
                    if end > index + 21, end + 1 < count, unsafe source[end] == UInt8(ascii: ")"), unsafe source[end + 1] == UInt8(ascii: ".") {
                        index = end + 2
                        found = true
                        continue
                    }
                }
                unsafe target[written] = source[index]
                written += 1
                index += 1
            }
            return found ? written : nil
        }

        static func optionals(_ source: UnsafeMutableBufferPointer<UInt8>, _ count: Int, _ target: UnsafeMutableBufferPointer<UInt8>) -> Int? {
            unsafe abbreviate("Swift.Optional<", source, count, target) { first, second in
                guard second == nil else { return nil }
                return ("", first, "?")
            }
        }

        static func arrays(_ source: UnsafeMutableBufferPointer<UInt8>, _ count: Int, _ target: UnsafeMutableBufferPointer<UInt8>) -> Int? {
            unsafe abbreviate("Swift.Array<", source, count, target) { first, second in
                guard second == nil else { return nil }
                return ("[", first, "]")
            }
        }

        static func dictionaries(_ source: UnsafeMutableBufferPointer<UInt8>, _ count: Int, _ target: UnsafeMutableBufferPointer<UInt8>) -> Int? {
            unsafe abbreviate("Swift.Dictionary<", source, count, target, pair: true) { first, second in
                guard second != nil else { return nil }
                return ("[", first, "]")
            }
        }

        static func spaces(_ source: UnsafeMutableBufferPointer<UInt8>, _ count: Int, _ target: UnsafeMutableBufferPointer<UInt8>) -> Int? {
            var index = 0
            var written = 0
            var found = false
            var isRaw = false
            while index < count {
                let byte = unsafe source[index]
                if byte == UInt8(ascii: "`") { isRaw.toggle() }
                if isRaw, byte == 0xC2, index + 1 < count, unsafe source[index + 1] == 0xA0 {
                    unsafe target[written] = UInt8(ascii: " ")
                    written += 1
                    index += 2
                    found = true
                    continue
                }
                unsafe target[written] = byte
                written += 1
                index += 1
            }
            return found ? written : nil
        }

        static func modules(_ source: UnsafeMutableBufferPointer<UInt8>, _ count: Int, _ target: UnsafeMutableBufferPointer<UInt8>) -> Int? {
            func qualifier(from start: Int) -> Int? {
                var end = start
                while end < count, unsafe isWord(source[end]) { end += 1 }
                guard end > start, end + 1 < count, unsafe source[end] == UInt8(ascii: ".") else { return nil }
                let next = unsafe source[end + 1]
                guard isWord(next) || next == UInt8(ascii: "`") else { return nil }
                return end + 1
            }
            var index = 0
            var written = 0
            var found = false
            while index < count {
                if index == 0, let end = qualifier(from: 0) {
                    index = end
                    found = true
                    continue
                }
                let byte = unsafe source[index]
                unsafe target[written] = byte
                written += 1
                if !isWord(byte), byte != UInt8(ascii: "."), byte != UInt8(ascii: "`"), let end = qualifier(from: index + 1) {
                    index = end
                    found = true
                    continue
                }
                index += 1
            }
            return found ? written : nil
        }

        private static func abbreviate(
            _ prefix: StaticString,
            _ source: UnsafeMutableBufferPointer<UInt8>,
            _ count: Int,
            _ target: UnsafeMutableBufferPointer<UInt8>,
            pair: Bool = false,
            _ form: (Range<Int>, Range<Int>?) -> (open: StaticString, Range<Int>, close: StaticString)?
        ) -> Int? {
            let length = prefix.utf8CodeUnitCount
            var index = 0
            var written = 0
            var found = false
            func put(_ text: StaticString) {
                text.withUTF8Buffer { bytes in
                    for unsafe byte in unsafe bytes {
                        unsafe target[written] = byte
                        written += 1
                    }
                }
            }
            func put(_ range: Range<Int>) {
                for position in range {
                    unsafe target[written] = source[position]
                    written += 1
                }
            }
            while index < count {
                let starts = unsafe index == 0 || !isWord(source[index - 1])
                if starts, unsafe has(prefix, in: source, count, at: index) {
                    let start = index + length
                    var end = start
                    var second: Range<Int>?
                    var closed = false
                    if pair {
                        while end < count, unsafe source[end] != UInt8(ascii: ","), unsafe source[end] != UInt8(ascii: "<") { end += 1 }
                        if end > start, end + 1 < count, unsafe source[end] == UInt8(ascii: ","), unsafe source[end + 1] == UInt8(ascii: " ") {
                            let other = end + 2
                            var last = other
                            while last < count, unsafe source[last] != UInt8(ascii: "<"), unsafe source[last] != UInt8(ascii: ">") { last += 1 }
                            if last > other, last < count, unsafe source[last] == UInt8(ascii: ">") {
                                second = other..<last
                                closed = true
                            }
                        }
                    } else {
                        while end < count, unsafe source[end] != UInt8(ascii: "<"), unsafe source[end] != UInt8(ascii: ">") { end += 1 }
                        closed = unsafe end > start && end < count && source[end] == UInt8(ascii: ">")
                    }
                    if closed, let (open, inner, close) = form(start..<end, second) {
                        put(open)
                        put(inner)
                        if let second {
                            put(": ")
                            put(second)
                        }
                        put(close)
                        index = (second?.upperBound ?? end) + 1
                        found = true
                        continue
                    }
                }
                unsafe target[written] = source[index]
                written += 1
                index += 1
            }
            return found ? written : nil
        }

        private static func has(_ literal: StaticString, in source: UnsafeMutableBufferPointer<UInt8>, _ count: Int, at index: Int) -> Bool {
            literal.withUTF8Buffer { bytes in
                guard index + bytes.count <= count else { return false }
                for offset in 0..<bytes.count where unsafe source[index + offset] != bytes[offset] { return false }
                return true
            }
        }

        private static func isWord(_ byte: UInt8) -> Bool {
            switch byte {
            case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"), UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "_"), 0x80...:
                true

            default:
                false
            }
        }

        private static func isHex(_ byte: UInt8) -> Bool {
            switch byte {
            case UInt8(ascii: "a")...UInt8(ascii: "f"), UInt8(ascii: "A")...UInt8(ascii: "F"), UInt8(ascii: "0")...UInt8(ascii: "9"):
                true

            default:
                false
            }
        }
    }
#endif
