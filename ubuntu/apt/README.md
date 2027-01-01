# Resolute testing archive

Use [the APT instructions](https://xelef2000.github.io/azurefin-linux/)
on Romulus13 with the Ubuntu 26.04 ARM64 dracut stack. Install the tracking
package only if you want future test kernels. APT authenticates the download.
The EFI image remains unsigned.

## Maintainer procedure

Build and verify from the repository root with ubuntu/build.sh and
ubuntu/verify.sh. Keep just one matching image and corresponding source
archive in work/ubuntu/dist, with their SHA256SUMS. Increase the Debian version
and kernel release for each publication. Never replace a published version.

Use the dedicated local GnuPG home and full signing fingerprint. Keep the
private key and revocation certificate backed up offline. Never copy this
directory into the checkout or Pages site.

    export GNUPGHOME="$HOME/.local/share/azurefin/signing/apt-testing"
    export APT_SIGNER=DC16D7DA84DA4662F65B7A2C81F8CA0D8C0E4EE6
    bash ubuntu/apt/prepare.sh
    unsquashfs -cat /path/to/ubuntu-arm64/minimal.squashfs var/lib/dpkg/status > work/apt/status
    bash ubuntu/apt/test.sh

Publish a prerelease from ubuntu/resolute-testing tagged ubuntu-VERSION-REVISION.
Attach the image, source tar, SHA256SUMS, SHA256SUMS.asc and public key. Check
the release notes link in index.html before generating each snapshot.
Only the contents of work/apt/current belong on gh-pages. Preserve older
versioned pool files for clients with cached indexes. Check the staged changes
for unintended files, commit and push the Pages branch, then run

    bash ubuntu/apt/test.sh live

The test uses Ubuntu 26.04 APT with the ARM64 package database. It simulates
installation, rejects removals and compares both downloaded packages to the
local builds. Refresh the key before the end of 2028. The suite is for
attended testing and does not receive Ubuntu security updates.
