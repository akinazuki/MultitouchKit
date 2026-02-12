/*
 *  MultitouchSupport.h
 *  Private framework for accessing raw trackpad touch data
 *
 *  Created by Nathan Vander Wilt on 1/13/10.
 *  Copyright 2010 Calf Trail Software, LLC. All rights reserved.
 */

#ifndef MultitouchSupport_h
#define MultitouchSupport_h

#include <CoreFoundation/CoreFoundation.h>

typedef struct {
    float x;
    float y;
} MTPoint;

typedef struct {
    MTPoint position;
    MTPoint velocity;
} MTVector;

enum {
    MTTouchStateNotTracking = 0,
    MTTouchStateStartInRange = 1,
    MTTouchStateHoverInRange = 2,
    MTTouchStateMakeTouch = 3,
    MTTouchStateTouching = 4,
    MTTouchStateBreakTouch = 5,
    MTTouchStateLingerInRange = 6,
    MTTouchStateOutOfRange = 7
};
typedef uint32_t MTTouchState;

typedef struct {
    int32_t frame;
    double timestamp;
    int32_t pathIndex;
    MTTouchState state;
    int32_t fingerID;
    int32_t handID;
    MTVector normalizedVector;
    float zTotal;
    float pressure;
    float angle;
    float majorAxis;
    float minorAxis;
    MTVector absoluteVector;
    int32_t field14;
    int32_t field15;
    float zDensity;
} MTTouch;

typedef void* MTDeviceRef;

#ifdef __cplusplus
extern "C" {
#endif

CFArrayRef MTDeviceCreateList(void);
void MTDeviceRelease(MTDeviceRef);

OSStatus MTDeviceStart(MTDeviceRef, int);
OSStatus MTDeviceStop(MTDeviceRef);
bool MTDeviceIsRunning(MTDeviceRef);

OSStatus MTDeviceGetFamilyID(MTDeviceRef, int*);

typedef void (*MTContactCallbackFunction)(MTDeviceRef device,
                                         MTTouch touches[], size_t numTouches,
                                         double timestamp, size_t frame,
                                         void* refcon);

void MTRegisterContactFrameCallbackWithRefcon(MTDeviceRef, MTContactCallbackFunction, void* refcon);
void MTUnregisterContactFrameCallback(MTDeviceRef, MTContactCallbackFunction);

#ifdef __cplusplus
}
#endif

#endif /* MultitouchSupport_h */
