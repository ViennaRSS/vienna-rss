//
//  SubscriptionModel.h
//  Vienna
//
//  Copyright 2014 Joshua Pore; 2021-2023, 2026 Eitot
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

@import Foundation;

@class VNAFeedURL;

NS_ASSUME_NONNULL_BEGIN

typedef void (^VNASubscriptionModelCompletionHandler)(VNAFeedURL * _Nullable feedURL, NSError * _Nullable error);

@interface SubscriptionModel : NSObject

- (void)getVerifiedFeedURLFromURL:(NSURL *)url
                completionHandler:(VNASubscriptionModelCompletionHandler)completionHandler;

- (void)cancelAllTasks;

@end

extern NSErrorDomain const VNASubscriptionModelErrorDomain;

NS_ERROR_ENUM(VNASubscriptionModelErrorDomain) {
    VNASubscriptionModelErrorCancelled = 1,
    VNASubscriptionModelErrorNoFeedURLFound,
    VNASubscriptionModelErrorURLRequestFailed,
};

NS_ASSUME_NONNULL_END
