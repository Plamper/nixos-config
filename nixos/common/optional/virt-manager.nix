{ config, pkgs, ... }:
{
  config = {
    virtualisation.libvirtd = {
      enable = true;
      qemu = {
        package = pkgs.qemu_kvm;
        swtpm.enable = true;
        vhostUserPackages = [ pkgs.virtiofsd ];
      };
    };
    virtualisation.spiceUSBRedirection.enable = true;
    programs.virt-manager.enable = true;
    users.users."felix".extraGroups = [ "libvirtd" ];

    # virtualisation.virtualbox.host.enable = true;
    # users.extraGroups.vboxusers.members = [ "felix" ];
    # virtualisation.virtualbox.host.enableExtensionPack = true;
  };
}
