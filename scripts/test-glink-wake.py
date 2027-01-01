"""Exercise the packaged systemd hook with simulated sysfs and /run."""
from pathlib import Path
from tempfile import TemporaryDirectory
from subprocess import run

source = Path(__file__).resolve().parents[1] / 'SOURCES/azurefin-glink-wake'
with TemporaryDirectory() as tmp:
    root = Path(tmp)
    def put(path, data):
        target = root / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        return target

    (root / 'run').mkdir()
    hook = root / 'hook'
    hook.write_text(source.read_text().replace('/sys/', tmp+'/sys/').replace('/run/', tmp+'/run/'))
    def sleep(phase, mode='suspend'):
        run(['bash', str(hook), phase, mode], check=True)

    board = put('sys/firmware/devicetree/base/compatible', b'microsoft,romulus13\0qcom,x1e80100\0')
    power = put('sys/class/power_supply/qcom-battmgr-usb/online', b'1\n')
    alarm = put('sys/class/rtc/rtc1/wakealarm', b'')
    bus = root / 'sys/bus/rpmsg/devices'
    bus.mkdir(parents=True)
    for addr in ['32300000','6800000']:
        edge = 'sys/devices/platform/'+addr+'.remoteproc:glink-edge'
        name = put(edge+'/channel/name', b'PMIC_RTR_ADSP_APPS\n')
        wake = put(edge+'/power/wakeup', b'enabled\n')
        (bus / addr).symlink_to(name.parent)
        if addr == '32300000':
            other = wake
            name.write_text('fastrpcglink-apps-dsp\n')
    for path, value in [(board,b'microsoft,romulus15\0'), (power,b'0\n'),
                        (alarm,b'1798000123\n'), (name,b'PMIC_LOGS_ADSP_APPS\n'),
                        (wake,b'disabled\n')]:
        previous = path.read_bytes()
        path.write_bytes(value)
        expected = wake.read_bytes()
        sleep('pre')
        assert wake.read_bytes() == expected
        sleep('post')
        assert wake.read_bytes() == expected
        path.write_bytes(previous)
    sleep('pre', 'hibernate')
    assert wake.read_text() == 'enabled\n'
    sleep('pre')
    assert wake.read_text() == 'disabled\n'
    assert other.read_text() == 'enabled\n'
    power.write_text('0\n')
    sleep('post')
    assert wake.read_text() == 'enabled\n'
    assert not list((root / 'run').iterdir())
    print('GLINK hook fixture checks passed')
