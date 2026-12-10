//
//  NSObject+VinKit.m
//  VinBaseComponents
//
//  Created by vin on 2021/5/25.
//

#import "NSObject+VinKit.h"
#import "NSString+VinKit.h"
#import "NSDecimalNumber+VinKit.h"
#import <objc/objc.h>
#import <objc/runtime.h>
#import <sys/utsname.h>
#import <CoreTelephony/CTTelephonyNetworkInfo.h>
#import <CoreTelephony/CTCarrier.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

@implementation NSObject (VinKit)

- (void)vv_setAssociateRetainValue:(id)value withKey:(void *)key {
    objc_setAssociatedObject(self, key, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)vv_setAssociateCopyValue:(id)value withKey:(void *)key {
    objc_setAssociatedObject(self, key, value, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (void)vv_setAssociateAssignValue:(id)value withKey:(void *)key {
    objc_setAssociatedObject(self, key, value, OBJC_ASSOCIATION_ASSIGN);
}

- (id)vv_getAssociatedValueForKey:(void *)key {
    return objc_getAssociatedObject(self, key);
}

- (void)vv_removeAssociatedValues {
    objc_removeAssociatedObjects(self);
}

@end


@implementation NSObject (VinDevice)

+ (NSURL *)vv_documentsURL {
    return [[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory
                                                   inDomains:NSUserDomainMask] lastObject];
}

+ (NSString *)vv_documentsPath {
    return [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES) firstObject];
}

+ (NSURL *)vv_cachesURL {
    return [[[NSFileManager defaultManager]
             URLsForDirectory:NSCachesDirectory
             inDomains:NSUserDomainMask] lastObject];
}

+ (NSString *)vv_cachesPath {
    return [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) firstObject];
}

+ (NSURL *)vv_libraryURL {
    return [[[NSFileManager defaultManager]
             URLsForDirectory:NSLibraryDirectory
             inDomains:NSUserDomainMask] lastObject];
}

+ (NSString *)vv_libraryPath {
    return [NSSearchPathForDirectoriesInDomains(NSLibraryDirectory, NSUserDomainMask, YES) firstObject];
}

+ (BOOL)vv_fileExistInMainBundle:(NSString *)name {
    NSString *bundlePath = [[NSBundle mainBundle] bundlePath];
    NSString *path = [NSString stringWithFormat:@"%@/%@", bundlePath, name];
    return [[NSFileManager defaultManager] fileExistsAtPath:path];
}

+ (NSString *)vv_appBundleName {
    return [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleName"];
}

+ (NSString *)vv_appDisplayName {
    return [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleDisplayName"];
}

+ (NSString *)vv_appBundleID {
    return [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleIdentifier"];
}

+ (NSString *)vv_appVersion {
    return [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
}

+ (NSString *)vv_appBuildVersion {
    return [[NSBundle mainBundle] objectForInfoDictionaryKey:@"CFBundleVersion"];
}

+ (NSString *)vv_userDeviceModel {
    if ([[UIDevice currentDevice] respondsToSelector:@selector(model)]) {
        NSString *deviceModel = [[UIDevice currentDevice] model];
        return deviceModel;
    } else {
        return nil;
    }
}

+ (NSString *)vv_userDeviceName {
    if ([[UIDevice currentDevice] respondsToSelector:@selector(name)]) {
        NSString *deviceName = [[UIDevice currentDevice] name];
        return deviceName;
    } else {
        return nil;
    }
}

+ (NSString *)vv_systemName {
    if ([[UIDevice currentDevice] respondsToSelector:@selector(systemName)]) {
        NSString *systemName = [[UIDevice currentDevice] systemName];
        return systemName;
    } else {
        return nil;
    }
}

+ (NSString *)vv_systemVersion {
    if ([[UIDevice currentDevice] respondsToSelector:@selector(systemVersion)]) {
        NSString *systemVersion = [[UIDevice currentDevice] systemVersion];
        return systemVersion;
    } else {
        return nil;
    }
}

+ (NSString *)vv_uuidForVendor {
    if ([[UIDevice currentDevice] respondsToSelector:@selector(identifierForVendor)]) {
        NSUUID *uuid = [[UIDevice currentDevice] identifierForVendor];
        return uuid.UUIDString;
    } else {
        return nil;
    }
}

+ (NSString *)vv_cfUUID {
    @try {
        CFUUIDRef theUUID = CFUUIDCreate(kCFAllocatorDefault);
        if (theUUID) {
            NSString *tempUniqueID = (__bridge NSString *)CFUUIDCreateString(kCFAllocatorDefault, theUUID);
            if (tempUniqueID == nil || tempUniqueID.length <= 0) {
                CFRelease(theUUID);
                return nil;
            }
            CFRelease(theUUID);
            return tempUniqueID;
        } else {
            CFRelease(theUUID);
            return nil;
        }
    }
    @catch (NSException *exception) {
        return nil;
    }
}

+ (NSString *)vv_deviceModel {
    if ([self vv_isSimulator]) {
        return [NSString stringWithFormat:@"%s", getenv("SIMULATOR_MODEL_IDENTIFIER")];
    }
    static dispatch_once_t onceToken;
    static NSString *model;
    dispatch_once(&onceToken, ^{
        struct utsname systemInfo;
        uname(&systemInfo);
        model = [NSString stringWithCString:systemInfo.machine encoding:NSUTF8StringEncoding];
    });
    return model;
}

+ (NSString *)vv_deviceName {
    static dispatch_once_t onceToken;
    static NSString *name;
    dispatch_once(&onceToken, ^{
        NSString *model = [self vv_deviceModel];
        if (model.length == 0) {
            name = @"Unknown Device";
            return;
        }

        // This device-model tag is undocumented; name coverage depends on the system database.
        if (@available(iOS 14.0, *)) {
            UTType *type = [UTType typeWithTag:model
                                    tagClass:@"com.apple.device-model-code"
                            conformingToType:nil];
            name = type.isDeclared ? type.localizedDescription : nil;
        }
        if (name.length == 0) {
            NSDictionary *dict = @{
                // See https://gist.github.com/adamawolf/3048717
                // See https://github.com/devicekit/DeviceKit/blob/master/Source/Device.swift.gyb
                // See https://appledb.dev/device-selection/
                @"iPhone1,1" : @"iPhone 1G",
                @"iPhone1,2" : @"iPhone 3G",
                @"iPhone2,1" : @"iPhone 3GS",
                @"iPhone3,1" : @"iPhone 4 (GSM)",
                @"iPhone3,2" : @"iPhone 4",
                @"iPhone3,3" : @"iPhone 4 (CDMA)",
                @"iPhone4,1" : @"iPhone 4S",
                @"iPhone5,1" : @"iPhone 5",
                @"iPhone5,2" : @"iPhone 5",
                @"iPhone5,3" : @"iPhone 5c",
                @"iPhone5,4" : @"iPhone 5c",
                @"iPhone6,1" : @"iPhone 5s",
                @"iPhone6,2" : @"iPhone 5s",
                @"iPhone7,1" : @"iPhone 6 Plus",
                @"iPhone7,2" : @"iPhone 6",
                @"iPhone8,1" : @"iPhone 6s",
                @"iPhone8,2" : @"iPhone 6s Plus",
                @"iPhone8,4" : @"iPhone SE",
                @"iPhone9,1" : @"iPhone 7",
                @"iPhone9,2" : @"iPhone 7 Plus",
                @"iPhone9,3" : @"iPhone 7",
                @"iPhone9,4" : @"iPhone 7 Plus",
                @"iPhone10,1" : @"iPhone 8",
                @"iPhone10,2" : @"iPhone 8 Plus",
                @"iPhone10,3" : @"iPhone X",
                @"iPhone10,4" : @"iPhone 8",
                @"iPhone10,5" : @"iPhone 8 Plus",
                @"iPhone10,6" : @"iPhone X",
                @"iPhone11,2" : @"iPhone XS",
                @"iPhone11,4" : @"iPhone XS Max",
                @"iPhone11,6" : @"iPhone XS Max CN",
                @"iPhone11,8" : @"iPhone XR",
                @"iPhone12,1" : @"iPhone 11",
                @"iPhone12,3" : @"iPhone 11 Pro",
                @"iPhone12,5" : @"iPhone 11 Pro Max",
                @"iPhone12,8" : @"iPhone SE (2nd generation)",
                @"iPhone13,1" : @"iPhone 12 mini",
                @"iPhone13,2" : @"iPhone 12",
                @"iPhone13,3" : @"iPhone 12 Pro",
                @"iPhone13,4" : @"iPhone 12 Pro Max",
                @"iPhone14,4" : @"iPhone 13 mini",
                @"iPhone14,5" : @"iPhone 13",
                @"iPhone14,2" : @"iPhone 13 Pro",
                @"iPhone14,3" : @"iPhone 13 Pro Max",
                @"iPhone14,6" : @"iPhone SE (3rd generation)",
                @"iPhone14,7" : @"iPhone 14",
                @"iPhone14,8" : @"iPhone 14 Plus",
                @"iPhone15,2" : @"iPhone 14 Pro",
                @"iPhone15,3" : @"iPhone 14 Pro Max",
                @"iPhone15,4" : @"iPhone 15",
                @"iPhone15,5" : @"iPhone 15 Plus",
                @"iPhone16,1" : @"iPhone 15 Pro",
                @"iPhone16,2" : @"iPhone 15 Pro Max",
                @"iPhone17,1" : @"iPhone 16 Pro",
                @"iPhone17,2" : @"iPhone 16 Pro Max",
                @"iPhone17,3" : @"iPhone 16",
                @"iPhone17,4" : @"iPhone 16 Plus",
                @"iPhone17,5" : @"iPhone 16e",
                @"iPhone18,3" : @"iPhone 17",
                @"iPhone18,1" : @"iPhone 17 Pro",
                @"iPhone18,2" : @"iPhone 17 Pro Max",
                @"iPhone18,4" : @"iPhone Air",
                @"iPhone18,5" : @"iPhone 17e",
                @"iPhone19,2" : @"iPhone 18 Pro",
                @"iPhone19,3" : @"iPhone 18 Pro Max",
                @"iPhone19,7" : @"iPhone 18 Pro Max",
                @"iPhone19,4" : @"iPhone Duo",

                @"iPad1,1" : @"iPad 1",
                @"iPad2,1" : @"iPad 2 (WiFi)",
                @"iPad2,2" : @"iPad 2 (GSM)",
                @"iPad2,3" : @"iPad 2 (CDMA)",
                @"iPad2,4" : @"iPad 2",
                @"iPad2,5" : @"iPad mini 1",
                @"iPad2,6" : @"iPad mini 1",
                @"iPad2,7" : @"iPad mini 1",
                @"iPad3,1" : @"iPad 3 (WiFi)",
                @"iPad3,2" : @"iPad 3 (4G)",
                @"iPad3,3" : @"iPad 3 (4G)",
                @"iPad3,4" : @"iPad 4",
                @"iPad3,5" : @"iPad 4",
                @"iPad3,6" : @"iPad 4",
                @"iPad4,1" : @"iPad Air",
                @"iPad4,2" : @"iPad Air",
                @"iPad4,3" : @"iPad Air",
                @"iPad4,4" : @"iPad mini 2",
                @"iPad4,5" : @"iPad mini 2",
                @"iPad4,6" : @"iPad mini 2",
                @"iPad4,7" : @"iPad mini 3",
                @"iPad4,8" : @"iPad mini 3",
                @"iPad4,9" : @"iPad mini 3",
                @"iPad5,1" : @"iPad mini 4",
                @"iPad5,2" : @"iPad mini 4",
                @"iPad5,3" : @"iPad Air 2",
                @"iPad5,4" : @"iPad Air 2",
                @"iPad6,3" : @"iPad Pro (9.7 inch)",
                @"iPad6,4" : @"iPad Pro (9.7 inch)",
                @"iPad6,7" : @"iPad Pro (12.9 inch)",
                @"iPad6,8" : @"iPad Pro (12.9 inch)",
                @"iPad6,11": @"iPad 5 (WiFi)",
                @"iPad6,12": @"iPad 5 (Cellular)",
                @"iPad7,1" : @"iPad Pro (12.9 inch, 2nd generation)",
                @"iPad7,2" : @"iPad Pro (12.9 inch, 2nd generation)",
                @"iPad7,3" : @"iPad Pro (10.5 inch)",
                @"iPad7,4" : @"iPad Pro (10.5 inch)",
                @"iPad7,5" : @"iPad 6 (WiFi)",
                @"iPad7,6" : @"iPad 6 (Cellular)",
                @"iPad7,11": @"iPad 7 (WiFi)",
                @"iPad7,12": @"iPad 7 (Cellular)",
                @"iPad8,1" : @"iPad Pro (11 inch)",
                @"iPad8,2" : @"iPad Pro (11 inch)",
                @"iPad8,3" : @"iPad Pro (11 inch)",
                @"iPad8,4" : @"iPad Pro (11 inch)",
                @"iPad8,5" : @"iPad Pro (12.9 inch, 3rd generation)",
                @"iPad8,6" : @"iPad Pro (12.9 inch, 3rd generation)",
                @"iPad8,7" : @"iPad Pro (12.9 inch, 3rd generation)",
                @"iPad8,8" : @"iPad Pro (12.9 inch, 3rd generation)",
                @"iPad8,9" : @"iPad Pro (11 inch, 2nd generation)",
                @"iPad8,10" : @"iPad Pro (11 inch, 2nd generation)",
                @"iPad8,11" : @"iPad Pro (12.9 inch, 4th generation)",
                @"iPad8,12" : @"iPad Pro (12.9 inch, 4th generation)",
                @"iPad11,1" : @"iPad mini (5th generation)",
                @"iPad11,2" : @"iPad mini (5th generation)",
                @"iPad11,3" : @"iPad Air (3rd generation)",
                @"iPad11,4" : @"iPad Air (3rd generation)",
                @"iPad11,6" : @"iPad (8th generation, WiFi)",
                @"iPad11,7" : @"iPad (8th generation, Cellular)",
                @"iPad12,1" : @"iPad (9th generation)",
                @"iPad12,2" : @"iPad (9th generation)",
                @"iPad13,1" : @"iPad Air (4th generation)",
                @"iPad13,2" : @"iPad Air (4th generation)",
                @"iPad13,4" : @"iPad Pro (11 inch, 3rd generation)",
                @"iPad13,5" : @"iPad Pro (11 inch, 3rd generation)",
                @"iPad13,6" : @"iPad Pro (11 inch, 3rd generation)",
                @"iPad13,7" : @"iPad Pro (11 inch, 3rd generation)",
                @"iPad13,8" : @"iPad Pro (12.9 inch, 5th generation)",
                @"iPad13,9" : @"iPad Pro (12.9 inch, 5th generation)",
                @"iPad13,10" : @"iPad Pro (12.9 inch, 5th generation)",
                @"iPad13,11" : @"iPad Pro (12.9 inch, 5th generation)",
                @"iPad13,16" : @"iPad Air (5th generation)",
                @"iPad13,17" : @"iPad Air (5th generation)",
                @"iPad13,18" : @"iPad (10th generation)",
                @"iPad13,19" : @"iPad (10th generation)",
                @"iPad14,1" : @"iPad mini (6th generation)",
                @"iPad14,2" : @"iPad mini (6th generation)",
                @"iPad14,3" : @"iPad Pro 11 inch 4th Gen",
                @"iPad14,4" : @"iPad Pro 11 inch 4th Gen",
                @"iPad14,5" : @"iPad Pro 12.9 inch 6th Gen",
                @"iPad14,6" : @"iPad Pro 12.9 inch 6th Gen",
                @"iPad14,8" : @"iPad Air (11 inch, M2)",
                @"iPad14,9" : @"iPad Air (11 inch, M2)",
                @"iPad14,10" : @"iPad Air (13 inch, M2)",
                @"iPad14,11" : @"iPad Air (13 inch, M2)",
                @"iPad15,3" : @"iPad Air (11 inch, M3)",
                @"iPad15,4" : @"iPad Air (11 inch, M3)",
                @"iPad15,5" : @"iPad Air (13 inch, M3)",
                @"iPad15,6" : @"iPad Air (13 inch, M3)",
                @"iPad15,7" : @"iPad (A16)",
                @"iPad15,8" : @"iPad (A16)",
                @"iPad16,1" : @"iPad mini (A17 Pro)",
                @"iPad16,2" : @"iPad mini (A17 Pro)",
                @"iPad16,3" : @"iPad Pro (11 inch, M4)",
                @"iPad16,4" : @"iPad Pro (11 inch, M4)",
                @"iPad16,5" : @"iPad Pro (13 inch, M4)",
                @"iPad16,6" : @"iPad Pro (13 inch, M4)",
                @"iPad16,8" : @"iPad Air (11 inch, M4)",
                @"iPad16,9" : @"iPad Air (11 inch, M4)",
                @"iPad16,10" : @"iPad Air (13 inch, M4)",
                @"iPad16,11" : @"iPad Air (13 inch, M4)",
                @"iPad17,1" : @"iPad Pro (11 inch, M5)",
                @"iPad17,2" : @"iPad Pro (11 inch, M5)",
                @"iPad17,3" : @"iPad Pro (13 inch, M5)",
                @"iPad17,4" : @"iPad Pro (13 inch, M5)",
                @"iPad19,1" : @"iPad mini (A20 Pro)",
                @"iPad19,2" : @"iPad mini (A20 Pro)",

                @"iPod1,1" : @"iPod touch 1",
                @"iPod2,1" : @"iPod touch 2",
                @"iPod3,1" : @"iPod touch 3",
                @"iPod4,1" : @"iPod touch 4",
                @"iPod5,1" : @"iPod touch 5",
                @"iPod7,1" : @"iPod touch 6",
                @"iPod9,1" : @"iPod touch 7",

                @"i386" : @"Simulator x86",
                @"x86_64" : @"Simulator x64",
                @"arm64" : @"Simulator arm64",

                @"Watch1,1" : @"Apple Watch 38mm",
                @"Watch1,2" : @"Apple Watch 42mm",
                @"Watch2,3" : @"Apple Watch Series 2 38mm",
                @"Watch2,4" : @"Apple Watch Series 2 42mm",
                @"Watch2,6" : @"Apple Watch Series 1 38mm",
                @"Watch2,7" : @"Apple Watch Series 1 42mm",
                @"Watch3,1" : @"Apple Watch Series 3 38mm (LTE)",
                @"Watch3,2" : @"Apple Watch Series 3 42mm (LTE)",
                @"Watch3,3" : @"Apple Watch Series 3 38mm",
                @"Watch3,4" : @"Apple Watch Series 3 42mm",
                @"Watch4,1" : @"Apple Watch Series 4 40mm",
                @"Watch4,2" : @"Apple Watch Series 4 44mm",
                @"Watch4,3" : @"Apple Watch Series 4 40mm (LTE)",
                @"Watch4,4" : @"Apple Watch Series 4 44mm (LTE)",
                @"Watch5,1" : @"Apple Watch Series 5 40mm",
                @"Watch5,2" : @"Apple Watch Series 5 44mm",
                @"Watch5,3" : @"Apple Watch Series 5 40mm (LTE)",
                @"Watch5,4" : @"Apple Watch Series 5 44mm (LTE)",
                @"Watch5,9" : @"Apple Watch SE 40mm",
                @"Watch5,10" : @"Apple Watch SE 44mm",
                @"Watch5,11" : @"Apple Watch SE 40mm",
                @"Watch5,12" : @"Apple Watch SE 44mm",
                @"Watch6,1"  : @"Apple Watch Series 6 40mm",
                @"Watch6,2"  : @"Apple Watch Series 6 44mm",
                @"Watch6,3"  : @"Apple Watch Series 6 40mm",
                @"Watch6,4"  : @"Apple Watch Series 6 44mm",
                @"Watch6,6"  : @"Apple Watch Series 7 41mm",
                @"Watch6,7"  : @"Apple Watch Series 7 45mm",
                @"Watch6,8"  : @"Apple Watch Series 7 41mm",
                @"Watch6,9"  : @"Apple Watch Series 7 45mm",
                @"Watch6,10" : @"Apple Watch SE 2 40mm case (GPS)",
                @"Watch6,11" : @"Apple Watch SE 2 44mm case (GPS)",
                @"Watch6,12" : @"Apple Watch SE 2 40mm case (GPS+Cellular)",
                @"Watch6,13" : @"Apple Watch SE 2 44mm case (GPS+Cellular)",
                @"Watch6,14" : @"Apple Watch Series 8 41mm case (GPS)",
                @"Watch6,15" : @"Apple Watch Series 8 45mm case (GPS)",
                @"Watch6,16" : @"Apple Watch Series 8 41mm case (GPS+Cellular)",
                @"Watch6,17" : @"Apple Watch Series 8 45mm case (GPS+Cellular)",
                @"Watch6,18" : @"Apple Watch Ultra",
                @"Watch7,1" : @"Apple Watch Series 9 41mm case (GPS)",
                @"Watch7,2" : @"Apple Watch Series 9 45mm case (GPS)",
                @"Watch7,3" : @"Apple Watch Series 9 41mm case (GPS+Cellular)",
                @"Watch7,4" : @"Apple Watch Series 9 45mm case (GPS+Cellular)",
                @"Watch7,5" : @"Apple Watch Ultra 2",
                @"Watch7,8" : @"Apple Watch Series 10 42mm",
                @"Watch7,10" : @"Apple Watch Series 10 42mm",
                @"Watch7,9" : @"Apple Watch Series 10 46mm",
                @"Watch7,11" : @"Apple Watch Series 10 46mm",
                @"Watch7,12" : @"Apple Watch Ultra 3",
                @"Watch7,13" : @"Apple Watch SE 3 40mm",
                @"Watch7,14" : @"Apple Watch SE 3 44mm",
                @"Watch7,15" : @"Apple Watch SE 3 40mm (GPS+Cellular)",
                @"Watch7,16" : @"Apple Watch SE 3 44mm (GPS+Cellular)",
                @"Watch7,17" : @"Apple Watch Series 11 42mm",
                @"Watch7,18" : @"Apple Watch Series 11 46mm",
                @"Watch7,19" : @"Apple Watch Series 11 42mm (GPS+Cellular)",
                @"Watch7,20" : @"Apple Watch Series 11 46mm (GPS+Cellular)",
                @"Watch8,1" : @"Apple Watch Ultra 4",
                @"Watch8,2" : @"Apple Watch Series 12 42mm (GPS)",
                @"Watch8,3" : @"Apple Watch Series 12 46mm (GPS)",
                @"Watch8,4" : @"Apple Watch Series 12 42mm (GPS+Cellular)",
                @"Watch8,5" : @"Apple Watch Series 12 46mm (GPS+Cellular)",

                @"AudioAccessory1,1" : @"HomePod",
                @"AudioAccessory1,2" : @"HomePod",
                @"AudioAccessory5,1" : @"HomePod mini",
                @"AudioAccessorySingle5,1" : @"HomePod mini",
                @"AudioAccessory6,1" : @"HomePod (2nd generation)",
                @"AudioAccessory11,1" : @"HomePod mini (2nd generation)",

                @"AirPods1,1" : @"AirPods (1st generation)",
                @"AirPods1,2" : @"AirPods (2nd generation)",
                @"AirPods2,1" : @"AirPods (2nd generation)",
                @"AirPods1,3" : @"AirPods (3rd generation)",
                @"Audio2,1"   : @"AirPods (3rd generation)",
                @"AirPods2,2"   : @"AirPods Pro",
                @"AirPodsPro1,1": @"AirPods Pro",
                @"iProd8,1"     : @"AirPods Pro",
                @"AirPodsPro1,2" : @"AirPods Pro (2nd generation)",
                @"AirPodsMax1,1" : @"AirPods Max",
                @"iProd8,6"      : @"AirPods Max",
                @"AirPods1,4" : @"AirPods 4",
                @"AirPods3,2" : @"AirPods 4",
                @"AirPods1,5" : @"AirPods 4 (Active Noise Cancellation)",
                @"AirPods3,3" : @"AirPods 4 (Active Noise Cancellation)",
                @"AirPods3,7" : @"AirPods 5",
                @"AirPods3,8" : @"AirPods 5 (Wireless Charging Case)",
                @"AirPods3,1" : @"AirPods Pro (2nd generation)",
                @"AirPodsPro1,3" : @"AirPods Pro (3rd generation)",
                @"AirPods3,4" : @"AirPods Pro (3rd generation)",
                @"AirPodsMax1,2" : @"AirPods Max 2",
                @"AirPods3,6" : @"AirPods Max 2",

                @"AppleTV1,1"   : @"Apple TV 1",
                @"AppleTV2,1"   : @"Apple TV 2",
                @"AppleTV3,1"   : @"Apple TV 3",
                @"AppleTV3,2"   : @"Apple TV 3",
                @"AppleTV5,3"   : @"Apple TV 4",
                @"AppleTV6,2"   : @"Apple TV 4K",
                @"AppleTV11,1"  : @"Apple TV 4K (2nd generation)",
                @"AppleTV14,1"  : @"Apple TV 4K (3rd generation)",
                @"AppleTV18,1" : @"Apple TV 4K (4th generation)",
                @"RealityDevice14,1" : @"Apple Vision Pro",
                @"RealityDevice17,1" : @"Apple Vision Pro (M5)",
            };
            name = dict[model];
        }
        if (name.length == 0) name = model;
        if ([self vv_isSimulator]) name = [name stringByAppendingString:@" Simulator"];
    });
    return name;
}

static NSInteger _isSimulator = -1;
+ (BOOL)vv_isSimulator {
    if (_isSimulator < 0) {
#if TARGET_OS_SIMULATOR
        _isSimulator = 1;
#else
        // Xcode 27.1 可能出现 TARGET_OS_SIMULATOR 编译期尚未定义的问题，所以这里再做个兜底
        if ([NSProcessInfo processInfo].environment[@"SIMULATOR_UDID"] != nil) {
            _isSimulator = 1;
        } else {
            _isSimulator = 0;
        }
#endif
    }
    return _isSimulator > 0;
}

+ (NSString *)vv_localizedModel {
    if ([[UIDevice currentDevice] respondsToSelector:@selector(localizedModel)]) {
        NSString *localizedModel = [[UIDevice currentDevice] localizedModel];
        return localizedModel;
    } else {
        return nil;
    }
}

+ (NSString *)vv_carrierName {
    CTTelephonyNetworkInfo *info = [[CTTelephonyNetworkInfo alloc] init];
    CTCarrier *carrier = [info subscriberCellularProvider];
    if (@available(iOS 12.1, *)) {
        if (info && [info respondsToSelector:@selector(serviceSubscriberCellularProviders)]) {
            NSDictionary *dic = [info serviceSubscriberCellularProviders];
            if (dic.allKeys.count) {
                carrier = [dic objectForKey:dic.allKeys[0]];
            }
        }
    }
    return carrier.carrierName;
}

+ (CGFloat)vv_statusBarHeight {
    if (@available(iOS 13.0, *)) {
        NSSet *set = [UIApplication sharedApplication].connectedScenes;
        UIWindowScene *windowScene = [set anyObject];
        UIStatusBarManager *statusBarManager = windowScene.statusBarManager;
        CGFloat statusBarHeight = statusBarManager.statusBarFrame.size.height;
        if(@available(iOS 16.0, *)) {
            BOOL needAdjust = (statusBarHeight == 44);
            if(windowScene.windows.firstObject.safeAreaInsets.top == 59 && needAdjust) {
                statusBarHeight = 59;
            }
        }
        return statusBarHeight;
    }
    CGFloat statusBarHeight = [UIApplication sharedApplication].statusBarFrame.size.height;
    CGFloat safeAreaTop = UIApplication.sharedApplication.windows.firstObject.safeAreaInsets.top;
    return MAX(statusBarHeight, safeAreaTop);
}

@end


@implementation NSObject (VinSwitchCase)

- (void)vv_switch:(NSDictionary<id<NSCopying>, VinCaseBlock> *)cases {
    [self vv_switch:cases withDefault:nil];
}

- (void)vv_switch:(NSDictionary<id<NSCopying>, VinCaseBlock> *)cases withDefault:(nullable VinCaseBlock)defaultBlock {
    NSAssert([self conformsToProtocol:@protocol(NSCopying)], @"必须遵守 <NSCopying> 协议");
    if (!cases || ![cases isKindOfClass:NSDictionary.class] || ![self conformsToProtocol:@protocol(NSCopying)]) {
        return;
    }
    VinCaseBlock caseBlock = nil;
    if ([self isKindOfClass:NSNumber.class]) {
        NSString *switchKey = vv_handleLossPrecision(((NSNumber *)self).doubleValue);
        NSNumber *caseKey;
        for (id item in cases.allKeys) {
            if ([item isKindOfClass:NSNumber.class]) {
                NSString *itemKey = vv_handleLossPrecision(((NSNumber *)item).doubleValue);
                if ([switchKey isEqualToString:itemKey]) {
                    caseKey = item;
                    break;
                }
            }
        }
        if (caseKey) {
            caseBlock = cases[caseKey];
        }
    } else {
        caseBlock = cases[(id<NSCopying>)self];
    }
    if (caseBlock) {
        caseBlock();
    } else if (defaultBlock) {
        defaultBlock();
    }
}

/// 处理精度丢失
NSString *vv_handleLossPrecision(double value) {
    NSInteger scale = vv_getDecimalDigits(value);
    scale = scale >= 16 ? 16 : scale;
    double total = pow(10, scale);
    double rounded = round(value * total);
    NSDecimalNumber *totalDeciaml = [NSDecimalNumber vv_decimalNumberWithDouble:total roundingScale:0 roundingMode:NSRoundDown];
    NSDecimalNumber *roundedDeciaml = [NSDecimalNumber vv_decimalNumberWithDouble:rounded roundingScale:0 roundingMode:NSRoundDown];
    NSDecimalNumber *rounded_up = [roundedDeciaml vv_dividing:totalDeciaml];
    NSString *str = [NSString vv_stringRoundDownFromNumber:rounded_up fractionDigits:scale];
    return [NSString vv_deleteSuffixAllZero:str];
}

/// 获取小数位数精度
NSInteger vv_getDecimalDigits(double number) {
    if (number == (long)number) return 0;
    NSInteger i = 0;
    while (true){
        i++;
        double total = number * pow(10, i);
        if (fmod(total,1) == 0) {
            return i;
        }
    }
}

@end

@implementation NSObject (UIKit)

+ (UIWindow *)vv_keyWindow {
    if (@available(iOS 13.0, *)) {
        NSSet<UIScene *> *connectedScenes = [UIApplication sharedApplication].connectedScenes;
        for (UIScene *scene in connectedScenes) {
            if ([scene isKindOfClass:UIWindowScene.class] && scene.activationState == UISceneActivationStateForegroundActive) {
                UIWindowScene *windowScene = (UIWindowScene *)scene;
                for (UIWindow *window in windowScene.windows) {
                    if (window.isKeyWindow) {
                        return window;
                    }
                }
            }
        }
    }
    return [UIApplication sharedApplication].keyWindow;
}

@end
