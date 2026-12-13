#import "Settings.h"

static NSString * const kAspectMode = @"AspectMode";
static NSString * const kLanguage = @"Language";
static NSString * const kControlsVisible = @"ControlsVisible";

@implementation Settings

+ (instancetype)shared {
    static Settings *inst;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ inst = [[Settings alloc] init]; });
    return inst;
}

- (instancetype)init {
    if (self = [super init]) {
        NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
        _aspectMode = (GBAspectMode)[d integerForKey:kAspectMode];
        _language = (AppLanguage)[d integerForKey:kLanguage];
        _controlsVisible = [d objectForKey:kControlsVisible] ? [d boolForKey:kControlsVisible] : YES;
    }
    return self;
}

- (void)save {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setInteger:self.aspectMode forKey:kAspectMode];
    [d setInteger:self.language forKey:kLanguage];
    [d setBool:self.controlsVisible forKey:kControlsVisible];
    [d synchronize];
}

@end
