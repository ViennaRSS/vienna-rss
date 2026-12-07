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
#import "Folder.h"
#import "SubscriptionRequest.h"
#import "SubscriptionSourceViewController.h"

static NSStoryboardName const VNASubscribeStoryboardName = @"Subscribe";

@interface VNASubscribeViewController () <VNASubscriptionSourceViewControllerDelegate>

@end

@implementation VNASubscribeViewController

// MARK: Initialization

+ (instancetype)instantiateFromStoryboard
{
    NSStoryboard *storyboard = [NSStoryboard storyboardWithName:VNASubscribeStoryboardName
                                                         bundle:NSBundle.mainBundle];
    return [storyboard instantiateInitialController];
}

// MARK: Lifecycle

- (void)viewDidLoad
{
    [super viewDidLoad];

    [self embedChildViewController:[self subscriptionSourceViewController]];
}

// MARK: Private methods

- (VNASubscriptionSourceViewController *)subscriptionSourceViewController
{
    NSStoryboardControllerCreator creator = ^id _Nullable(NSCoder *coder) {
        return [[VNASubscriptionSourceViewController alloc] initWithCoder:coder
                                                               initialURL:self.request.url
                                                                 delegate:self];
    };
    VNASubscriptionSourceViewController *viewController =
        [self.storyboard instantiateControllerWithIdentifier:VNASubscriptionSourceViewControllerSceneIdentifier
                                                     creator:creator];
    return viewController;
}

// This method assumes that the autoresizing mask is used for Auto Layout.
- (void)embedChildViewController:(NSViewController *)viewController
{
    [self addChildViewController:viewController];

    NSView *parentView = self.view;
    NSView *childView = viewController.view;
    [parentView addSubview:childView];
    childView.frame = parentView.bounds;
}

// MARK: - VNASubscriptionSourceViewControllerDelegate

- (void)subscriptionSourceViewController:(VNASubscriptionSourceViewController *)viewController
                    didFinishWithFeedURL:(NSURL *)feedURL
{
    NSInteger groupFolderID = self.request.groupFolder ? self.request.groupFolder.itemId : -1;
    NSInteger siblingFolderID = self.request.siblingFolder ? self.request.siblingFolder.itemId : -1;

    // call the controller to create the new subscription
    // or select the existing one if it already exists
    [APPCONTROLLER createNewSubscription:feedURL.absoluteString
                             underFolder:groupFolderID
                              afterChild:siblingFolderID];

    // Close the window
    [self dismissController:self];
}

- (void)subscriptionSourceViewControllerDidCancel:(VNASubscriptionSourceViewController *)viewController
{
    [self dismissController:self];
}

@end
