#import <WebKit/WebKit.h>
#import "gb.h"

@interface ControlsWebView : WKWebView
@property (nonatomic, copy) void (^configHandler)(NSDictionary *config);
@property (nonatomic, copy) void (^editDoneHandler)(BOOL saved);
- (instancetype)initWithKeyHandler:(void (^)(GB_key_t key, BOOL pressed))handler;
- (void)reloadControls;
- (void)resetControlsLayout;
- (void)enterEditMode;
- (void)exitEditMode;
@end
