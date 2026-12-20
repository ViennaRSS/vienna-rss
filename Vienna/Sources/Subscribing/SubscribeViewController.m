//
//  SubscribeViewController.m
//  Vienna
//
//  Copyright 2004-2005 Steve Palmer; 2024-2026 Eitot
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  https://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

#import "SubscribeViewController.h"

#import "AppController.h"
#import "Database.h"
#import "FeedSourcePlugin.h"
#import "Folder.h"
#import "PluginManager.h"
#import "StringExtensions.h"
#import "SubscriptionModel.h"
#import "SubscriptionRequest.h"

static NSStoryboardName const VNAStoryboardNameSubscribe = @"Subscribe";

@interface VNASubscribeViewController ()

@property (nonatomic) SubscriptionModel *subscriptionModel;

@property (weak, nonatomic) NSMenuItem *webPageMenuItem;
@property (weak, nonatomic) NSMenuItem *localFileMenuItem;

@property (weak, nonatomic) IBOutlet NSTextField *feedSourceTextField;
@property (weak, nonatomic) IBOutlet NSProgressIndicator *progressIndicator;

@end

@implementation VNASubscribeViewController {
    IBOutlet NSTextField *linkTitle;
    IBOutlet NSPopUpButton *feedSource;
    IBOutlet NSButton *subscribeButton;
    IBOutlet NSButton *siteHomePageButton;
}

// MARK: Initialization

- (nullable instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        _subscriptionModel = [[SubscriptionModel alloc] init];
    }
    return self;
}

- (void)dealloc
{
    [_subscriptionModel cancelAllTasks];
}

+ (VNASubscribeViewController *)instantiateFromStoryboard
{
    NSStoryboard *storyboard = [NSStoryboard storyboardWithName:VNAStoryboardNameSubscribe
                                                         bundle:NSBundle.mainBundle];
    return [storyboard instantiateInitialController];
}

// MARK: Lifecycle

- (void)viewDidLoad
{
    [super viewDidLoad];

    NSString *webPageMenuItemTitle = NSLocalizedString(@"URL", @"Title of a menu item");
    NSMenuItem *webPageMenuItem = [[NSMenuItem alloc] initWithTitle:webPageMenuItemTitle
                                                             action:NULL
                                                      keyEquivalent:@""];
    webPageMenuItem.representedObject =
        NSLocalizedString(@"Enter URL of RSS feed",
                          @"An instruction that will be shown above a text field.");
    [feedSource.menu addItem:webPageMenuItem];
    self.webPageMenuItem = webPageMenuItem;

    NSString *localFileMenuItemTitle = NSLocalizedString(@"Local file", @"Title of a menu item");
    NSMenuItem *localFileMenuItem = [[NSMenuItem alloc] initWithTitle:localFileMenuItemTitle
                                                               action:NULL
                                                        keyEquivalent:@""];
    localFileMenuItem.representedObject =
        NSLocalizedString(@"Enter the path under your home folder",
                          @"An instruction that will be shown above a text field.");
    [feedSource.menu addItem:localFileMenuItem];
    self.localFileMenuItem = localFileMenuItem;

    PluginManager *pluginManager = APPCONTROLLER.pluginManager;
    NSArray<VNAPlugin *> *plugins = [pluginManager pluginsOfType:[VNAFeedSourcePlugin class]];
    if (plugins.count > 0) {
        [feedSource.menu addItem:[NSMenuItem separatorItem]];
        for (VNAPlugin *plugin in plugins) {
            NSMenuItem *feedMenuItem = [[NSMenuItem alloc] initWithTitle:plugin.displayName
                                                                  action:NULL
                                                           keyEquivalent:@""];
            feedMenuItem.representedObject = plugin;
            [feedSource.menu addItem:feedMenuItem];
        }
    }

    self.feedSourceTextField.delegate = self;
}

- (void)viewWillAppear
{
    [super viewWillAppear];

    // Look on the pasteboard to see if there's an http:// url and, if so, prime the
    // URL field with it. A handy shortcut.
    NSString *candidateURL = self.request.url.absoluteString;
    BOOL fromClipboard = NO;
    if (!candidateURL) {
        NSData *pboardData = [NSPasteboard.generalPasteboard dataForType:NSPasteboardTypeString];
        if (pboardData) {
            NSString *pasteString =
                [[NSString alloc] initWithData:pboardData
                                      encoding:NSASCIIStringEncoding]
                    .vna_trimmed;
            NSString *lowerCasePasteString = pasteString.lowercaseString;
            if (lowerCasePasteString &&
                ([lowerCasePasteString hasPrefix:@"http://"] ||
                 [lowerCasePasteString hasPrefix:@"https://"] ||
                 [lowerCasePasteString hasPrefix:@"feed://"])) {
                candidateURL = pasteString;
                fromClipboard = YES;
            }
        }
    }
    // Work around (wrong) duplicate schemes
    NSString *lowercaseURL = candidateURL.lowercaseString;
    if ([lowercaseURL hasPrefix:@"feed:http://"] ||
        [lowercaseURL hasPrefix:@"feed:https://"]) {
        candidateURL = [candidateURL substringFromIndex:@"feed:".length];
    }
    // populate the sheet's text field for URL
    if (candidateURL) {
        self.feedSourceTextField.stringValue = candidateURL;
    } else {
        self.feedSourceTextField.stringValue = @"";
    }
    if (fromClipboard) {
        [self.feedSourceTextField selectText:self];
    }

    [self enableSubscribeButton];
    [self setLinkTitle];

    [self.view.window makeFirstResponder:self.feedSourceTextField];
}

// MARK: Subscribing

