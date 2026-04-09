# Framework Desktop Local LLM 設定指南

[English version](README.en.md)

本指南不只適用於 Framework Desktop，所有搭載 AMD Ryzen AI Max 系列 APU 的機器都能照著流程走，完成後即可使用 ROCm 與 llama.cpp server 在本機跑 LLM。

## UEFI 設定

- 設定 VRAM 使用動態分配（不固定占用記憶體）
    - Setup -> Advanced -> iGPU Memory Configuration -> `Auto`
    - Setup -> Advanced -> iGPU Memory Size -> `Minimum (0.5GB)`
- 關掉 secure boot，等等會安裝 unsigned kernel
    - Administer Secure Boot -> Enforce Secure Boot -> `Disabled`

## 驅動/runtime 安裝

- Ubuntu 24.04.4 安裝時 grub menu 要選 HWE kernel 不然網卡沒驅動，只能透過 WiFi 連線
- 更新 kernel 與 firmware（版本選擇可參考以下資料）
    - https://www.youtube.com/watch?v=Hdg7zL3pcIs
    - https://www.reddit.com/r/ROCm/comments/1qhm21v/comment/o0kv8an/
- 安裝 mainline kernel (`>=6.18.4`)，推薦 [ubuntu-mainline-kernel.sh](https://github.com/pimlie/ubuntu-mainline-kernel.sh)
    - `sudo ubuntu-mainline-kernel.sh -i v6.19.10`
        - 6.19.11 deb 打包有問題，這時候先裝 6.19.10 不然你會喜提重裝系統乙次
- 安裝 firmware (`>=20260110`)
    - *避開 `20251125` 版本，有嚴重 bug 會影響 ROCm*
    - `sudo apt install zstd -y`
    - `git clone --depth 1 https://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git`
    - `cd linux-firmware`
    - `ls *.bin | xargs -n1 -P16 zstd -19` # 壓縮 firmware binary
    - `tar -c *.zst | sudo tar -C /lib/firmware/amdgpu -x` # 覆蓋掉系統 firmware
    - `sudo update-initramfs -u` # 把 firmware 更新到 /boot 內
    - `sudo apt-mark hold linux-firmware` # 阻止 apt 更新 linux-firmware 又蓋掉我們裝好的 firmware
- 修改 `/etc/default/grub`
    - 設定 `GRUB_CMDLINE_LINUX_DEFAULT="amdgpu.gttsize=126976 ttm.pages_limit=32505856"`
        - 你可能會想用 `sudo -e /etc/default/grub` 來修改
    - `sudo update-grub` # 更新 grub 設定檔，套用上述 cmdline
- `sudo reboot`

## ROCm Driver

- 依照 ROCm [官方文件](https://rocm.docs.amd.com/projects/install-on-linux/en/docs-7.2.1/install/install-methods/package-manager/package-manager-ubuntu.html)說明安裝，連結是 7.2.1 版本，目前正式支援 Ubuntu 24.04
    - 日後如果有更新 ROCm 可以用 `sudo update-alternatives --config rocm` 切換版本
- `sudo usermod -a -G render,video $LOGNAME`
    - 沒把使用者加入群組就會無法使用 GPU，ROCm 安裝說明文件內有寫，加入群組後要重新登入才會生效
    - 不想重新登入可以 `newgrp render` 接 `newgrp video`
- 執行 `rocminfo | grep Name: -C1` 應該會看到像這樣的輸出：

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

## llama.cpp 編譯

- `sudo apt install build-essential libssl-dev cmake`
- `git clone https://github.com/ggml-org/llama.cpp --depth 1`
- `cd llama.cpp`
- 在 llama.cpp 資料夾內執行下面兩個 script 就能完成編譯並啟動 server
    - [fmwk-build.sh](fmwk-build.sh)
    - [fmwk-run-server.sh](fmwk-run-server.sh)
