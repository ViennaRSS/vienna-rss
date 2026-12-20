//
//  SubscribeViewController.h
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

@class VNASubscriptionRequest;

NS_ASSUME_NONNULL_BEGIN

// When this view controller is presented via -presentViewControllerAsSheet: or
// -presentViewControllerAsModalWindow:, it will become the window's delegate.
NS_SWIFT_NAME(SubscribeViewController)
@interface VNASubscribeViewController : NSViewController <NSTextFieldDelegate,
                                                          NSWindowDelegate>

+ (VNASubscribeViewController *)instantiateFromStoryboard;

/// The request's data will be displayed when the view controller is presented.
/// - Important: Setting this while the view is presented won't have any effect.
@property (nullable, nonatomic) VNASubscriptionRequest *request;

@end

NS_ASSUME_NONNULL_END
