#import <UIKit/UIKit.h>

@interface ConfirmView : UIView
+ (void)presentInView:(UIView *)host
                title:(NSString *)title
              message:(NSString *)message
         confirmTitle:(NSString *)confirmTitle
          destructive:(BOOL)destructive
            onConfirm:(void (^)(void))onConfirm;
@end
