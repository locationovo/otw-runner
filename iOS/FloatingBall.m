#import "FloatingBall.h"

static NSString * const kBallX = @"FloatingBallX";
static NSString * const kBallY = @"FloatingBallY";

@interface FloatingBall ()
@property (nonatomic, assign) BOOL didDrag;
@end

@implementation FloatingBall

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.42];
        self.layer.cornerRadius = frame.size.width / 2.0;
        self.layer.borderWidth = 0.5;
        self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.28].CGColor;
        self.clipsToBounds = YES;
        self.isAccessibilityElement = YES;
        self.accessibilityLabel = @"Settings";
        self.accessibilityTraits = UIAccessibilityTraitButton;

        UIImageSymbolConfiguration *cfg =
            [UIImageSymbolConfiguration configurationWithPointSize:18
                                                            weight:UIImageSymbolWeightSemibold];
        UIImage *icon = [UIImage systemImageNamed:@"slider.horizontal.3"
                                withConfiguration:cfg];
        UIImageView *iv = [[UIImageView alloc] initWithImage:icon];
        iv.tintColor = [UIColor whiteColor];
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.userInteractionEnabled = NO;
        iv.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:iv];
        [NSLayoutConstraint activateConstraints:@[
            [iv.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
            [iv.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [iv.widthAnchor constraintEqualToConstant:20],
            [iv.heightAnchor constraintEqualToConstant:20],
        ]];

        UIPanGestureRecognizer *pan =
            [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [self addGestureRecognizer:pan];
        UITapGestureRecognizer *tap =
            [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)restorePosition {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    CGPoint p = CGPointMake([d doubleForKey:kBallX], [d doubleForKey:kBallY]);
    if (p.x == 0 && p.y == 0) {
        CGPoint c = self.superview.center;
        p = CGPointMake(c.x, 64);
    }
    self.center = p;
    [self clampToSuperview];
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint t = [pan translationInView:self.superview];
    self.center = CGPointMake(self.center.x + t.x, self.center.y + t.y);
    [pan setTranslation:CGPointZero inView:self.superview];

    if (pan.state == UIGestureRecognizerStateEnded ||
        pan.state == UIGestureRecognizerStateCancelled) {
        [self clampToSuperview];
        NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
        [d setDouble:self.center.x forKey:kBallX];
        [d setDouble:self.center.y forKey:kBallY];
        self.didDrag = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ self.didDrag = NO; });
    }
}

- (void)handleTap:(UITapGestureRecognizer *)tap {
    if (self.didDrag) return;
    if (self.onTap) self.onTap();
}

- (void)clampToSuperview {
    if (!self.superview) return;
    CGRect b = self.superview.bounds;
    CGRect f = self.frame;
    CGFloat hw = f.size.width / 2, hh = f.size.height / 2;
    CGFloat maxX = b.size.width - hw, maxY = b.size.height - hh;
    if (f.origin.x < hw) f.origin.x = hw;
    if (f.origin.y < hh) f.origin.y = hh;
    if (f.origin.x > maxX) f.origin.x = maxX;
    if (f.origin.y > maxY) f.origin.y = maxY;
    self.frame = f;
}

@end
