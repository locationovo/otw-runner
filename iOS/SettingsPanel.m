#import "SettingsPanel.h"
#import "Settings.h"
#import "L10n.h"
#import "ConfirmView.h"

@interface SettingsPanel ()
@property (nonatomic, strong) UIView *card;
@property (nonatomic, strong) UISegmentedControl *aspectSeg;
@property (nonatomic, strong) UISegmentedControl *langSeg;
@property (nonatomic, strong) UISwitch *controlsSwitch;
@end

@implementation SettingsPanel

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    for (UIView *v in self.subviews) [v removeFromSuperview];

    self.card = [[UIView alloc] init];
    self.card.translatesAutoresizingMaskIntoConstraints = NO;
    self.card.backgroundColor = [UIColor secondarySystemBackgroundColor];
    self.card.layer.cornerRadius = 16;
    self.card.layer.borderColor = [UIColor separatorColor].CGColor;
    self.card.layer.borderWidth = 0.5;
    [self addSubview:self.card];

    UILabel *title = [[UILabel alloc] init];
    title.text = L(@"settings");
    title.textColor = [UIColor labelColor];
    title.font = [UIFont boldSystemFontOfSize:18];
    title.translatesAutoresizingMaskIntoConstraints = NO;

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    [closeBtn setTitle:L(@"done") forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:16];
    closeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [closeBtn addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];

    self.aspectSeg = [[UISegmentedControl alloc] initWithItems:@[
        L(@"aspect_original"), L(@"aspect_4x3"), L(@"aspect_fill")
    ]];
    self.aspectSeg.selectedSegmentIndex = [Settings shared].aspectMode;
    [self.aspectSeg addTarget:self action:@selector(aspectChanged)
             forControlEvents:UIControlEventValueChanged];

    self.langSeg = [[UISegmentedControl alloc] initWithItems:@[L(@"lang_zh"), L(@"lang_en")]];
    self.langSeg.selectedSegmentIndex = [Settings shared].language;
    [self.langSeg addTarget:self action:@selector(languageChanged)
           forControlEvents:UIControlEventValueChanged];

    self.controlsSwitch = [[UISwitch alloc] init];
    self.controlsSwitch.on = [Settings shared].controlsVisible;
    [self.controlsSwitch addTarget:self action:@selector(controlsChanged)
                  forControlEvents:UIControlEventValueChanged];

    UIButton *editBtn = [self actionButtonWithTitle:L(@"edit_controls")
                                             action:@selector(editTapped)
                                              color:nil];
    UIButton *reloadBtn = [self actionButtonWithTitle:L(@"reload_controls")
                                               action:@selector(reloadTapped)
                                                color:nil];
    UIButton *resetCtlBtn = [self actionButtonWithTitle:L(@"reset_controls")
                                                 action:@selector(resetControlsTapped)
                                                  color:[UIColor systemOrangeColor]];
    UIButton *resetBtn = [self actionButtonWithTitle:L(@"reset")
                                              action:@selector(resetTapped)
                                               color:[UIColor systemRedColor]];

    UILabel *hint = [[UILabel alloc] init];
    hint.text = L(@"hint_html");
    hint.textColor = [UIColor secondaryLabelColor];
    hint.font = [UIFont systemFontOfSize:12];
    hint.numberOfLines = 0;
    hint.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[
        [self rowWithTitle:L(@"aspect") control:self.aspectSeg],
        [self rowWithTitle:L(@"language") control:self.langSeg],
        [self rowWithTitle:L(@"show_controls") control:self.controlsSwitch],
        editBtn,
        reloadBtn,
        resetCtlBtn,
        resetBtn,
        hint,
    ]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 8;
    stack.alignment = UIStackViewAlignmentFill;
    stack.translatesAutoresizingMaskIntoConstraints = NO;

    [self.card addSubview:title];
    [self.card addSubview:closeBtn];
    [self.card addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [self.card.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [self.card.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
        [self.card.widthAnchor constraintEqualToAnchor:self.widthAnchor multiplier:0.86],

        [title.leadingAnchor constraintEqualToAnchor:self.card.leadingAnchor constant:20],
        [title.topAnchor constraintEqualToAnchor:self.card.topAnchor constant:18],

        [closeBtn.trailingAnchor constraintEqualToAnchor:self.card.trailingAnchor constant:-20],
        [closeBtn.centerYAnchor constraintEqualToAnchor:title.centerYAnchor],

        [stack.leadingAnchor constraintEqualToAnchor:self.card.leadingAnchor constant:20],
        [stack.trailingAnchor constraintEqualToAnchor:self.card.trailingAnchor constant:-20],
        [stack.topAnchor constraintEqualToAnchor:title.bottomAnchor constant:14],
        [stack.bottomAnchor constraintEqualToAnchor:self.card.bottomAnchor constant:-18],
    ]];
}

