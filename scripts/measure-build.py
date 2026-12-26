#!/usr/bin/env python3
"""한 줄을 고치고 테스트하거나 빌드하는 시간을 경우마다 3번 재서 중앙값을 출력한다
사용: scripts/measure-build.py <DerivedData 폴더>, 재는 동안 다른 빌드를 돌리지 않는다"""
import json
import pathlib
import re
import shutil
import statistics
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
DERIVED = pathlib.Path(sys.argv[1]).resolve()
DEVICE, OS = "iPhone 17", "27.2"
XCODEBUILD = [
    "xcodebuild", "-workspace", "Danogotchi.xcworkspace", "-destination", f"platform=iOS Simulator,name={DEVICE},OS={OS}",
    "-derivedDataPath", str(DERIVED), "-skipMacroValidation", "-skipPackagePluginValidation", "-parallel-testing-enabled", "NO",
]
# 고칠 줄: 파일, 찾을 글, 바꿀 글({n}은 잴 때마다 달라지는 수)
EDITS = {
    "Domain": ("Danogotchi/Domain/Pet/Pet.swift", "pet.level += 1\n", "pet.level += 1; _ = {n}\n"),
    "Domain 공개 선언": ("Danogotchi/Domain/Pet/PetState.swift", "public static let maxHP", "public static let probe{n} = {n}\n    public static let maxHP"),
    "Data": ("Danogotchi/Data/Repositories/DefaultPetRepository.swift", "request.fetchLimit = 1\n", "request.fetchLimit = 1; _ = {n}\n"),
    "Feature": ("Danogotchi/Feature/Setting/Reducer/SettingFeature.swift", "client.appInfo()\n", "client.appInfo(); _ = {n}\n"),
}
# 고친 줄을 확인하는 테스트: 스킴, 테스트
TESTS = {
    "Domain": ("Domain", "DomainTests/PetTests"),
    "Data": ("Danogotchi-dev", "DanogotchiTests/PetPersistenceTests"),
    "Feature": ("Danogotchi-dev", "DanogotchiTests/SettingFeatureTests"),
}
originals = {}


def boot_simulator():
    """꺼져 있으면 xcodebuild가 테스트할 때마다 켜고 꺼서 10초 넘게 더 걸림"""
    devices = json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"]))["devices"]
    runtime = f"com.apple.CoreSimulator.SimRuntime.iOS-{OS.replace('.', '-')}"
    udid = next(d["udid"] for d in devices[runtime] if d["name"] == DEVICE)
    subprocess.run(["xcrun", "simctl", "bootstatus", udid, "-b"], check=True, stdout=subprocess.DEVNULL)


def edit(name):
    path, old, new = EDITS[name]
    file = ROOT / path
    text = originals.setdefault(file, file.read_text())
    if text.count(old) != 1:
        sys.exit(f"고칠 줄을 찾지 못했습니다: {path}")
    file.write_text(text.replace(old, new.format(n=time.time_ns())))


def run(*args):
    started = time.monotonic()
    result = subprocess.run([*XCODEBUILD, *args], cwd=ROOT, capture_output=True, text=True)
    elapsed = time.monotonic() - started
    if result.returncode:
        sys.exit(f"{' '.join(args)} 실패\n" + "\n".join(line for line in result.stdout.splitlines() if "error:" in line)[:3000])
    # 이름이 틀리면 0개가 돌고 성공으로 끝남
    if "test" in args and not re.search(r"Test run with [1-9]\d* test", result.stdout):
        sys.exit(f"{' '.join(args)}: 테스트가 하나도 돌지 않았습니다")
    return elapsed


def remove_app_products():
    """패키지는 두고 이 프로젝트가 만든 것만 지움"""
    intermediates = DERIVED / "Build/Intermediates.noindex/Danogotchi.build"
    targets = {folder.stem for folder in intermediates.glob("*/*.build")}
    shutil.rmtree(intermediates)
    for product in (DERIVED / "Build/Products").glob("*/*"):
        if product.stem in targets:
            shutil.rmtree(product) if product.is_dir() else product.unlink()


def measure(label, prepare, *args):
    times = []
    for _ in range(3):
        prepare()
        times.append(run(*args))
    print(f"{label}: {statistics.median(times):.1f}초 ({', '.join(f'{t:.1f}' for t in times)})", flush=True)


boot_simulator()
try:
    for name, (scheme, test) in TESTS.items():
        args = ("-scheme", scheme, "test", f"-only-testing:{test}")
        run(*args)
        measure(f"{name} 고치고 테스트", lambda: edit(name), *args)
    build = ("-scheme", "Danogotchi-dev", "build")
    run(*build)
    for name in EDITS:
        measure(f"{name} 고치고 앱 빌드", lambda: edit(name), *build)
    measure("앱만 클린 빌드", remove_app_products, *build)
finally:
    for file, text in originals.items():
        file.write_text(text)