// Handle the URL subscription button.
- (IBAction)doSubscribe:(id)sender
{
    self.feedSourceTextField.enabled = NO;

    NSString *feedURLString = self.feedSourceTextField.stringValue.vna_trimmed;
    // Replace feed:// with http:// if necessary
    if ([feedURLString hasPrefix:@"feed://"]) {
        feedURLString = [NSString stringWithFormat:@"http://%@",
                                                   [feedURLString substringFromIndex:7]];
    }

    // Format the URL based on the selected feed source.
    NSMenuItem *selectedItem = feedSource.selectedItem;
    NSURL *rssFeedURL = nil;
    if ([selectedItem isEqual:self.webPageMenuItem]) {
        rssFeedURL = [NSURL URLWithString:feedURLString];
    } else if ([selectedItem isEqual:self.localFileMenuItem]) {
        rssFeedURL = [NSURL fileURLWithPath:feedURLString.stringByExpandingTildeInPath];
    } else if ([selectedItem.representedObject isKindOfClass:[VNAFeedSourcePlugin class]]) {
        VNAFeedSourcePlugin *plugin = selectedItem.representedObject;
        NSString *linkTemplate = plugin.queryString;
        if (linkTemplate.length > 0) {
            rssFeedURL = [NSURL URLWithString:[NSString stringWithFormat:linkTemplate,
                                                                         feedURLString]];
        }
    }

    // Validate the subscription, possibly replacing the feedURLString with a real one if
    // it originally pointed to a web page.
    [self.progressIndicator startAnimation:nil];
    [self.subscriptionModel getVerifiedFeedURLFromURL:rssFeedURL
                                    completionHandler:^(NSURL * _Nullable url, NSError * _Nullable error) {
        [self.progressIndicator stopAnimation:nil];

        if (error && error.code == VNASubscriptionModelErrorCancelled) {
            self.feedSourceTextField.enabled = YES;
            return;
        }

        // TODO: Implement this error
        if (error && error.code == VNASubscriptionModelErrorNoFeedURLFound) {
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = NSLocalizedString(
                @"Vienna could not retrieve any feeds from this URL.",
                @"Message text of an alert");
            alert.informativeText = NSLocalizedString(
                @"The URL may either be an invalid feed URL or the webpage does not link to any feeds.",
                @"Informative text of an alert");
            [alert runModal];
            self.feedSourceTextField.enabled = YES;
            return;
        }

        if (error && error.code == VNASubscriptionModelErrorURLRequestFailed) {
            NSError *underlyingError = error.userInfo[NSUnderlyingErrorKey];
            [self presentError:underlyingError];
            self.feedSourceTextField.enabled = YES;
            return;
        }

        // Check if we have already subscribed to this feed by seeing if a folder exists in the db
        if ([Database.sharedManager folderFromFeedURL:url.absoluteString]) {
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = NSLocalizedString(
                @"You are already subscribed to that feed",
                @"Message text of an alert");
            [alert runModal];
            self.feedSourceTextField.enabled = YES;
            return;
        }

        NSInteger groupFolderID = self.request.groupFolder ? self.request.groupFolder.itemId : -1;
        NSInteger siblingFolderID = self.request.siblingFolder ? self.request.siblingFolder.itemId : -1;

        // call the controller to create the new subscription
        // or select the existing one if it already exists
        [APPCONTROLLER createNewSubscription:url.absoluteString
                                 underFolder:groupFolderID
                                  afterChild:siblingFolderID];

        // Close the window
        [self dismissController:sender];
    }];
}

- (IBAction)cancel:(NSButton *)sender
{
    [self.subscriptionModel cancelAllTasks];
    [self dismissController:sender];
}

// Called when the user changes the selection in the popup menu.
- (IBAction)doLinkSourceChanged:(id)sender
{
    [self setLinkTitle];
}

// Set the text of the label that prompts for the link based on the source
// that the user selected from the popup menu.
- (void)setLinkTitle
{
    NSMenuItem *feedSourceItem = feedSource.selectedItem;
    NSString *linkTitleString = nil;
    BOOL showButton = NO;
    if (feedSourceItem) {
        id representedObject = feedSourceItem.representedObject;
        if ([representedObject isKindOfClass:[NSString class]]) {
            linkTitleString = representedObject;
            showButton = NO;
        } else if ([representedObject isKindOfClass:[VNAFeedSourcePlugin class]]) {
            VNAFeedSourcePlugin *plugin = representedObject;
            linkTitleString = plugin.hintLabel;
            showButton = plugin.homePageURL != nil;
        }
    }
    if (!linkTitleString) {
        linkTitleString = @"Link";
    }
    linkTitle.stringValue = [NSString stringWithFormat:@"%@:", linkTitleString];
    siteHomePageButton.hidden = !showButton;
}

- (IBAction)doShowSiteHomePage:(id)sender
{
    id representedObject = feedSource.selectedItem.representedObject;
    if ([representedObject isKindOfClass:[VNAFeedSourcePlugin class]]) {
        VNAFeedSourcePlugin *plugin = representedObject;
        [NSWorkspace.sharedWorkspace openURL:plugin.homePageURL];
    }
}

// Enable or disable the Subscribe button depending on whether or not there is a non-blank
// string in the input fields.
- (void)enableSubscribeButton
{
    NSString *feedURLString = self.feedSourceTextField.stringValue;
    subscribeButton.enabled = !feedURLString.vna_isBlank;
}

// MARK: - NSTextFieldDelegate

- (void)controlTextDidChange:(NSNotification *)obj
{
    if ([obj.object isEqual:self.feedSourceTextField]) {
        [self enableSubscribeButton];
    }
}

@end
