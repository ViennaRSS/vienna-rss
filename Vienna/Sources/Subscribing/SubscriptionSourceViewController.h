//
//  SubscriptionSourceViewController.h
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

@import Cocoa;

@class VNAFeedURL;
@protocol VNASubscriptionSourceViewControllerDelegate;

NS_ASSUME_NONNULL_BEGIN

extern NSStoryboardSceneIdentifier const VNASubscriptionSourceViewControllerSceneIdentifier;

@interface VNASubscriptionSourceViewController : NSViewController

- (nullable instancetype)initWithCoder:(NSCoder *)coder
                            initialURL:(nullable NSURL *)initialURL
                              delegate:(id<VNASubscriptionSourceViewControllerDelegate>)delegate
    NS_DESIGNATED_INITIALIZER;

- (instancetype)initWithNibName:(nullable NSNibName)nibNameOrNil
                         bundle:(nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
- (nullable instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (readonly, nullable, nonatomic) NSURL *initialURL;

@property (readonly, weak, nonatomic) id<VNASubscriptionSourceViewControllerDelegate> delegate;

@end

@protocol VNASubscriptionSourceViewControllerDelegate <NSObject>

- (void)subscriptionSourceViewController:(VNASubscriptionSourceViewController *)viewController
                    didFinishWithFeedURL:(VNAFeedURL *)feedURL;

- (void)subscriptionSourceViewControllerDidCancel:(VNASubscriptionSourceViewController *)viewController;

@end

NS_ASSUME_NONNULL_END
