# Netboot modules

This directory contains reusable network-boot capabilities. It does not assign
host identities or choose a deployment's boot protocol; host configuration
selects and configures the modules it needs.

## Guest boot capabilities

- `boot-over-nfs/` configures an NFS-backed `/nix` root through
  `services.nfs-root`.
- `boot-over-nvmf/` configures NVMf and/or iSCSI boot through
  `services.nvmf-root`. Enable each transport explicitly.
- `nvmf/` and `iscsi-root/` provide the underlying NixOS initiator support.
- `netboot-root-common.nix` shares initrd and stage-2 network setup between
  the remote-root modules.

Host-specific values such as interfaces, target names, addresses, and storage
layout belong in the host's NixOS modules, which can compose these capabilities
independently or together.

## Boot server capabilities

- `ipxe-host/` serves iPXE assets and NFS/iSCSI entries when the host config
  enables `services.pharra.ipxe-host`.
- `pixiecore-host/` serves per-MAC kernel/initrd descriptions when the host
  config enables `services.pharra.pixiecore-host`.

These are separate providers. A host configuration chooses either or both and
provides its own guest systems and MAC assignments.

## Shared helpers

- `mkGuestSystem.nix` builds a NixOS system from a host module, a desktop
  variant, and additional modules. It uses the same system assembly as the
  top-level machine configurations and does not infer a boot protocol.
- `boot-artifacts.nix` derives kernel, initrd, `init`, and kernel parameters
  from an evaluated NixOS system so boot servers use consistent artifacts.
