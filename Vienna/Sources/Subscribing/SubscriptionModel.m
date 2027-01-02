//
//  SubscriptionModel.m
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

#import "SubscriptionModel.h"

#import "Vienna-Swift.h"

NSErrorDomain const VNASubscriptionModelErrorDomain = @"VNASubscriptionModelErrorDomain";

@interface SubscriptionModel ()

@property (nonatomic) NSURLSession *urlSession;

@end

@implementation SubscriptionModel

// MARK: Initialization

- (instancetype)init
{
    self = [super init];
    if (self) {
        NSURLSessionConfiguration *config =
            NSURLSessionConfiguration.defaultSessionConfiguration;
        config.HTTPAdditionalHeaders = @{@"User-Agent": userAgent()};
        _urlSession = [NSURLSession sessionWithConfiguration:config];
    }
    return self;
}

- (void)dealloc
{
    [_urlSession invalidateAndCancel];
}

// MARK: Public methods

/*!
* Verifies the specified URL. This is the auto-discovery phase that is described at
* http://diveintomark.org/archives/2002/08/15/ultraliberal_rss_locator
*
* Basically we examine the data at the specified URL and if it is an RSS feed
* then OK. Otherwise if it looks like an HTML page, we scan for links in the
* page text.
*
*  @param rssFeedURL A pointer to the URL to verify
*/
- (void)getVerifiedFeedURLFromURL:(NSURL *)rssFeedURL
                completionHandler:(VNASubscriptionModelCompletionHandler)completionHandler
{
    // If the URL starts with feed or ends with a feed extension then we're going
    // assume it's a feed.
    if ([rssFeedURL.scheme isEqualToString:@"feed"]) {
        completionHandler([VNAFeedURL feedURLWithURL:rssFeedURL title:nil], nil);
        return;
    }
    
    if ([rssFeedURL.pathExtension isEqualToString:@"rss"] || [rssFeedURL.pathExtension isEqualToString:@"rdf"] || [rssFeedURL.pathExtension isEqualToString:@"xml"]) {
        completionHandler([VNAFeedURL feedURLWithURL:rssFeedURL title:nil], nil);
        return;
    }
    
    // OK. Now we're at the point where can't be reasonably sure that
    // the URL points to a feed. Time to look at the content.
    if (rssFeedURL.scheme == nil) {
        rssFeedURL = [NSURL URLWithString:[@"http://" stringByAppendingString:rssFeedURL.absoluteString]];
    }

    NSURLSessionDataTask *task = [self.urlSession dataTaskWithURL:rssFeedURL
                                                completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (error) {
            NSError *subscriptionModelError;
            if (error.code == NSURLErrorCancelled) {
                subscriptionModelError =
                    [NSError errorWithDomain:VNASubscriptionModelErrorDomain
                                        code:VNASubscriptionModelErrorCancelled
                                    userInfo:nil];
            } else {
                subscriptionModelError =
                    [NSError errorWithDomain:VNASubscriptionModelErrorDomain
                                        code:VNASubscriptionModelErrorURLRequestFailed
                                    userInfo:@{NSUnderlyingErrorKey: error}];
            }
            dispatch_async(dispatch_get_main_queue(), ^{
                completionHandler(nil, subscriptionModelError);
            });
            return;
        }

        if (((NSHTTPURLResponse *)response).statusCode != 200) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completionHandler([VNAFeedURL feedURLWithURL:rssFeedURL title:nil], error);
            });
            return;
        }

        VNAFeedDiscoverer *discoverer = [[VNAFeedDiscoverer alloc] initWithData:data
                                                                        baseURL:rssFeedURL];
        NSArray<VNAFeedURL *> *urls = [discoverer feedURLs];
        if (urls.count > 0) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completionHandler(urls.firstObject, nil);
            });
        } else {
            dispatch_async(dispatch_get_main_queue(), ^{
                // TODO: Handle VNASubscriptionModelErrorNoFeedURLFound
                // TODO: Validate RSS/Atom/JSON data too
                completionHandler(rssFeedURL, nil);
            });
        }
    }];
    [task resume];
}

- (void)cancelAllTasks
{
    [self.urlSession
        getAllTasksWithCompletionHandler:^(NSArray<__kindof NSURLSessionTask *> *tasks) {
            for (NSURLSessionTask *task in tasks) {
                [task cancel];
            }
        }];
}

@end