- (UIButton *)actionButtonWithTitle:(NSString *)title
                              action:(SEL)action
                               color:(UIColor *)color {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    [b setTitle:title forState:UIControlStateNormal];
    if (color) [b setTitleColor:color forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:15];
    b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    b.translatesAutoresizingMaskIntoConstraints = NO;
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [b.heightAnchor constraintEqualToConstant:36].active = YES;
    return b;
}

- (UIView *)rowWithTitle:(NSString *)title control:(UIView *)control {
    UIView *row = [[UIView alloc] init];
    UILabel *lbl = [[UILabel alloc] init];
    lbl.text = title;
    lbl.textColor = [UIColor labelColor];
    lbl.font = [UIFont systemFontOfSize:15];
    lbl.translatesAutoresizingMaskIntoConstraints = NO;
    control.translatesAutoresizingMaskIntoConstraints = NO;
    [row addSubview:lbl];
    [row addSubview:control];
    [NSLayoutConstraint activateConstraints:@[
        [lbl.leadingAnchor constraintEqualToAnchor:row.leadingAnchor],
        [lbl.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [control.trailingAnchor constraintEqualToAnchor:row.trailingAnchor],
        [control.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [lbl.trailingAnchor constraintLessThanOrEqualToAnchor:control.leadingAnchor constant:-12],
        [row.heightAnchor constraintEqualToConstant:40],
    ]];
    return row;
}

- (void)show {
    self.alpha = 0;
    if (self.superview) [self.superview bringSubviewToFront:self];
    [UIView animateWithDuration:0.18 animations:^{ self.alpha = 1.0; }];
}

- (void)dismiss {
    [self closeTapped];
}

- (void)closeTapped {
    [UIView animateWithDuration:0.15 animations:^{ self.alpha = 0; } completion:^(BOOL f) {
        if (self.onClose) self.onClose();
        [self removeFromSuperview];
    }];
}

- (void)aspectChanged {
    [Settings shared].aspectMode = (GBAspectMode)self.aspectSeg.selectedSegmentIndex;
    [[Settings shared] save];
    if (self.onChange) self.onChange();
}

- (void)languageChanged {
    [Settings shared].language = (AppLanguage)self.langSeg.selectedSegmentIndex;
    [[Settings shared] save];
    [self setupUI];
    if (self.onChange) self.onChange();
}

- (void)controlsChanged {
    [Settings shared].controlsVisible = self.controlsSwitch.isOn;
    [[Settings shared] save];
    if (self.onChange) self.onChange();
}

- (void)editTapped {
    if (self.onEditControls) self.onEditControls();
}

- (void)reloadTapped {
    if (self.onReloadControls) self.onReloadControls();
}

- (void)resetControlsTapped {
    __weak typeof(self) weakSelf = self;
    [ConfirmView presentInView:self.superview
                         title:L(@"confirm_reset_controls_title")
                       message:L(@"confirm_reset_controls_msg")
                  confirmTitle:L(@"reset_controls")
                   destructive:YES
                     onConfirm:^{
        if (weakSelf.onResetControls) weakSelf.onResetControls();
    }];
}

- (void)resetTapped {
    __weak typeof(self) weakSelf = self;
    [ConfirmView presentInView:self.superview
                         title:L(@"confirm_reset_title")
                       message:L(@"confirm_reset_msg")
                  confirmTitle:L(@"reset")
                   destructive:YES
                     onConfirm:^{
        [weakSelf performResetAll];
    }];
}

- (void)performResetAll {
    Settings *s = [Settings shared];
    s.aspectMode = GBAspectOriginal;
    s.language = AppLanguageZH;
    s.controlsVisible = YES;
    [s save];
    [self setupUI];
    if (self.onChange) self.onChange();
}

@end
