#import "BootNoticeView.h"

@implementation BootNoticeView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0.08 alpha:1.0];

        UILabel *label = [[UILabel alloc] init];
        label.translatesAutoresizingMaskIntoConstraints = NO;
        label.numberOfLines = 0;
        label.textAlignment = NSTextAlignmentCenter;
        label.textColor = [UIColor whiteColor];
        label.font = [UIFont systemFontOfSize:14];

        NSString *text =
            @"Of The World - (c) Temmie Chang\n"
             "https://tuyoki.itch.io/of-the-world\n\n"
             "Unofficial native runner. Does NOT include the ROM by default.\n"
             "Runner: MIT. Core: SameBoy (Expat).\n\n"
             "Import ROM / export saves via Files app -> OTW Runner.\n"
             "Tap to continue.";

        NSMutableParagraphStyle *ps = [[NSMutableParagraphStyle alloc] init];
        ps.lineSpacing = 5;
        ps.alignment = NSTextAlignmentCenter;

        NSMutableAttributedString *attr =
            [[NSMutableAttributedString alloc] initWithString:text
                                                   attributes:@{NSParagraphStyleAttributeName: ps}];

        NSRange gameRange = [text rangeOfString:@"Of The World - (c) Temmie Chang"];
        if (gameRange.location != NSNotFound) {
            [attr addAttribute:NSFontAttributeName
                         value:[UIFont boldSystemFontOfSize:17]
                         range:gameRange];
            [attr addAttribute:NSForegroundColorAttributeName
                         value:[UIColor colorWithRed:1.0 green:0.75 blue:0.2 alpha:1.0]
                         range:gameRange];
        }

        label.attributedText = attr;
        [self addSubview:label];

        [NSLayoutConstraint activateConstraints:@[
            [label.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:24],
            [label.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-24],
            [label.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        ]];

        UITapGestureRecognizer *tap =
            [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(dismiss)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)dismiss {
    if (self.onDismiss) self.onDismiss();
    [self removeFromSuperview];
}

@end
