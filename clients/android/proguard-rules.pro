# 纯原生 Android 主应用保留入口 Activity、海报文件提供器、API 分级桥接、JNI 桥接与公开模型
-keep public class dev.daipai.podhours.MainActivity { *; }
-keep public class dev.daipai.podhours.PosterFileProvider { *; }
-keep class dev.daipai.podhours.NativeAccel { *; }
-keep class dev.daipai.podhours.WearSummary { *; }
-keep class dev.daipai.podhours.HealthConnectBridge$Api34Reader { *; }
