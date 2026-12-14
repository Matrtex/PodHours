package dev.daipai.podhours;

import android.os.Build;

/** 原生 32/64 位 C11 JNI 加速桥接：优先调用 libpodhours_native.so，不可用时无缝回退纯 Java 实现。 */
public final class NativeAccel {
    private static final boolean LOADED;
    private static final int BIT_WIDTH;

    static {
        boolean ok = false;
        int bits = is64BitRuntimeFallback() ? 64 : 32;
        try {
            System.loadLibrary("podhours_native");
            bits = nativeBitWidth();
            ok = true;
        } catch (Throwable ignored) {
            // 仅在宿主环境未打包对应 ABI .so 时平滑降级至 JVM 实现
        }
        LOADED = ok;
        BIT_WIDTH = bits;
    }

    private NativeAccel() {}

    public static boolean isLoaded() {
        return LOADED;
    }

    public static int bitWidth() {
        return BIT_WIDTH;
    }

    /** 返回供诊断信息与设备校验展示的当前架构描述。 */
    public static String describeAbiSummary() {
        String primary = Build.SUPPORTED_ABIS != null && Build.SUPPORTED_ABIS.length > 0
                ? Build.SUPPORTED_ABIS[0]
                : "unknown";
        return BIT_WIDTH + "-bit (" + primary + (LOADED ? ", JNI native" : ", JVM") + ")";
    }

    public static boolean is64BitDevice() {
        if (Build.SUPPORTED_64_BIT_ABIS != null && Build.SUPPORTED_64_BIT_ABIS.length > 0) {
            return true;
        }
        return BIT_WIDTH == 64;
    }

    /** 利用原生 32/64 位 C 引擎执行字节流 BMH 匹配，失败或越界返回 -1。 */
    static int findBytes(byte[] haystack, int start, int limit, byte[] needle, int[] skipTable) {
        if (!LOADED) return -1;
        return nativeFindBytes(haystack, start, limit, needle, skipTable);
    }

    private static boolean is64BitRuntimeFallback() {
        return Build.SUPPORTED_64_BIT_ABIS != null && Build.SUPPORTED_64_BIT_ABIS.length > 0;
    }

    private static native int nativeBitWidth();

    private static native int nativeFindBytes(
            byte[] haystack, int start, int limit, byte[] needle, int[] skipTable);
}
