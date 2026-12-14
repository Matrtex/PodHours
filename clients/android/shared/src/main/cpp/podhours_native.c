// PodHours Android 原生 32 位与 64 位 C11 JNI 加速核心（流式 Boyer-Moore-Horspool 与字长探测）。
#include <jni.h>
#include <stdint.h>

JNIEXPORT jint JNICALL
Java_dev_daipai_podhours_NativeAccel_nativeBitWidth(JNIEnv* env, jclass clazz) {
    (void)env;
    (void)clazz;
#if defined(__aarch64__) || defined(__x86_64__) || defined(__LP64__)
    return 64;
#else
    return 32;
#endif
}

JNIEXPORT jint JNICALL
Java_dev_daipai_podhours_NativeAccel_nativeFindBytes(
    JNIEnv* env,
    jclass clazz,
    jbyteArray haystackArray,
    jint startIndex,
    jint limitIndex,
    jbyteArray needleArray,
    jintArray skipArray
) {
    (void)clazz;
    if (!haystackArray || !needleArray || !skipArray || startIndex < 0) {
        return -1;
    }

    jsize hLen = (*env)->GetArrayLength(env, haystackArray);
    jsize nLen = (*env)->GetArrayLength(env, needleArray);
    jsize sLen = (*env)->GetArrayLength(env, skipArray);
    if (nLen <= 0 || sLen < 256 || limitIndex >= hLen || startIndex > limitIndex) {
        return -1;
    }
    if (limitIndex + nLen > hLen) {
        limitIndex = hLen - nLen;
    }

    jbyte* hPtr = (*env)->GetPrimitiveArrayCritical(env, haystackArray, NULL);
    if (!hPtr) {
        return -1;
    }
    jbyte* nPtr = (*env)->GetPrimitiveArrayCritical(env, needleArray, NULL);
    if (!nPtr) {
        (*env)->ReleasePrimitiveArrayCritical(env, haystackArray, hPtr, JNI_ABORT);
        return -1;
    }
    jint* sPtr = (*env)->GetPrimitiveArrayCritical(env, skipArray, NULL);
    if (!sPtr) {
        (*env)->ReleasePrimitiveArrayCritical(env, needleArray, nPtr, JNI_ABORT);
        (*env)->ReleasePrimitiveArrayCritical(env, haystackArray, hPtr, JNI_ABORT);
        return -1;
    }

    const uint8_t* buf = (const uint8_t*)hPtr;
    const uint8_t* pat = (const uint8_t*)nPtr;
    const jint lastIdx = nLen - 1;
    jint pos = startIndex;
    jint found = -1;

    while (pos <= limitIndex) {
        jint j = lastIdx;
        while (j >= 0 && buf[pos + j] == pat[j]) {
            j--;
        }
        if (j < 0) {
            found = pos;
            break;
        }
        jint step = sPtr[buf[pos + lastIdx]];
        pos += step > 0 ? step : 1;
    }

    (*env)->ReleasePrimitiveArrayCritical(env, skipArray, sPtr, JNI_ABORT);
    (*env)->ReleasePrimitiveArrayCritical(env, needleArray, nPtr, JNI_ABORT);
    (*env)->ReleasePrimitiveArrayCritical(env, haystackArray, hPtr, JNI_ABORT);
    return found;
}
