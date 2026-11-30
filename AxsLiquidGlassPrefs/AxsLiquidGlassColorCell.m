#import "AxsLiquidGlassColorCell.h"
#import "AxsLiquidGlassPreferences.h"
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>
#include <math.h>

@interface AxsLiquidGlassColorCell () <UIColorPickerViewControllerDelegate>
@property (nonatomic, strong) UIView *axs_liquidglass_swatch;
@property (nonatomic, strong) UILabel *axs_liquidglass_hexLabel;
@end

@implementation AxsLiquidGlassColorCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style
              reuseIdentifier:(NSString *)identifier
                    specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier specifier:specifier];
    if (self) {
        _axs_liquidglass_swatch = [[UIView alloc] initWithFrame:CGRectZero];
        _axs_liquidglass_swatch.layer.cornerRadius = 6.0;
        _axs_liquidglass_swatch.layer.borderWidth = 1.0 / UIScreen.mainScreen.scale;
        _axs_liquidglass_swatch.layer.borderColor = UIColor.separatorColor.CGColor;
        [self.contentView addSubview:_axs_liquidglass_swatch];

        _axs_liquidglass_hexLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _axs_liquidglass_hexLabel.font = [UIFont monospacedDigitSystemFontOfSize:15
                                                                         weight:UIFontWeightRegular];
        _axs_liquidglass_hexLabel.textColor = UIColor.secondaryLabelColor;
        _axs_liquidglass_hexLabel.textAlignment = NSTextAlignmentRight;
        [self.contentView addSubview:_axs_liquidglass_hexLabel];

        self.selectionStyle = UITableViewCellSelectionStyleNone;
        UITapGestureRecognizer *tap =
            [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(axs_liquidglass_handleTap:)];
        [self.contentView addGestureRecognizer:tap];
        [self axs_liquidglass_reloadState];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat height = CGRectGetHeight(self.contentView.bounds);
    CGFloat width = CGRectGetWidth(self.contentView.bounds);
    self.textLabel.frame = CGRectMake(16.0, 0, width * 0.55, height);
    self.axs_liquidglass_hexLabel.frame = CGRectMake(width - 100.0, 0, 60.0, height);
    self.axs_liquidglass_swatch.frame = CGRectMake(width - 32.0, (height - 22.0) / 2.0, 22.0, 22.0);
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    [super refreshCellContentsWithSpecifier:specifier];
    [self axs_liquidglass_reloadState];
}

- (NSString *)axs_liquidglass_currentHex {
    NSString *key = [self.specifier propertyForKey:@"key"];
    id stored = axs_liquidglass_readPreferences()[key];
    if ([stored isKindOfClass:[NSString class]]) {
        return stored;
    }
    return [self.specifier propertyForKey:@"default"];
}

- (void)axs_liquidglass_reloadState {
    self.textLabel.text = self.specifier.name ?: @"";
    NSString *hex = [self axs_liquidglass_currentHex];
    UIColor *color = [self axs_liquidglass_colorFromHex:hex] ?: UIColor.clearColor;
    self.axs_liquidglass_swatch.backgroundColor = color;
    self.axs_liquidglass_hexLabel.text = hex.uppercaseString ?: @"";
}

- (UIColor *)axs_liquidglass_colorFromHex:(NSString *)hex {
    NSString *text = [hex hasPrefix:@"#"] ? [hex substringFromIndex:1] : hex;
    if (text.length != 6 && text.length != 8) {
        return nil;
    }
    unsigned long long raw = 0;
    NSScanner *scanner = [NSScanner scannerWithString:text];
    if (![scanner scanHexLongLong:&raw] || !scanner.isAtEnd) {
        return nil;
    }
    CGFloat alpha = text.length == 8 ? (CGFloat)(raw & 0xFF) / 255.0 : 1.0;
    if (text.length == 8) {
        raw >>= 8;
    }
    return [UIColor colorWithRed:(CGFloat)((raw >> 16) & 0xFF) / 255.0
                           green:(CGFloat)((raw >> 8) & 0xFF) / 255.0
                            blue:(CGFloat)(raw & 0xFF) / 255.0
                           alpha:alpha];
}

- (NSString *)axs_liquidglass_hexFromColor:(UIColor *)color {
    CGFloat red = 0, green = 0, blue = 0, alpha = 0;
    if (![color getRed:&red green:&green blue:&blue alpha:&alpha]) {
        return nil;
    }
    return [NSString stringWithFormat:@"#%02X%02X%02X",
            (unsigned)(lrint(red * 255.0)), (unsigned)(lrint(green * 255.0)), (unsigned)(lrint(blue * 255.0))];
}

- (UIViewController *)axs_liquidglass_viewController {
    UIResponder *responder = self;
    while (responder && ![responder isKindOfClass:[UIViewController class]]) {
        responder = responder.nextResponder;
    }
    return (UIViewController *)responder;
}

- (void)axs_liquidglass_handleTap:(UITapGestureRecognizer *)gesture {
    UIColorPickerViewController *picker = [[UIColorPickerViewController alloc] init];
    picker.delegate = self;
    picker.supportsAlpha = NO;
    UIColor *color = [self axs_liquidglass_colorFromHex:[self axs_liquidglass_currentHex]];
    if (color) {
        picker.selectedColor = color;
    }
    [[self axs_liquidglass_viewController] presentViewController:picker animated:YES completion:nil];
}

- (void)colorPickerViewControllerDidSelectColor:(UIColorPickerViewController *)viewController {
    [self axs_liquidglass_storeColor:viewController.selectedColor];
}

- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController {
    [self axs_liquidglass_storeColor:viewController.selectedColor];
}

- (void)axs_liquidglass_storeColor:(UIColor *)color {
    NSString *hex = [self axs_liquidglass_hexFromColor:color];
    NSString *key = [self.specifier propertyForKey:@"key"];
    if (hex.length == 0 || key.length == 0) {
        return;
    }
    NSError *error = nil;
    if (!axs_liquidglass_writePreference(key, hex, &error)) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"颜色未保存"
            message:error.localizedDescription ?: @"请检查配置文件路径和写入权限。"
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"确定" style:UIAlertActionStyleDefault handler:nil]];
        [[self axs_liquidglass_viewController] presentViewController:alert animated:YES completion:nil];
    }
    [self axs_liquidglass_reloadState];
}

@end
