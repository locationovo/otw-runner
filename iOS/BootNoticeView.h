#import <UIKit/UIKit.h>

@interface BootNoticeView : UIView
@property (nonatomic, copy) void (^onDismiss)(void);
@end
