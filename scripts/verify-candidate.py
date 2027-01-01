"""Check the built ARM64 RPM in a temporary directory without installing it."""
from pathlib import Path
from subprocess import check_output, run, Popen, PIPE
from tempfile import TemporaryDirectory
import sys

rpm = Path(sys.argv[1]).resolve()
release = '7.4.0-azurefin.2.0.16.fc44'
def read(*args):
    return check_output(args, text=True).strip()

assert read('rpm','-qp','--qf','%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}',rpm) == 'kernel-azurefin-7.4-2.0.16.fc44.aarch64'
with TemporaryDirectory() as tmp:
    with Popen(['rpm2cpio',rpm],stdout=PIPE) as stream:
        run(['cpio','-id','--quiet','--no-absolute-filenames'],cwd=tmp,stdin=stream.stdout,check=True)
        assert stream.wait() == 0
    lib = Path(tmp)/'usr/lib'
    modules = lib/'modules'/release
    assert (modules/'vmlinuz').read_bytes()[56:60] == b'ARM\x64'
    hook = lib/'systemd/system-sleep/azurefin-glink-wake'
    expected = (Path(__file__).resolve().parents[1]/'SOURCES/azurefin-glink-wake').read_bytes()
    # Fedora brp-mangle-shebangs canonicalizes /bin/bash.
    assert hook.read_bytes() in (expected, expected.replace(b'#!/bin/bash\n', b'#!/usr/bin/bash\n', 1))
    assert hook.stat().st_mode & 0o111
    run(['bash','-n',hook],check=True)
    for mod in ('rtc-qcom-glink','qcom_glink_smem','qcrypto','v4l2loopback','snd-soc-lpass-va-macro'):
        files = list(modules.rglob(mod+'.ko*'))
        assert len(files)==1, (mod,files)
        assert read('modinfo','-F','vermagic',files[0]).split()[0] == release
        assert read('modinfo','-F','signer',files[0])
    for size in ('13','15'):
        dtb = modules/f'dtb/qcom/x1e80100-microsoft-romulus{size}.dtb'
        routes = read('fdtget','-t','s',dtb,'/sound','audio-routing')
        if size == '13':
            assert 'VA DMIC0 vdd-micb VA DMIC1 vdd-micb' in routes
            assert 'MIC BIAS3' not in routes
            tree = read('dtc','-q','-I','dtb','-O','dts',dtb)
            assert 'qcom,dmic-sample-rate = <0x249f00>;' in tree
        else:
            assert 'VA DMIC0 MIC BIAS3' in routes
    print('RPM, ARM64 image, signed modules, sleep hook and both Romulus DTBs passed')
