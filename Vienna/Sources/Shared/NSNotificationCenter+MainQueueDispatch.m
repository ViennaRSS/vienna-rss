//
//  NSNotificationCenter+MainQueueDispatch.m
//  Vienna
//
//  Copyright 2012, 2014 Barijaona Ramaholimihaso; 2017, 2021, 2027 Eitot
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

#import "NSNotificationCenter+MainQueueDispatch.h"

@implementation NSNotificationCenter (MainQueueDispatch)

- (void)vna_postNotificationOnMainThreadWithName:(NSString *)name
                                          object:(id)object {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self postNotificationName:name object:object];
    });
}

- (void)vna_postNotificationNameOnMainQueue:(NSNotificationName)name
                                     object:(nullable id)object
                                   userInfo:(nullable NSDictionary *)userInfo
{
    dispatch_async(dispatch_get_main_queue(), ^{
        [self postNotificationName:name object:object userInfo:userInfo];
    });
}

@end
