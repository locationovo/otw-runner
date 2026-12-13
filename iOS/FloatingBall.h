#import <UIKit/UIKit.h>

@interface FloatingBall : UIView
@property (nonatomic, copy) void (^onTap)(void);
- (void)restorePosition;
@end
