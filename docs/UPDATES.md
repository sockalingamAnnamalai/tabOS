# Updating tabOS (from a USB stick)

tabOS updates in place from an **update file** on a USB stick. Your apps,
Android, Wi-Fi and files are kept, and the version you were running stays in the
boot menu so you can go back. Nothing is published to a package registry and the
tablet never downloads updates by itself.

## Where updates come from

Every GitHub build of the `main` branch (and a weekly build every Monday, which
brings in Fedora's latest security fixes) produces, once **all its tests pass**:

- `tabos-update-<version>.ociarchive`: the whole system (several GB);
- `tabos-update-<version>.ociarchive.sha256`: its checksum.
- `tabos-update-<version>.sigstore.json`: the signature of that checksum file (the tablet checks the signature, then that the update matches the checksum).

The build signs the file with Sigstore using GitHub's identity for this
repository's build workflow; no signing key is stored anywhere. Signing writes
an entry to Sigstore's public transparency log (repository, workflow, commit and
the file's checksum: information that is already public in the repository).

## Updating

1. On GitHub, open the build (Actions → build-usb-image → the run) and download
   **tabos-update-<version>**.
2. On the Mac, copy it onto an ExFAT USB stick (FAT32 can't hold files over 4 GB):

   ```bash
   bash tools/mac/copy-update.sh ~/Downloads/tabos-update-VERSION.zip /Volumes/STICK
   ```

3. Plug the stick into the tablet and open **Update tabOS** (home screen).
   It shows the running version and the file's version; tap **Update**.
4. When it says the update is installed, tap **Restart now**.

If something is wrong after the update, restart and pick the previous entry in
the boot menu.

## What the update app checks

- The file is copied to the tablet first and only that copy is used, so the
  stick can't swap it afterwards.
- The signature must come from `sockalingamAnnamalai/tabOS`'s
  `.github/workflows/build.yml` on `main` (or a `v*` tag), issued by GitHub
  Actions. Anything else is refused and nothing changes. Checking the signature
  needs an internet connection (cosign fetches Sigstore's current trust roots).
- At least 30% battery (or charging) and enough free space.
- The install itself is `bootc switch --transport oci-archive`; it takes effect
  at the next restart.

The log is `/var/log/sgo-update.log` (also in Tablet diagnostics).

## Fedora versions

Each build uses the newest Fedora Kinoite 45. Moving to a new Fedora version
(46, 47) is a deliberate change in the repository, tested like everything else,
then installed with Update tabOS like any other update. Fedora 45 gets updates
for about a year after its release.

## How it was tested

Every surface build installs tabOS to an empty disk in a virtual machine, starts
that disk alone, installs the build's own signed update file from a second
virtual disk, restarts, and checks the system started the updated version with
the touch shell and firewall running. **It has not yet been run on a real
Surface Go.**
