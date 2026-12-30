// swift tools/compare_windows.swift validation/round25
import Foundation
import CoreGraphics
import ImageIO
let dir = URL(fileURLWithPath:CommandLine.arguments[1])
let files = try FileManager.default.contentsOfDirectory(at:dir.appendingPathComponent("v22").resolvingSymlinksInPath(),includingPropertiesForKeys:nil)
let w = 786, h = 1704
func pixels(_ file:URL, reference:Bool) -> [UInt8] {
    let source = CGImageSourceCreateWithURL(file as CFURL,nil)!
    var img = CGImageSourceCreateImageAtIndex(source,0,nil)!
    if reference {
        precondition(img.width==998 && img.height==1916)
        img = img.cropping(to:CGRect(x:106,y:106,width:w,height:h))!
    }
    var bytes = [UInt8](repeating:0,count:w*h*4)
    bytes.withUnsafeMutableBytes { buf in
        let c = CGContext(data:buf.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:4*w,
                          space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
        c.interpolationQuality = .high
        c.draw(img,in:CGRect(x:0,y:0,width:w,height:h))
    }
    return bytes
}
print("screen,exact_changed_pct,max_channel_delta_gt_16_pct,mean_absolute_rgb_delta")
for file in files.sorted(by:{$0.path<$1.path}) {
    let shot = dir.appendingPathComponent("sim/"+file.lastPathComponent)
    if !FileManager.default.fileExists(atPath:shot.path) { continue }
    let a = pixels(file,reference:true), b = pixels(shot,reference:false)
    var n = 0, changed = 0, visible = 0, sum = 0
    for y in 116..<(h-68) {
        for x in 0..<w {
            let i = (y*w+x)*4
            var peak = 0
            for j in i..<(i+3) {
                let delta = abs(Int(a[j])-Int(b[j]))
                sum += delta
                peak = max(peak,delta)
            }
            n += 1
            if peak>0 { changed += 1 }
            if peak>16 { visible += 1 }
        }
    }
    print(file.deletingPathExtension().lastPathComponent+String(format:",%.2f,%.2f,%.2f",100*Double(changed)/Double(n),100*Double(visible)/Double(n),Double(sum)/Double(n*3)))
}
