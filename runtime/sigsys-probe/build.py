#!/usr/bin/env python3
"""Build libdsh-sigsys-probe.so for the direct-launch SIGSYS diagnostic.

Compiles runtime/sigsys-probe/sigsys_probe.c with the Android NDK clang into
freestanding shared objects for arm64-v8a and x86_64.  The library has no
libc dependency; the rootfs glibc loader loads it via LD_PRELOAD in direct
mode and its constructor installs a SIGSYS handler that logs the trapped
syscall number.  Output: runtime/out-sigsys/jniLibs/<abi>/libdsh-sigsys-probe.so
(+ manifest.json), picked up by app/android/app/build.gradle.kts.
"""

import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent
RUNTIME = HERE.parent
sys.path.insert(0, str(RUNTIME / "lib"))
from rtbuild import Elf  # noqa: E402

NDK_VERSION = "28.2.13676358"
ANDROID_API = 26
ABIS = {
    "arm64-v8a": ("aarch64", 183),
    "x86_64": ("x86_64", 62),
}
RUNNER_COMPILE_FLAGS = [
    "-O2",
    "-fPIE",
    "-fvisibility=hidden",
    "-fno-asynchronous-unwind-tables",
    "-Wall",
    "-Wextra",
    "-Werror",
]
RUNNER_LINK_FLAGS = [
    "-pie",
    "-fuse-ld=lld",
    "-Wl,--build-id=none",
    "-Wl,--as-needed",
    "-Wl,-z,noexecstack",
    "-Wl,-z,relro",
    "-Wl,-z,now",
    "-Wl,-z,max-page-size=16384",
    "-Wl,-soname,libdsh-sigsys-runner.so",
]
COMPILE_FLAGS = [
    "-O2",
    "-fPIC",
    "-fvisibility=hidden",
    "-fno-asynchronous-unwind-tables",
    "-fno-stack-protector",
    "-fno-builtin",
    "-Wall",
    "-Wextra",
    "-Werror",
    "-nostdlib",
]
LINK_FLAGS = [
    "-shared",
    "-fuse-ld=lld",
    "-nostdlib",
    "-Wl,--build-id=none",
    "-Wl,--as-needed",
    "-Wl,-z,noexecstack",
    "-Wl,-z,relro",
    "-Wl,-z,now",
    "-Wl,-z,max-page-size=16384",
    "-Wl,-z,initfirst",
    "-Wl,-soname,libdsh-sigsys-probe.so",
]
HOSTS = {"linux": "linux-x86_64", "darwin": "darwin-x86_64", "win32": "windows-x86_64"}


def toolchain(ndk):
    host = HOSTS.get(sys.platform)
    if host is None or platform.machine().lower() not in ("x86_64", "amd64", "arm64"):
        raise ValueError(f"unsupported build host {sys.platform}/{platform.machine()}")
    ndk = Path(ndk).resolve()
    binary = ndk / "toolchains/llvm/prebuilt" / host / "bin"
    suffix = ".exe" if sys.platform == "win32" else ""
    tools = {name: binary / (name + suffix) for name in ("clang", "llvm-strip")}
    for path in tools.values():
        if not path.is_file():
            raise ValueError("missing NDK tool: " + str(path))
    props = {}
    source_props = ndk / "source.properties"
    if source_props.is_file():
        for line in source_props.read_text(encoding="utf-8").splitlines():
            if "=" in line:
                key, value = line.split("=", 1)
                props[key.strip()] = value.strip()
    return tools, props.get("Pkg.Revision", "unknown")


def audit_artifact(path, abi):
    data = path.read_bytes()
    elf = Elf(data)
    _, machine = ABIS[abi]
    if elf.bits != 64 or elf.type != 3 or elf.machine != machine:
        raise ValueError(f"{abi}: expected a 64-bit shared object for machine {machine}")
    if elf.interp() is not None:
        raise ValueError(f"{abi}: unexpected PT_INTERP in the probe library")
    needed = elf.dyn_strings()["needed"]
    if needed:
        raise ValueError(f"{abi}: the probe must not depend on libc: {needed}")
    loads = [segment for segment in elf.phdrs if segment["type"] == 1]
    if not loads or any(
        segment["align"] < 16384
        or segment["align"] % 16384 != 0
        or (segment["vaddr"] - segment["offset"]) % 16384 != 0
        for segment in loads
    ):
        raise ValueError(f"{abi}: PT_LOAD is not 16 KiB aligned")
    return {
        "abi": abi,
        "path": f"jniLibs/{abi}/libdsh-sigsys-probe.so",
        "sha256": hashlib.sha256(data).hexdigest(),
        "bytes": len(data),
        "needed": needed,
        "minLoadAlign": min(segment["align"] for segment in loads),
    }


def audit_runner(path, abi):
    data = path.read_bytes()
    elf = Elf(data)
    _, machine = ABIS[abi]
    if elf.bits != 64 or elf.type != 3 or elf.machine != machine:
        raise ValueError(f"{abi}: expected a 64-bit PIE (ET_DYN) for machine {machine}")
    if elf.interp() != "/system/bin/linker64":
        raise ValueError(f"{abi}: unexpected PT_INTERP: {elf.interp()!r}")
    needed = elf.dyn_strings()["needed"]
    extra = [lib for lib in needed if lib not in ("libc.so", "libdl.so")]
    if extra:
        raise ValueError(f"{abi}: unexpected DT_NEEDED libraries: {extra}")
    loads = [segment for segment in elf.phdrs if segment["type"] == 1]
    if not loads or any(
        segment["align"] < 16384
        or segment["align"] % 16384 != 0
        or (segment["vaddr"] - segment["offset"]) % 16384 != 0
        for segment in loads
    ):
        raise ValueError(f"{abi}: PT_LOAD is not 16 KiB aligned")
    return {
        "abi": abi,
        "path": f"jniLibs/{abi}/libdsh-sigsys-runner.so",
        "sha256": hashlib.sha256(data).hexdigest(),
        "bytes": len(data),
        "needed": needed,
        "minLoadAlign": min(segment["align"] for segment in loads),
    }


