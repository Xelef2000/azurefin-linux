#!/usr/bin/env python3
"""Fail-closed source checks for the experimental driver; never touches hardware."""
from pathlib import Path
import re
import sys

root = Path(sys.argv[1])
driver = (root / 'drivers/mtd/devices/qcom_scm_storage.c').read_text()
scm = (root / 'drivers/firmware/qcom/qcom_scm.c').read_text()
header = (root / 'include/linux/firmware/qcom/qcom_scm.h').read_text()
helper = scm.split('int qcom_scm_storage_send_cmd(', 1)[1].split(
    'EXPORT_SYMBOL_GPL(qcom_scm_storage_send_cmd)', 1)[0]

assert not re.search(r'QCOM_SCM_STORAGE_(WRITE|ERASE|INIT|DEINIT)\b', header + driver + helper)
assert 'MTD_WRITEABLE' not in driver
assert not re.search(r'\._(?:write|erase|write_oob|panic_write|writev)\s*=', driver)
assert 'host->mtd.type = MTD_ROM;' in driver
assert 'host->mtd.flags = MTD_NO_ERASE;' in driver
assert re.search(r'if \(cmd_id != QCOM_SCM_STORAGE_GET_INFO &&\s*'
                 r'cmd_id != QCOM_SCM_STORAGE_READ\)\s*return -EROFS;', helper)
assert helper.index('return -EROFS;') < helper.index('qcom_tzmem_alloc(')
assert helper.index('return -EROFS;') < helper.index('qcom_scm_call(')
assert 'size > SZ_256K' in helper
assert 'check_mul_overflow(' in driver
assert 'len > mtd->size - from' in driver
assert 'if (!probe_readonly)' in driver
assert 'of_machine_is_compatible("microsoft,romulus13")' in driver
assert 'qcom_scm_storage_init(' not in scm
print('Read-only source invariants passed (not a hardware compatibility test).')
