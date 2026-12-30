#import "TwoTaps.h"

// XCTest's own event types, the ones WebDriverAgent uses. Test target only, never part of the app.
@interface NSObject (TwoTapsEvents)
- (instancetype)initForTouchAtPoint:(CGPoint)point offset:(double)offset;
- (void)liftUpAtOffset:(double)offset;
- (instancetype)initWithName:(NSString *)name interfaceOrientation:(NSInteger)orientation;
- (void)addPointerEventPath:(id)path;
- (BOOL)synthesizeWithError:(NSError **)error;
@end

@implementation TwoTaps
+ (BOOL)tapOnceAt:(CGPoint)point error:(NSError **)error {
    id record = [[NSClassFromString(@"XCSynthesizedEventRecord") alloc] initWithName:@"tap" interfaceOrientation:1];
    id path = [[NSClassFromString(@"XCPointerEventPath") alloc] initForTouchAtPoint:point offset:0];
    [path liftUpAtOffset:0.05];
    [record addPointerEventPath:path];
    return record && path && [record synthesizeWithError:error];
}

// Two events, not one: inside a single event the finger is not lifted until the end, which makes one long press.
+ (BOOL)tapAt:(CGPoint)point again:(NSTimeInterval)seconds error:(NSError **)error {
    NSTimeInterval first = NSProcessInfo.processInfo.systemUptime;
    if (![self tapOnceAt:point error:error]) return NO;
    NSTimeInterval left = seconds - (NSProcessInfo.processInfo.systemUptime - first);
    NSLog(@"TwoTaps: wanted %.2f s apart, %.2f s to spare", seconds, left);
    if (left < 0) {
        if (error) *error = [NSError errorWithDomain:@"TwoTaps" code:1 userInfo:@{NSLocalizedDescriptionKey: @"the second tap was late"}];
        return NO;
    }
    [NSThread sleepForTimeInterval:left];
    return [self tapOnceAt:point error:error];
}
@end
