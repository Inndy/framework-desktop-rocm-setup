# Framework Desktop Local LLM Setup Guide

[繁體中文版](README.md)

While this guide was written for the Framework Desktop, it applies to any machine with an AMD Ryzen AI Max series APU. Follow the steps below to get ROCm and a llama.cpp server running locally.

## UEFI Settings

- Set VRAM to dynamic allocation (no fixed reservation)
    - Setup -> Advanced -> iGPU Memory Configuration -> `Auto`
    - Setup -> Advanced -> iGPU Memory Size -> `Minimum (0.5GB)`
- Disable Secure Boot, as we will be installing an unsigned kernel
    - Administer Secure Boot -> Enforce Secure Boot -> `Disabled`

## Driver / Runtime Installation

- When installing Ubuntu 24.04.4, select the HWE kernel from the GRUB menu, otherwise the NIC won't work (you'd be stuck using Wi-Fi only)
- Update your kernel and firmware (the links below are the background behind these version choices)
    - https://www.youtube.com/watch?v=Hdg7zL3pcIs
    - https://www.reddit.com/r/ROCm/comments/1qhm21v/comment/o0kv8an/
- Install mainline kernel (`>=6.18.4`), recommended tool: [ubuntu-mainline-kernel.sh](https://github.com/pimlie/ubuntu-mainline-kernel.sh)
    - `sudo ubuntu-mainline-kernel.sh -i v6.19.10`
        - The 6.19.11 deb package is broken — install 6.19.10 first or you'll end up reinstalling the OS
- Install firmware (`>=20260110`)
    - *Avoid version `20251125` — it has a critical bug that affects ROCm*
    - `sudo apt install zstd -y`
    - `git clone --depth 1 https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git`
    - `cd linux-firmware`
    - `ls *.bin | xargs -n1 -P16 zstd -19` # Compress firmware binaries to .zst (Ubuntu stores firmware in this format; also saves space)
    - `tar -c *.zst | sudo tar -C /lib/firmware/amdgpu -x` # Overwrite system firmware
    - `sudo update-initramfs -u` # Update firmware in /boot
    - `sudo apt-mark hold linux-firmware` # Prevent apt from overwriting our firmware on updates
- Edit `/etc/default/grub`
    - Set `GRUB_CMDLINE_LINUX_DEFAULT="amdgpu.gttsize=126976 ttm.pages_limit=32505856"`
        - You may want to run `sudo -e /etc/default/grub` to edit the file
    - `sudo update-grub` # Apply the updated kernel cmdline
- `sudo reboot`

## ROCm Driver

- Follow the ROCm [official documentation](https://rocm.docs.amd.com/projects/install-on-linux/en/docs-7.2.1/install/install-methods/package-manager/package-manager-ubuntu.html) to install (link is for version 7.2.1, which officially supports Ubuntu 24.04)
    - To switch ROCm versions in the future, use `sudo update-alternatives --config rocm`
- `sudo usermod -a -G render,video $LOGNAME`
    - Without adding your user to these groups, the GPU will be inaccessible. This is mentioned in the ROCm installation docs — you must log out and back in for group membership to take effect
    - To avoid re-logging in, run `newgrp render` and `newgrp video`
- Run `rocminfo | grep Name: -C1` and you should see output like this:

```
framework@framework-desktop:~$ rocminfo | grep Name: -C1
*******
  Name:                    AMD RYZEN AI MAX+ 395 w/ Radeon 8060S
  Uuid:                    CPU-XX
  Marketing Name:          AMD RYZEN AI MAX+ 395 w/ Radeon 8060S
  Vendor Name:             CPU
  Feature:                 None specified
--
*******
  Name:                    gfx1151
  Uuid:                    GPU-XX
  Marketing Name:          AMD Radeon Graphics
  Vendor Name:             AMD
  Feature:                 KERNEL_DISPATCH
--
    ISA 1
      Name:                    amdgcn-amd-amdhsa--gfx1151
      Machine Models:          HSA_MACHINE_MODEL_LARGE
--
    ISA 2
      Name:                    amdgcn-amd-amdhsa--gfx11-generic
      Machine Models:          HSA_MACHINE_MODEL_LARGE
--
*******
  Name:                    aie2p
  Uuid:                    AIE-XX
  Marketing Name:          RyzenAI-npu5
  Vendor Name:             AMD
  Feature:                 AGENT_DISPATCH
```

## Building llama.cpp

- `sudo apt install build-essential libssl-dev cmake`
- `git clone https://github.com/ggml-org/llama.cpp --depth 1`
- `cd llama.cpp`
- Run the following scripts from inside the llama.cpp directory:
    - [fmwk-build.sh](fmwk-build.sh)
    - [fmwk-run-server.sh](fmwk-run-server.sh)
