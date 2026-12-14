# SPDX-License-Identifier: GPL-3.0-or-later

cmake_minimum_required(VERSION 3.22)
project(idroid LANGUAGES CXX ASM)

# Android arm64 only: configure with the NDK toolchain (scripts/build.sh).
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Device-specific beta: Cortex-A725 (Dimensity 8500 Ultra).
# Keep the toolchain's default stack-protector and FORTIFY hardening enabled.
add_compile_options(
    -Wall -Wextra -Wno-unused-parameter
    -fno-exceptions -fno-rtti
    -O3
    -mcpu=cortex-a725
    -flto=thin
    -fomit-frame-pointer
    -ffunction-sections
    -fdata-sections
)

add_link_options(
    -O3
    -flto=thin
    -Wl,--gc-sections
)

add_executable(ikernel
  kernel/main.cpp
  kernel/log.cpp
  kernel/darwin.cpp
  kernel/vm.cpp
  kernel/loader.cpp
  kernel/commpage.cpp
  kernel/counter.cpp
  kernel/path.cpp
  kernel/identity.cpp
  kernel/signals.cpp
  kernel/isa_compat.cpp
  kernel/entry.S
  kernel/trap.cpp
  kernel/bsd.cpp
  kernel/bsd_aio.cpp
  kernel/bsd_lock.cpp
  kernel/bsd_fd.cpp
  kernel/bsd_sysctl.cpp
  kernel/bsd_proc.cpp
  kernel/bsd_fs.cpp
  kernel/bsd_net.cpp
  kernel/bsd_if.cpp
  kernel/bsd_misc.cpp
  kernel/fileport.cpp
  kernel/codesign.cpp
  kernel/mach.cpp
  kernel/mig.cpp
  kernel/ipc.cpp
  kernel/iosurface.cpp
  kernel/gpu.cpp
  kernel/shm.cpp
  kernel/proc.cpp
  kernel/memobj.cpp
  kernel/iokit.cpp
  kernel/battery.cpp
  kernel/torch.cpp
  kernel/wifi.cpp
  kernel/hostlink.cpp
  kernel/threads.cpp
  kernel/kevent.cpp
)
target_include_directories(ikernel PRIVATE kernel)
target_link_options(ikernel PRIVATE -static)
