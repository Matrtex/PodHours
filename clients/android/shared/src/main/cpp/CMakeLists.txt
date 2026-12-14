# PodHours Android 原生 32/64 位 JNI 核心库构建脚本
cmake_minimum_required(VERSION 3.22.1)
project(podhours_native LANGUAGES C)

add_library(podhours_native SHARED podhours_native.c)

target_compile_options(podhours_native PRIVATE -O3 -std=c11 -Wall -Wextra)

# 适配 Android 15/16 设备强制 16KB 内存页对齐要求
target_link_options(podhours_native PRIVATE "-Wl,-z,max-page-size=16384")

find_library(log-lib log)
target_link_libraries(podhours_native ${log-lib})
