#import "GBViewController.h"
#import "BootNoticeView.h"
#import "ControlsWebView.h"
#import "FloatingBall.h"
#import "SettingsPanel.h"
#import "Settings.h"
#import "L10n.h"
#import "gb.h"
#import <QuartzCore/QuartzCore.h>
#import <AVFoundation/AVFoundation.h>

static GB_gameboy_t gb;
static BOOL gb_initialized = NO;
static uint32_t *framebuffer = NULL;
static CGContextRef bitmapContext = NULL;

static AudioQueueRef audioQueue = NULL;
static AudioQueueBufferRef audioBuffers[3];
static NSLock *audioLock = nil;
static int16_t *pendingSamples = NULL;
static size_t pendingCapacity = 0;
static size_t pendingCount = 0;

static uint32_t rgb_encode(GB_gameboy_t *g, uint8_t r, uint8_t g_col, uint8_t b) {
    (void)g;
    return ((uint32_t)r) | ((uint32_t)g_col << 8) | ((uint32_t)b << 16) | 0xFF000000;
}

static void load_minimal_cgb_boot_rom(GB_gameboy_t *g) {
    uint8_t boot[0x900];
    memset(boot, 0, sizeof(boot));
    boot[0x00] = 0xC3; boot[0x01] = 0xF0; boot[0x02] = 0x00;
    uint8_t exact[] = {
        0x31, 0xFE, 0xFF,
        0x3E, 0x80, 0xE0, 0x26,
        0x3E, 0x91, 0xE0, 0x40,
        0x00,
        0x3E, 0x11, 0xE0, 0x50
    };
    memcpy(&boot[0xF0], exact, sizeof(exact));
    GB_load_boot_rom_from_buffer(g, boot, sizeof(boot));
}

static void audio_callback(GB_gameboy_t *g, GB_sample_t *sample) {
    (void)g;
    static int heartbeat = 0;
    if (++heartbeat == 48000) {
        NSLog(@"[audio] callback alive: L=%d R=%d", sample->left, sample->right);
    }
    if (!audioLock || !pendingSamples) return;
    [audioLock lock];
    if (pendingCount + 2 <= pendingCapacity) {
        pendingSamples[pendingCount++] = sample->left;
        pendingSamples[pendingCount++] = sample->right;
    }
    [audioLock unlock];
}

static void audio_queue_callback(void *userdata, AudioQueueRef queue,
                                 AudioQueueBufferRef buffer) {
    (void)userdata;
    if (!audioLock) { AudioQueueEnqueueBuffer(queue, buffer, 0, NULL); return; }
    [audioLock lock];
    size_t frames = buffer->mAudioDataBytesCapacity / (2 * sizeof(int16_t));
    size_t take = MIN(pendingCount / 2, frames);
    if (take > 0) {
        memcpy(buffer->mAudioData, pendingSamples, take * 2 * sizeof(int16_t));
        memmove(pendingSamples, pendingSamples + take * 2,
                (pendingCount - take * 2) * sizeof(int16_t));
        pendingCount -= take * 2;
    }
    [audioLock unlock];
    {
        size_t produced = take * 2 * sizeof(int16_t);
        size_t cap = buffer->mAudioDataBytesCapacity;
        if (produced < cap) {
            memset((uint8_t *)buffer->mAudioData + produced, 0, cap - produced);
        }
        buffer->mAudioDataByteSize = (UInt32)cap;
    }
    AudioQueueEnqueueBuffer(queue, buffer, 0, NULL);
}

@interface GBViewController ()
@property (nonatomic, strong) UIImageView *screenView;
@property (nonatomic, strong) ControlsWebView *controlsWebView;
@property (nonatomic, strong) FloatingBall *floatingBall;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong) UILabel *hintLabel;
@property (nonatomic, copy) NSString *savPath;
@property (nonatomic, assign) BOOL layoutDone;
@end

@implementation GBViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];

    self.screenView = [[UIImageView alloc] initWithFrame:self.view.bounds];
    self.screenView.backgroundColor = [UIColor blackColor];
    self.screenView.layer.magnificationFilter = kCAFilterNearest;
    self.screenView.layer.minificationFilter = kCAFilterNearest;
    self.screenView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.screenView];

    __weak typeof(self) weakSelf = self;
    self.controlsWebView = [[ControlsWebView alloc] initWithKeyHandler:^(GB_key_t key, BOOL pressed) {
        [weakSelf handleKey:key pressed:pressed];
    }];
    self.controlsWebView.editDoneHandler = ^(BOOL saved) {
        weakSelf.floatingBall.hidden = NO;
    };
    self.controlsWebView.frame = self.view.bounds;
    self.controlsWebView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.controlsWebView.hidden = YES;
    [self.view addSubview:self.controlsWebView];

    self.floatingBall = [[FloatingBall alloc] initWithFrame:CGRectMake(0, 0, 44, 44)];
    self.floatingBall.onTap = ^{ [weakSelf openSettings]; };
    [self.view addSubview:self.floatingBall];

    self.hintLabel = [[UILabel alloc] init];
    self.hintLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.hintLabel.textColor = [UIColor colorWithWhite:0.7 alpha:1.0];
    self.hintLabel.textAlignment = NSTextAlignmentCenter;
    self.hintLabel.font = [UIFont systemFontOfSize:13];
    self.hintLabel.numberOfLines = 0;
    self.hintLabel.hidden = YES;
    [self.view addSubview:self.hintLabel];

    [NSLayoutConstraint activateConstraints:@[
        [self.hintLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.hintLabel.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [self.hintLabel.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:32],
        [self.hintLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-32],
    ]];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(saveBattery)
                                                 name:UIApplicationWillResignActiveNotification
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(saveBattery)
                                                 name:UIApplicationWillTerminateNotification
                                               object:nil];

    [self showBootNoticeOnce];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (!self.layoutDone) {
        self.layoutDone = YES;
        [self.floatingBall restorePosition];
    }
    [self applyScale];
}

