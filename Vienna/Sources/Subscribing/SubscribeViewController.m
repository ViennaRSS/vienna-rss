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
#import "FeedURL.h"
#import "Folder.h"
#import "SubscriptionConfigurationViewController.h"
#import "SubscriptionRequest.h"
#import "SubscriptionSourceViewController.h"

static NSStoryboardName const VNASubscribeStoryboardName = @"Subscribe";

@interface VNASubscribeViewController () <VNASubscriptionSourceViewControllerDelegate,
                                          VNASubscriptionConfigurationViewControllerDelegate>

@property (nonatomic) VNAFeedURL *selectedFeedURL;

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

- (VNASubscriptionConfigurationViewController *)subscriptionConfigurationViewController
{
    NSStoryboardControllerCreator creator = ^id _Nullable(NSCoder *coder) {
        VNASubscriptionRequest *request = self.request;
        return [[VNASubscriptionConfigurationViewController alloc] initWithCoder:coder
                                                                         feedURL:self.selectedFeedURL
                                                            suggestedGroupFolder:request.groupFolder
                                                          suggestedSiblingFolder:request.siblingFolder
                                                                        delegate:self];
    };
    VNASubscriptionConfigurationViewController *viewController =
        [self.storyboard instantiateControllerWithIdentifier:VNASubscriptionConfigurationViewControllerSceneIdentifier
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

- (void)transitionFromChildViewController:(NSViewController *)oldViewController
                    toChildViewController:(NSViewController *)newViewController
{
    [self addChildViewController:newViewController];

    // To have a flowing, animated transition between the views, the window's
    // content size has to be updated as well. For this, the new child view's
    // target size has to be obtained first.
    NSView *parentView = self.view;
    NSSize parentSize = parentView.bounds.size;
    NSView *newChildView = newViewController.view;

    // Keep the current width, which the user may have changed, unless the new
    // child view's fitting width is wider.
    CGFloat targetWidth = MAX(parentSize.width, newChildView.fittingSize.width);

    // The new child view's fitting height (for the target width) can only be
    // obtained once the new child view's layout is calculated, which will not
    // have happened yet. Therefore, the new child view will update its layout
    // now, while being constrained by the target width.
    NSLayoutConstraint *widthConstraint =
        [newChildView.widthAnchor constraintEqualToConstant:targetWidth];
    [newChildView addConstraint:widthConstraint];
    [newChildView layoutSubtreeIfNeeded];
    CGFloat targetHeight = newChildView.fittingSize.height;
    [newChildView removeConstraint:widthConstraint];

    NSSize newViewSize = NSMakeSize(targetWidth, targetHeight);
    BOOL windowShouldResize = !NSEqualSizes(newViewSize, parentSize);

    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.allowsImplicitAnimation = YES;

        if (windowShouldResize) {
            NSWindow *window = parentView.window;
            if ([window.contentViewController isEqual:self] && window.isSheet) {
                [window setContentSize:newViewSize];
            }
        }

        // The transition must use the NSViewControllerTransitionNone option,
        // otherwise it will interfere with the animation context animations.
        [self transitionFromViewController:oldViewController
                          toViewController:newViewController
                                   options:NSViewControllerTransitionNone
                         completionHandler:^{
            newChildView.translatesAutoresizingMaskIntoConstraints = NO;
            [NSLayoutConstraint activateConstraints:@[
                [newChildView.topAnchor constraintEqualToAnchor:parentView.topAnchor],
                [newChildView.bottomAnchor constraintEqualToAnchor:parentView.bottomAnchor],
                [newChildView.leadingAnchor constraintEqualToAnchor:parentView.leadingAnchor],
                [newChildView.trailingAnchor constraintEqualToAnchor:parentView.trailingAnchor],
            ]];

            [oldViewController removeFromParentViewController];
        }];
    }];
}

// MARK: - VNASubscriptionSourceViewControllerDelegate

- (void)subscriptionSourceViewController:(VNASubscriptionSourceViewController *)viewController
                    didFinishWithFeedURL:(VNAFeedURL *)feedURL
{
    self.selectedFeedURL = feedURL;

    [self transitionFromChildViewController:viewController
                      toChildViewController:[self subscriptionConfigurationViewController]];
}

- (void)subscriptionSourceViewControllerDidCancel:(VNASubscriptionSourceViewController *)viewController
{
    [self dismissController:self];
}

// MARK: - VNASubscriptionConfigurationViewControllerDelegate

- (void)subscriptionConfigurationViewController:(VNASubscriptionConfigurationViewController *)viewController
                            didSelectFolderName:(NSString *)folderName
                                    groupFolder:(nullable Folder *)groupFolder
                                  siblingFolder:(nullable Folder *)siblingFolder
{
    NSInteger groupFolderID = groupFolder ? groupFolder.itemId : -1;
    NSInteger siblingFolderID = siblingFolder ? siblingFolder.itemId : -1;
    [APPCONTROLLER createNewSubscription:self.selectedFeedURL.absoluteURL.absoluteString
                              folderName:folderName
                             underFolder:groupFolderID
                              afterChild:siblingFolderID];

    [self dismissController:self];
}

- (void)subscriptionConfigurationViewControllerDidCancel:(VNASubscriptionConfigurationViewController *)viewController
{
    [self dismissController:self];
}

@end
