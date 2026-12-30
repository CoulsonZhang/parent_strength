#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

/// Two taps on one point with an exact pause between them. XCUIElement.tap() waits for the app to settle first, so it
/// cannot place a second tap 0.8 seconds after the first.
@interface TwoTaps : NSObject
+ (BOOL)tapAt:(CGPoint)point again:(NSTimeInterval)seconds error:(NSError **)error;
@end
