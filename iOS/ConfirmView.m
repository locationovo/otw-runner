#import "ConfirmView.h"
#import "L10n.h"

@interface ConfirmView ()
@property (nonatomic, strong) UIView *card;
@property (nonatomic, copy) void (^confirmBlock)(void);
@end

@implementation ConfirmView

+ (void)presentInView:(UIView *)host
                title:(NSString *)title
              message:(NSString *)message
         confirmTitle:(NSString *)confirmTitle
          destructive:(BOOL)destructive
            onConfirm:(void (^)(void))onConfirm {
    if (!host) return;
    ConfirmView *v = [[ConfirmView alloc] initWithFrame:host.bounds];
    v.confirmBlock = onConfirm;
    v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [v buildWithTitle:title message:message confirmTitle:confirmTitle destructive:destructive];
    [host addSubview:v];
    [v show];
}

- (void)buildWithTitle:(NSString *)title
               message:(NSString *)message
          confirmTitle:(NSString *)confirmTitle
           destructive:(BOOL)destructive {
    self.backgroundColor = [UIColor colorWithWhite:0 alpha:0.35];

    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor secondarySystemBackgroundColor];
    card.layer.cornerRadius = 14;
    card.layer.borderWidth = 0.5;
    card.layer.borderColor = [UIColor separatorColor].CGColor;
    self.card = card;
    [self addSubview:card];

    UILabel *titleLbl = [[UILabel alloc] init];
    titleLbl.text = title;
    titleLbl.font = [UIFont boldSystemFontOfSize:16];
    titleLbl.textColor = [UIColor labelColor];
    titleLbl.textAlignment = NSTextAlignmentCenter;
    titleLbl.numberOfLines = 0;
    titleLbl.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *msgLbl = [[UILabel alloc] init];
    msgLbl.text = message;
    msgLbl.font = [UIFont systemFontOfSize:13];
    msgLbl.textColor = [UIColor secondaryLabelColor];
    msgLbl.textAlignment = NSTextAlignmentCenter;
    msgLbl.numberOfLines = 0;
    msgLbl.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *hsep = [[UIView alloc] init];
    hsep.backgroundColor = [UIColor separatorColor];
    hsep.translatesAutoresizingMaskIntoConstraints = NO;

    UIView *vsep = [[UIView alloc] init];
    vsep.backgroundColor = [UIColor separatorColor];
    vsep.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *cancelBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [cancelBtn setTitle:L(@"cancel") forState:UIControlStateNormal];
    cancelBtn.titleLabel.font = [UIFont systemFontOfSize:15];
    cancelBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [cancelBtn addTarget:self action:@selector(cancelTapped)
        forControlEvents:UIControlEventTouchUpInside];

    UIButton *confirmBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [confirmBtn setTitle:confirmTitle forState:UIControlStateNormal];
    confirmBtn.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    if (destructive) {
        [confirmBtn setTitleColor:[UIColor systemRedColor] forState:UIControlStateNormal];
    }
    confirmBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [confirmBtn addTarget:self action:@selector(confirmTapped)
         forControlEvents:UIControlEventTouchUpInside];

    [card addSubview:titleLbl];
    [card addSubview:msgLbl];
    [card addSubview:hsep];
    [card addSubview:vsep];
    [card addSubview:cancelBtn];
    [card addSubview:confirmBtn];

    [NSLayoutConstraint activateConstraints:@[
        [card.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [card.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [card.widthAnchor constraintEqualToAnchor:self.widthAnchor multiplier:0.78],

        [titleLbl.topAnchor constraintEqualToAnchor:card.topAnchor constant:18],
        [titleLbl.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],
        [titleLbl.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],

        [msgLbl.topAnchor constraintEqualToAnchor:titleLbl.bottomAnchor constant:8],
        [msgLbl.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:20],
        [msgLbl.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-20],
        [msgLbl.bottomAnchor constraintEqualToAnchor:hsep.topAnchor constant:-18],

        [hsep.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [hsep.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [hsep.heightAnchor constraintEqualToConstant:0.5],
        [hsep.topAnchor constraintEqualToAnchor:msgLbl.bottomAnchor constant:18],

        [cancelBtn.leadingAnchor constraintEqualToAnchor:card.leadingAnchor],
        [cancelBtn.topAnchor constraintEqualToAnchor:hsep.bottomAnchor],
        [cancelBtn.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [cancelBtn.heightAnchor constraintEqualToConstant:46],

        [vsep.widthAnchor constraintEqualToConstant:0.5],
        [vsep.topAnchor constraintEqualToAnchor:hsep.bottomAnchor],
        [vsep.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [vsep.leadingAnchor constraintEqualToAnchor:cancelBtn.trailingAnchor],

        [confirmBtn.leadingAnchor constraintEqualToAnchor:vsep.trailingAnchor],
        [confirmBtn.trailingAnchor constraintEqualToAnchor:card.trailingAnchor],
        [confirmBtn.topAnchor constraintEqualToAnchor:hsep.bottomAnchor],
        [confirmBtn.bottomAnchor constraintEqualToAnchor:card.bottomAnchor],
        [confirmBtn.widthAnchor constraintEqualToAnchor:cancelBtn.widthAnchor],
    ]];
}

- (void)show {
    self.alpha = 0;
    self.card.transform = CGAffineTransformMakeScale(0.94, 0.94);
    [UIView animateWithDuration:0.16 animations:^{
        self.alpha = 1;
        self.card.transform = CGAffineTransformIdentity;
    }];
}

- (void)dismissWithCompletion:(void (^)(void))completion {
    [UIView animateWithDuration:0.13 animations:^{
        self.alpha = 0;
        self.card.transform = CGAffineTransformMakeScale(0.96, 0.96);
    } completion:^(BOOL f) {
        [self removeFromSuperview];
        if (completion) completion();
    }];
}

- (void)cancelTapped {
    [self dismissWithCompletion:nil];
}

- (void)confirmTapped {
    void (^cb)(void) = self.confirmBlock;
    self.confirmBlock = nil;
    [self dismissWithCompletion:^{
        if (cb) cb();
    }];
}

@end
