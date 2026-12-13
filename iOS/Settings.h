#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, GBAspectMode) {
    GBAspectOriginal = 0,   // 160:144, letterbox
    GBAspect4x3 = 1,        // 4:3 container, letterbox inside
    GBAspectFill = 2,       // stretch to fill
};

typedef NS_ENUM(NSInteger, AppLanguage) {
    AppLanguageZH = 0,
    AppLanguageEN = 1,
};

@interface Settings : NSObject
@property (nonatomic, assign) GBAspectMode aspectMode;
@property (nonatomic, assign) AppLanguage language;
@property (nonatomic, assign) BOOL controlsVisible;
+ (instancetype)shared;
- (void)save;
@end
