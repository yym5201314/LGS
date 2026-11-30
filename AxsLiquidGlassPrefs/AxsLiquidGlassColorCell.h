#pragma once

#import <Preferences/PSTableCell.h>

// Hex colour row backed by UIColorPickerViewController; writes through the same
// single-file store as every other control in the panel.
@interface AxsLiquidGlassColorCell : PSTableCell
@end
