//
//  ConfigureSubscriptionViewController.m
//  Vienna
//
//  Copyright 2026 Eitot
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

#import "SubscriptionConfigurationViewController.h"

#import "Database.h"
#import "FeedURL.h"
#import "Folder.h"
#import "StringExtensions.h"

NSStoryboardSceneIdentifier const VNASubscriptionConfigurationViewControllerSceneIdentifier = @"SubscriptionConfigurationViewController";

@interface VNASubscriptionConfigurationViewController () <NSTextFieldDelegate>

// MARK: Outlets

@property (weak, nonatomic) IBOutlet NSTextField *hostNameTextField;
@property (weak, nonatomic) IBOutlet NSTextField *folderNameTextField;
@property (weak, nonatomic) IBOutlet NSPopUpButton *groupFolderPopUpButton;
@property (weak, nonatomic) IBOutlet NSButton *subscribeButton;

@end

@implementation VNASubscriptionConfigurationViewController

// MARK: Initialization

- (instancetype)initWithCoder:(NSCoder *)coder
                      feedURL:(VNAFeedURL *)feedURL
         suggestedGroupFolder:(nullable Folder *)suggestedGroupFolder
       suggestedSiblingFolder:(nullable Folder *)suggestedSiblingFolder
                     delegate:(id<VNASubscriptionConfigurationViewControllerDelegate>)delegate
{
    self = [super initWithCoder:coder];
    if (self) {
        _feedURL = feedURL;
        _suggestedGroupFolder = suggestedGroupFolder;
        _suggestedSiblingFolder = suggestedSiblingFolder;
        _delegate = delegate;
    }
    return self;
}

// MARK: Lifecycle

- (void)viewDidLoad
{
    [super viewDidLoad];

    VNAFeedURL *feedURL = self.feedURL;
    NSURL *absoluteFeedURL = feedURL.absoluteURL;
    if (absoluteFeedURL.isFileURL) {
        self.hostNameTextField.stringValue = absoluteFeedURL.lastPathComponent;
    } else {
        self.hostNameTextField.stringValue = absoluteFeedURL.host;
    }
    NSString *feedTitle = feedURL.title;
    if (feedTitle) {
        self.folderNameTextField.stringValue = feedTitle;
    }
    [self setUpGroupFolderPopUpButton];
    [self updateSubscribeButton];
}

- (void)viewDidAppear
{
    [super viewDidAppear];

    [self.view.window makeFirstResponder:self.folderNameTextField];
}

// MARK: Actions

- (IBAction)subscribe:(NSButton *)sender
{
    NSTextField *folderNameTextField = self.folderNameTextField;
    NSString *folderName = folderNameTextField.stringValue;

    if ([Database.sharedManager folderFromName:folderName]) {
        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = NSLocalizedString(
            @"A folder with that name already exists",
            @"Message text of an alert");
        [alert runModal];
        return;
    }

    Folder *groupFolder =
        self.groupFolderPopUpButton.selectedItem.representedObject;
    // If the user did not choose the suggested group folder, do not use the
    // suggested sibling folder either. This is a stopgap until sibling folder
    // selection is implemented.
    Folder *siblingFolder = [groupFolder isEqual:self.suggestedGroupFolder]
        ? self.suggestedSiblingFolder
        : nil;
    [self.delegate subscriptionConfigurationViewController:self
                                       didSelectFolderName:folderName
                                               groupFolder:groupFolder
                                             siblingFolder:siblingFolder];
}

- (IBAction)cancel:(NSButton *)sender
{
    [self.delegate subscriptionConfigurationViewControllerDidCancel:self];
}

// MARK: Private methods

- (void)setUpGroupFolderPopUpButton
{
    Database *database = Database.sharedManager;
    NSMutableArray<Folder *> *folders =
        [[database arrayOfAllFolders] mutableCopy];
    NSPredicate *predicate =
        [NSPredicate predicateWithFormat:@"type == %d", VNAFolderTypeGroup];
    [folders filterUsingPredicate:predicate];
    if (folders.count == 0) {
        self.groupFolderPopUpButton.enabled = NO;
        return;
    }
    [folders sortUsingSelector:@selector(folderNameCompare:)];
    NSPopUpButton *popUpButton = self.groupFolderPopUpButton;
    Folder *selectedFolder = self.suggestedGroupFolder;
    for (Folder *folder in folders) {
        NSMenuItem *menuItem = [[NSMenuItem alloc] initWithTitle:folder.name
                                                          action:NULL
                                                   keyEquivalent:@""];
        menuItem.representedObject = folder;
        [popUpButton.menu addItem:menuItem];
        if ([selectedFolder isEqual:folder]) {
            [popUpButton selectItem:menuItem];
        }
    }
}

- (void)updateSubscribeButton
{
    NSString *folderName = self.folderNameTextField.stringValue;
    self.subscribeButton.enabled = !folderName.vna_isBlank;
}

// MARK: - NSTextFieldDelegate

- (void)controlTextDidChange:(NSNotification *)obj
{
    if ([obj.object isEqual:self.folderNameTextField]) {
        [self updateSubscribeButton];
    }
}

@end
