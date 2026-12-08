# V1 profiler integration

Engine pinned at 72dfa52bfd465ca9457f50857ed88aba40151ced (Juniklx/BotWRecomp-Android, v1-profiler).
This branch intentionally preserves the upstream app ID and the original Android rendering and driver features.

## Public CI
The workflow checks the modified open-source translation units with NDK 27 and builds the launcher without any game data. It does not produce or publish a playable APK. The five upstream Android patches are already present at the pinned engine base, so CI does not reapply them.

## Personal build (x86-64 Linux/WSL)
Use the existing setup script, install uv if required, and keep a legally dumped USA v208 U-King.rpx locally, outside the repository:
```sh
git clone --branch v1-profiler --recurse-submodules https://github.com/Juniklx/BotWRecomp-APK.git
cd BotWRecomp-APK
bash scripts/setup_wsl.sh
bash scripts/build_apk.sh /absolute/path/to/U-King.rpx
```
The produced APK is personal. Do not upload the RPX, generated sources, game libraries or playable APK to the public fork or public CI. Android update-in-place requires the same signing certificate as the installed APK; the upstream debug build does not establish that certificate. Back up user data before installing anything.

Set BOTW_PROFILE=1 in the launcher environment and check runtime.log for [V1], [V1-CPU] and [V1-GPU]. Compare profiler off/on at 360p, 720p, 1440p with the same camera, driver and cooling. Source validation is not device validation.