- (void)applyScale {
    CGSize b = self.view.bounds.size;
    if (b.width <= 0 || b.height <= 0) return;
    Settings *s = [Settings shared];

    self.screenView.layer.magnificationFilter = kCAFilterNearest;
    self.screenView.layer.minificationFilter = kCAFilterNearest;

    switch (s.aspectMode) {
        case GBAspectOriginal:
            self.screenView.frame = self.view.bounds;
            self.screenView.contentMode = UIViewContentModeScaleAspectFit;
            break;
        case GBAspect4x3: {
            CGFloat target = 4.0 / 3.0;
            CGFloat screenAspect = b.width / b.height;
            CGFloat w, h;
            if (screenAspect > target) { h = b.height; w = h * target; }
            else { w = b.width; h = w / target; }
            self.screenView.frame = CGRectMake((b.width - w) / 2,
                                               (b.height - h) / 2, w, h);
            self.screenView.contentMode = UIViewContentModeScaleAspectFit;
            break;
        }
        case GBAspectFill:
            self.screenView.frame = self.view.bounds;
            self.screenView.contentMode = UIViewContentModeScaleToFill;
            break;
    }
    self.controlsWebView.hidden = !s.controlsVisible;
}

- (void)showBootNoticeOnce {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    if ([d boolForKey:@"BootNoticeShown"]) { [self tryLoadROM]; return; }
    BootNoticeView *notice = [[BootNoticeView alloc] initWithFrame:self.view.bounds];
    notice.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    __weak typeof(self) weakSelf = self;
    notice.onDismiss = ^{
        [d setBool:YES forKey:@"BootNoticeShown"];
        [weakSelf tryLoadROM];
    };
    [self.view addSubview:notice];
}

- (NSString *)documentsPath {
    return [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory,
                                                NSUserDomainMask, YES) firstObject];
}

