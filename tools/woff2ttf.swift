import Foundation
import CoreText
import CoreGraphics

// Rebuild a plain sfnt (TTF) from the tables CoreText decodes out of a WOFF2 file.
let args = CommandLine.arguments
let src = URL(fileURLWithPath: args[1]), dst = URL(fileURLWithPath: args[2])
guard let descs = CTFontManagerCreateFontDescriptorsFromURL(src as CFURL) as? [CTFontDescriptor], let d = descs.first else { fatalError("cannot read") }
let font = CTFontCreateWithFontDescriptor(d, 100, nil)
guard let tagsArr = CTFontCopyAvailableTables(font, []) else { fatalError("no tables") }
var tables: [(UInt32, Data)] = []
for i in 0..<CFArrayGetCount(tagsArr) {
    let tag = CTFontTableTag(UInt(bitPattern: CFArrayGetValueAtIndex(tagsArr, i)))
    guard let t = CTFontCopyTable(font, tag, []) else { continue }
    var data = t as Data
    if args.count > 3 && tag == 0x6E616D65 { // rename the second subset so both can be registered
        for (a, b) in [("Fraunces", "FrauncEx")] {
            for enc in [String.Encoding.utf16BigEndian, .ascii] {
                let from = a.data(using: enc)!, to = b.data(using: enc)!
                while let r = data.range(of: from) { data.replaceSubrange(r, with: to) }
            }
        }
    }
    tables.append((tag, data))
}
tables.sort { $0.0 < $1.0 }
func be16(_ v: Int) -> [UInt8] { [UInt8((v >> 8) & 255), UInt8(v & 255)] }
func be32(_ v: UInt32) -> [UInt8] { [UInt8(v >> 24), UInt8((v >> 16) & 255), UInt8((v >> 8) & 255), UInt8(v & 255)] }
func sum(_ d: Data) -> UInt32 {
    var b = [UInt8](d); while b.count % 4 != 0 { b.append(0) }
    var s: UInt32 = 0; var i = 0
    while i < b.count { s &+= UInt32(b[i]) << 24 | UInt32(b[i+1]) << 16 | UInt32(b[i+2]) << 8 | UInt32(b[i+3]); i += 4 }
    return s
}
let n = tables.count
var es = 0; while (1 << (es + 1)) <= n { es += 1 }
let sr = (1 << es) * 16
let isCFF = tables.contains { $0.0 == 0x43464620 }
var out = Data(be32(isCFF ? 0x4F54544F : 0x00010000) + be16(n) + be16(sr) + be16(es) + be16(n * 16 - sr))
var offset = 12 + 16 * n
var body = Data(); var headAt = -1
for (tag, var data) in tables {
    if tag == 0x68656164 { data.replaceSubrange(data.startIndex+8..<data.startIndex+12, with: [0,0,0,0]); headAt = offset }
    out.append(contentsOf: be32(tag) + be32(sum(data)) + be32(UInt32(offset)) + be32(UInt32(data.count)))
    var padded = data; while padded.count % 4 != 0 { padded.append(0) }
    body.append(padded); offset += padded.count
}
out.append(body)
if headAt >= 0 { let adj = 0xB1B0AFBA &- sum(out); out.replaceSubrange(headAt+8..<headAt+12, with: be32(adj)) }
try! out.write(to: dst)
print(CTFontCopyPostScriptName(font), CTFontCopyFamilyName(font), n, out.count)
if let axes = CTFontCopyVariationAxes(font) { print(axes) }
