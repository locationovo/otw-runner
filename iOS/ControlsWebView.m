#import "ControlsWebView.h"

static NSString * const kConfigFileName = @"controls.json";

@interface ControlsWebView () <WKScriptMessageHandler>
@property (nonatomic, copy) void (^keyHandler)(GB_key_t key, BOOL pressed);
@end

@implementation ControlsWebView

- (instancetype)initWithKeyHandler:(void (^)(GB_key_t, BOOL))handler {
    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    cfg.allowsInlineMediaPlayback = YES;

    self = [super initWithFrame:CGRectZero configuration:cfg];
    if (self) {
        _keyHandler = [handler copy];
        WKUserContentController *ucc = self.configuration.userContentController;
        [ucc addScriptMessageHandler:self name:@"gbkey"];
        [ucc addScriptMessageHandler:self name:@"gbconfig"];
        [ucc addScriptMessageHandler:self name:@"gbeditdone"];

        self.opaque = NO;
        self.backgroundColor = [UIColor clearColor];
        self.scrollView.backgroundColor = [UIColor clearColor];
        self.scrollView.scrollEnabled = NO;
        self.scrollView.bounces = NO;
        self.scrollView.panGestureRecognizer.enabled = NO;
        self.scrollView.pinchGestureRecognizer.enabled = NO;
        if (@available(iOS 11.0, *)) {
            self.scrollView.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
        }
    }
    return self;
}

- (NSString *)documentsPath {
    return [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,
                                                NSUserDomainMask, YES) firstObject];
}

- (NSString *)configPath {
    return [[self documentsPath] stringByAppendingPathComponent:kConfigFileName];
}

- (void)reloadControls {
    NSString *docs = [self documentsPath];
    NSString *htmlPath = [docs stringByAppendingPathComponent:@"controls.html"];
    if (![[NSFileManager defaultManager] fileExistsAtPath:htmlPath]) {
        htmlPath = [[NSBundle mainBundle] pathForResource:@"controls" ofType:@"html"];
    }
    if (!htmlPath) {
        NSLog(@"[ControlsWebView] no controls.html");
        return;
    }

    WKUserContentController *ucc = self.configuration.userContentController;
    [ucc removeAllUserScripts];

    NSData *data = [NSData dataWithContentsOfFile:[self configPath]];
    if (data) {
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (obj) {
            NSData *compact = [NSJSONSerialization dataWithJSONObject:obj options:0 error:nil];
            NSString *json = [[NSString alloc] initWithData:compact encoding:NSUTF8StringEncoding];
            if (json) {
                NSString *script = [NSString stringWithFormat:@"window.__CONFIG__ = %@;", json];
                WKUserScript *us = [[WKUserScript alloc] initWithSource:script
                                                          injectionTime:WKUserScriptInjectionTimeAtDocumentStart
                                                       forMainFrameOnly:YES];
                [ucc addUserScript:us];
            }
        }
    }

    NSURL *url = [NSURL fileURLWithPath:htmlPath];
    NSURL *dir = [url URLByDeletingLastPathComponent];

    NSURLComponents *comp = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    comp.query = [NSString stringWithFormat:@"r=%lld",
                  (long long)([[NSDate date] timeIntervalSince1970] * 1000)];
    NSURL *finalURL = comp.URL ?: url;
    [self loadFileURL:finalURL allowingReadAccessToURL:dir];
}

- (void)resetControlsLayout {
    NSString *path = [self configPath];
    if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
        NSLog(@"[ControlsWebView] removed %@", path);
    }
    __weak typeof(self) weakSelf = self;
    [self evaluateJavaScript:@"try{localStorage.removeItem('otw_editbar_top_ratio')}catch(e){}"
           completionHandler:^(id r, NSError *e) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf reloadControls];
        });
    }];
}

- (void)enterEditMode {
    [self evaluateJavaScript:@"window.__enterEditMode && window.__enterEditMode();"
           completionHandler:^(id result, NSError *error) {
        if (error) NSLog(@"[ControlsWebView] enterEditMode error: %@", error);
    }];
}

- (void)exitEditMode {
    [self evaluateJavaScript:@"window.__exitEditMode && window.__exitEditMode(false);"
           completionHandler:^(id result, NSError *error) {
        if (error) NSLog(@"[ControlsWebView] exitEditMode error: %@", error);
    }];
}

#pragma mark - WKScriptMessageHandler

- (void)userContentController:(WKUserContentController *)ucc
      didReceiveScriptMessage:(WKScriptMessage *)message {
    if ([message.name isEqualToString:@"gbkey"]) {
        NSDictionary *body = message.body;
        if (![body isKindOfClass:[NSDictionary class]]) return;
        NSString *keyName = body[@"key"];
        BOOL pressed = [body[@"pressed"] boolValue];
        GB_key_t key = [self keyForName:keyName];
        if ((int)key < 0) return;
        if (self.keyHandler) self.keyHandler(key, pressed);
        return;
    }
    if ([message.name isEqualToString:@"gbconfig"]) {
        NSDictionary *cfg = message.body;
        if (![cfg isKindOfClass:[NSDictionary class]]) return;
        NSData *data = [NSJSONSerialization dataWithJSONObject:cfg
                                                       options:NSJSONWritingPrettyPrinted
                                                         error:nil];
        if (data) {
            [data writeToFile:[self configPath] atomically:YES];
            NSLog(@"[ControlsWebView] saved config to %@", [self configPath]);
        }
        if (self.configHandler) self.configHandler(cfg);
        return;
    }
    if ([message.name isEqualToString:@"gbeditdone"]) {
        BOOL saved = [message.body[@"save"] boolValue];
        if (self.editDoneHandler) self.editDoneHandler(saved);
        return;
    }
}

- (GB_key_t)keyForName:(NSString *)name {
    if ([name isEqualToString:@"A"]) return GB_KEY_A;
    if ([name isEqualToString:@"B"]) return GB_KEY_B;
    if ([name isEqualToString:@"START"]) return GB_KEY_START;
    if ([name isEqualToString:@"SELECT"]) return GB_KEY_SELECT;
    if ([name isEqualToString:@"UP"]) return GB_KEY_UP;
    if ([name isEqualToString:@"DOWN"]) return GB_KEY_DOWN;
    if ([name isEqualToString:@"LEFT"]) return GB_KEY_LEFT;
    if ([name isEqualToString:@"RIGHT"]) return GB_KEY_RIGHT;
    return (GB_key_t)-1;
}

- (void)dealloc {
    WKUserContentController *ucc = self.configuration.userContentController;
    [ucc removeScriptMessageHandlerForName:@"gbkey"];
    [ucc removeScriptMessageHandlerForName:@"gbconfig"];
    [ucc removeScriptMessageHandlerForName:@"gbeditdone"];
}

@end