- (void)tryLoadROM {
    NSString *docs = [self documentsPath];
    NSString *romPath = nil;

    NSArray *contents = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:docs error:nil];
    for (NSString *name in contents) {
        NSString *lower = name.lowercaseString;
        if ([lower hasSuffix:@".gbc"] || [lower hasSuffix:@".gb"]) {
            romPath = [docs stringByAppendingPathComponent:name];
            break;
        }
    }
    if (!romPath) {
        NSString *bundleROM = [[NSBundle mainBundle] pathForResource:@"of-the-world" ofType:@"gbc"];
        if (bundleROM) romPath = bundleROM;
    }
    if (!romPath) {
        self.hintLabel.hidden = NO;
        self.hintLabel.text = [NSString stringWithFormat:@"%@\n\n%@\n\n%@\nhttps://tuyoki.itch.io/of-the-world",
                               L(@"no_rom_title"), L(@"no_rom_body"), L(@"official_download")];
        return;
    }
    self.hintLabel.hidden = YES;

    if (!gb_initialized) {
        GB_init(&gb, GB_MODEL_CGB_E);
        load_minimal_cgb_boot_rom(&gb);
        GB_set_border_mode(&gb, GB_BORDER_NEVER);
        gb_initialized = YES;
    }

    int loadErr = GB_load_rom(&gb, romPath.UTF8String);
    NSLog(@"[GBViewController] romPath=%@ loadErr=%d", romPath, loadErr);
    if (loadErr != 0) {
        self.hintLabel.hidden = NO;
        self.hintLabel.text = [NSString stringWithFormat:
            @"%@ (err=%d):\n%@", L(@"rom_failed"), loadErr, romPath.lastPathComponent];
        return;
    }

    if ((gb.io_registers[0x26] & 0x80) == 0) {
        GB_write_memory(&gb, 0xFF26, 0x80);
        NSLog(@"[audio] NR52 was off, forced APU on");
    }

    GB_set_rgb_encode_callback(&gb, rgb_encode);

    NSString *romName = [romPath.lastPathComponent stringByDeletingPathExtension];
    self.savPath = [[self documentsPath] stringByAppendingPathComponent:
                    [romName stringByAppendingPathExtension:@"sav"]];
    GB_load_battery(&gb, self.savPath.UTF8String);

    framebuffer = calloc(160 * 144, sizeof(uint32_t));
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    bitmapContext = CGBitmapContextCreate(framebuffer, 160, 144, 8, 160 * 4,
                                          cs, kCGImageAlphaNoneSkipLast);
    CGColorSpaceRelease(cs);
    GB_set_pixels_output(&gb, framebuffer);
    GB_set_sample_rate(&gb, 48000);

    [self setupAudio];

    self.controlsWebView.hidden = ![Settings shared].controlsVisible;
    [self.controlsWebView reloadControls];
    [self.view bringSubviewToFront:self.controlsWebView];
    [self.view bringSubviewToFront:self.floatingBall];

    [self applyScale];

    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
    if (@available(iOS 10.0, *)) {
        self.displayLink.preferredFramesPerSecond = 60;
    }
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)setupAudio {
    if (audioQueue) return;

    NSError *sessionErr = nil;
    AVAudioSession *session = [AVAudioSession sharedInstance];
    BOOL ok = [session setCategory:AVAudioSessionCategoryPlayback
                       withOptions:AVAudioSessionCategoryOptionMixWithOthers
                             error:&sessionErr];
    if (!ok) NSLog(@"[audio] setCategory failed: %@", sessionErr);
    sessionErr = nil;
    ok = [session setActive:YES error:&sessionErr];
    if (!ok) NSLog(@"[audio] setActive failed: %@", sessionErr);

    audioLock = [[NSLock alloc] init];
    pendingCapacity = 48000 * 2 * 2;
    pendingSamples = calloc(pendingCapacity, sizeof(int16_t));
    pendingCount = 0;

    AudioStreamBasicDescription fmt = {0};
    fmt.mSampleRate = 48000;
    fmt.mFormatID = kAudioFormatLinearPCM;
    fmt.mFormatFlags = kLinearPCMFormatFlagIsSignedInteger | kLinearPCMFormatFlagIsPacked;
    fmt.mBitsPerChannel = 16;
    fmt.mChannelsPerFrame = 2;
    fmt.mFramesPerPacket = 1;
    fmt.mBytesPerFrame = 4;
    fmt.mBytesPerPacket = 4;

    OSStatus st = AudioQueueNewOutput(&fmt, audio_queue_callback, (__bridge void *)self,
                                      NULL, NULL, 0, &audioQueue);
    if (st != noErr) { audioQueue = NULL; return; }

    GB_apu_set_sample_callback(&gb, audio_callback);

    UInt32 bufferBytes = 4096 * 4;
    for (int i = 0; i < 3; i++) {
        AudioQueueAllocateBuffer(audioQueue, bufferBytes, &audioBuffers[i]);
        memset(audioBuffers[i]->mAudioData, 0, bufferBytes);
        audioBuffers[i]->mAudioDataByteSize = bufferBytes;
        AudioQueueEnqueueBuffer(audioQueue, audioBuffers[i], 0, NULL);
    }
    AudioQueueStart(audioQueue, NULL);
}

- (void)handleKey:(GB_key_t)key pressed:(BOOL)pressed {
    if (!gb_initialized) return;
    GB_set_key_state(&gb, key, pressed);
}

- (void)openSettings {
    SettingsPanel *panel = [[SettingsPanel alloc] initWithFrame:self.view.bounds];
    __weak typeof(self) weakSelf = self;
    __weak SettingsPanel *weakPanel = panel;

    panel.onClose = ^{};
    panel.onChange = ^{ [weakSelf applyScale]; };
    panel.onReloadControls = ^{
        [weakPanel dismiss];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf.controlsWebView reloadControls];
        });
    };
    panel.onResetControls = ^{
        [weakPanel dismiss];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf.controlsWebView resetControlsLayout];
        });
    };
    panel.onEditControls = ^{
        [weakPanel dismiss];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            weakSelf.floatingBall.hidden = YES;
            [weakSelf.controlsWebView enterEditMode];
        });
    };
    [self.view addSubview:panel];
    [panel show];
}

- (void)tick:(CADisplayLink *)link {
    if (!gb_initialized || !framebuffer) return;
    GB_run_frame(&gb);
    if (!bitmapContext) return;
    CGImageRef image = CGBitmapContextCreateImage(bitmapContext);
    if (image) {
        self.screenView.image = [UIImage imageWithCGImage:image];
        CGImageRelease(image);
    }
}

- (void)saveBattery {
    if (gb_initialized && self.savPath) {
        GB_save_battery(&gb, self.savPath.UTF8String);
    }
}

- (void)dealloc {
    if (self.displayLink) [self.displayLink invalidate];
    if (bitmapContext) CGContextRelease(bitmapContext);
    if (framebuffer) free(framebuffer);
    if (audioQueue) { AudioQueueStop(audioQueue, true); AudioQueueDispose(audioQueue, true); }
    if (pendingSamples) free(pendingSamples);
}

@end
