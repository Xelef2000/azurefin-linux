# Read-only SCM storage experiment

This testing branch investigates whether Linux can read factory provisioning
records through Qualcomm secure firmware on Surface Laptop 7 13-inch. Surface
compatibility is not established. Read-only commands can still expose firmware
bugs or hang a machine; keep a bootable rollback deployment.

## Provenance

Adapted from Junhao Xie's driver in
[strongtz/linux-radxa-qcom](https://github.com/strongtz/linux-radxa-qcom):

- SCM interface: `eb7ece01d4b4acf6ec2815c35e5cdd91bb717c04`
- MTD driver: `214cc900070e7d5e1e1518cdf123b6c4d01c0e6c`

The original was tested on Radxa Dragon Q6A, not this Surface. This version
retains its TrustZone shared-memory allocation and adds endian conversion.

## Safety boundary

- No write or erase implementations, callbacks, or writable MTD flag.
- SCM dispatch accepts only READ (1) and GET_INFO (4). Other command values
  return EROFS before memory allocation or any firmware call.
- No INIT/DEINIT operations or arbitrary storage-device selection.
- Reads are bounded; invalid geometry and overflowing capacities are rejected.
- No storage calls during SCM initialization. The MTD module is module-only,
  restricted to `microsoft,romulus13`, and requires `probe_readonly=1`.
- No write-enable parameter and no automatic Bluetooth configuration changes.
- Serial numbers, addresses and provisioning contents must not enter public logs.

## Validation and test sequence

Focused ARM64 Clang compilation of qcom_scm.o and qcom_scm_storage.o passes
against the pinned ELLX source with Azurefin patches. Full RPM build and actual
hardware compatibility remain to be tested.

Use an isolated COPR build and candidate image, not the normal update channel.
After booting the candidate and checking normal hardware operation:

1. Confirm the module is absent and no SCM storage MTD device exists.
2. Explicitly load `qcom_scm_storage probe_readonly=1`.
3. Check the probe result and MTD flags/geometry without dumping contents.
4. If supported, read only the GPT/DPP metadata and Bluetooth record needed
   for validation. Compare locally with the existing address; do not apply it.
5. Unload only after closing all readers. Retain the normal kernel rollback.

Do not test write/erase rejection against physical storage. Verify those paths
by source checks or mocks. Successful module loading alone does not prove that
the platform probe or storage reads succeeded.
