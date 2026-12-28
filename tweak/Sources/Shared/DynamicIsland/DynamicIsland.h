// A Spotify-only Dynamic Island-style now-playing capsule for older notched iPhones.
// It is deliberately hosted in the app window (never SpringBoard), is non-interactive,
// and is removed with the full-screen player. No system status-bar or notification hooks.
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"

#define SGKeyDynamicIsland @"spotifyglass.dynamicIsland"

void SGDynamicIslandUpdate(UIView *playerPlane);
void SGDynamicIslandRemove(UIView *playerPlane);
NSArray *SGDynamicIslandSettingsRows(void);
