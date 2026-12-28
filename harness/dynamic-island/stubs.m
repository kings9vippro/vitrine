#import <UIKit/UIKit.h>
#import "Core/SGPrefs.h"
#import "Core/SGLanguage.h"
#import "Shared/Player/PlayerState.h"
#import "Settings/SGModPage.h"

BOOL SGFlag(NSString *key, BOOL fallback) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:key];
    return value ? [value boolValue] : fallback;
}
void SGObservePrefs(void (^changed)(void)) { (void)changed; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) { (void)observer; }
SPTPlayerState *SGPlayerState(void) { return nil; }

NSString *SGURIString(id uri) {
    if ([uri isKindOfClass:NSString.class]) return uri;
    if ([uri isKindOfClass:NSURL.class]) return [uri absoluteString];
    return nil;
}
NSString *SGL(NSString *english) { return english; }

SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key) { (void)title; (void)subtitle; (void)key; return nil; }
SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol) { (void)symbol; return row; }