def publish(staged, output):
    previous = output.with_name(output.name + ".previous")
    shutil.rmtree(previous, ignore_errors=True)
    if output.exists():
        os.replace(output, previous)
    try:
        os.replace(staged, output)
    except BaseException:
        if previous.exists() and not output.exists():
            os.replace(previous, output)
        raise
    shutil.rmtree(previous, ignore_errors=True)


def build(runtime, ndk, output=None):
    tools, revision = toolchain(ndk)
    src = runtime / "sigsys-probe" / "sigsys_probe.c"
    runner_src = runtime / "sigsys-probe" / "sigsys_runner.c"
    if not src.is_file() or not runner_src.is_file():
        raise ValueError("missing probe/runner source")
    output = output or (runtime / "out-sigsys")
    work = runtime / ".work"
    work.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="sigsys-probe-", dir=work) as scratch:
        scratch = Path(scratch)
        staged = scratch / "out"
        artifacts = []
        for abi, (arch, _) in ABIS.items():
            target = "--target=" + arch + "-linux-gnu"
            obj = scratch / f"sigsys_probe_{abi}.o"
            subprocess.run(
                [str(tools["clang"]), target, *COMPILE_FLAGS, "-c", str(src), "-o", str(obj)],
                check=True,
            )
            artifact = staged / "jniLibs" / abi / "libdsh-sigsys-probe.so"
            artifact.parent.mkdir(parents=True, exist_ok=True)
            subprocess.run(
                [str(tools["clang"]), target, *LINK_FLAGS, str(obj), "-o", str(artifact)],
                check=True,
            )
            subprocess.run([str(tools["llvm-strip"]), str(artifact)], check=True)
            artifacts.append(audit_artifact(artifact, abi))

            runner_obj = scratch / f"sigsys_runner_{abi}.o"
            runner_target = f"--target={arch}-linux-android{ANDROID_API}"
            subprocess.run(
                [str(tools["clang"]), runner_target, *RUNNER_COMPILE_FLAGS, "-c", str(runner_src), "-o", str(runner_obj)],
                check=True,
            )
            runner_artifact = staged / "jniLibs" / abi / "libdsh-sigsys-runner.so"
            runner_artifact.parent.mkdir(parents=True, exist_ok=True)
            subprocess.run(
                [str(tools["clang"]), runner_target, *RUNNER_LINK_FLAGS, str(runner_obj), "-o", str(runner_artifact)],
                check=True,
            )
            subprocess.run([str(tools["llvm-strip"]), str(runner_artifact)], check=True)
            artifacts.append(audit_runner(runner_artifact, abi))
        manifest = {
            "schema": 1,
            "sourceSha256": hashlib.sha256(src.read_bytes()).hexdigest() + ":" + hashlib.sha256(runner_src.read_bytes()).hexdigest(),
            "androidApi": ANDROID_API,
            "ndkVersion": revision,
            "artifacts": artifacts,
        }
        (staged / "manifest.json").write_text(
            json.dumps(manifest, indent=2, sort_keys=True) + "\n",
            encoding="utf-8",
        )
        publish(staged, output)
    return output


def default_ndk(runtime):
    """ANDROID_NDK_HOME, else <Android SDK>/ndk/<pinned version>."""
    if os.environ.get("ANDROID_NDK_HOME"):
        return os.environ["ANDROID_NDK_HOME"]
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    properties = runtime.parent / "app/android/local.properties"
    if not sdk and properties.is_file():
        for line in properties.read_text(encoding="utf-8").splitlines():
            if line.startswith("sdk.dir="):
                sdk = re.sub(
                    r"(?:\\u[0-9a-fA-F]{4})+|\\([\\: =#!])",
                    lambda escaped: escaped[1] if escaped[1] is not None else
                        bytes.fromhex(escaped[0].replace(r"\u", "")).decode("utf-16-be", "surrogatepass"),
                    line[len("sdk.dir="):],
                )
    if not sdk:
        return None
    pinned = Path(sdk) / "ndk" / NDK_VERSION
    if pinned.is_dir():
        return str(pinned)
    ndk_root = Path(sdk) / "ndk"
    if ndk_root.is_dir():
        versions = sorted((p for p in ndk_root.iterdir() if p.is_dir()), reverse=True)
        if versions:
            return str(versions[0])
    return str(pinned)


def main():
    parser = argparse.ArgumentParser(description="Build libdsh-sigsys-probe.so for the direct-launch SIGSYS diagnostic")
    parser.add_argument("--ndk", default=default_ndk(RUNTIME),
        help=f"Android NDK path (default: ANDROID_NDK_HOME, else SDK ndk/{NDK_VERSION})")
    args = parser.parse_args()
    if not args.ndk:
        parser.error("no NDK: pass --ndk, or set ANDROID_NDK_HOME or ANDROID_HOME")
    try:
        output = build(RUNTIME, args.ndk)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print("sigsys-probe build failed: " + str(error), file=sys.stderr)
        return 1
    print("sigsys-probe: " + str(output))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
