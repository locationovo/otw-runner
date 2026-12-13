#import <UIKit/UIKit.h>

@interface SettingsPanel : UIView
@property (nonatomic, copy) void (^onClose)(void);
@property (nonatomic, copy) void (^onChange)(void);
@property (nonatomic, copy) void (^onReloadControls)(void);
@property (nonatomic, copy) void (^onEditControls)(void);
@property (nonatomic, copy) void (^onResetControls)(void);
- (void)show;
- (void)dismiss;
@end
