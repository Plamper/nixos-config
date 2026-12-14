{
  inputs,
  config,
  pkgs,
  ...
}:
{
  imports = [
    inputs.i915-sriov.nixosModules.default
  ];

  boot.extraModulePackages = [
    pkgs.i915-sriov
    config.boot.kernelPackages.kvmfr
  ];

  boot.kernelModules = [
    "vfio-pci"
    "kvmfr"
  ];

  boot.kernelParams = [
    "intel_iommu=on"
    "iommu=pt"
    "i915.enable_guc=3"
    "i915.max_vfs=7"
    "module_blacklist=xe"
  ];

  boot.extraModprobeConfig = ''
    options kvmfr static_size_mb=128
  '';

  # Provision 1 SR-IOV Virtual Function on the Intel iGPU without binding the host driver to it.
  systemd.services.intel-sriov-vfs = {
    description = "Enable Intel iGPU SR-IOV Virtual Function";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      PF="/sys/bus/pci/devices/0000:00:02.0"
      if [ -f "$PF/sriov_numvfs" ] && [ "$(cat "$PF/sriov_numvfs")" = "0" ]; then
        if [ -f "$PF/sriov_drivers_autoprobe" ]; then
          echo 0 > "$PF/sriov_drivers_autoprobe"
        fi
        echo 1 > "$PF/sriov_numvfs"
      fi
    '';
  };

  environment.systemPackages = [ pkgs.looking-glass-client ];

  services.udev.extraRules = ''
    SUBSYSTEM=="kvmfr", OWNER="felix", GROUP="qemu-libvirtd", MODE="0660"
  '';

  virtualisation.libvirtd.qemu.verbatimConfig = ''
    cgroup_device_acl = [
      "/dev/null", "/dev/full", "/dev/zero",
      "/dev/random", "/dev/urandom",
      "/dev/ptmx", "/dev/kvm",
      "/dev/kvmfr0"
    ]
  '';
}
