{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.piavpn;

  # Merge daemon runtime tools into a single store path so PATH stays short.
  # OpenVPN's --up command line has a 256-byte limit (OPTION_PARM_SIZE), and
  # pia-daemon forwards PATH via --path arguments to openvpn-updown.sh; a long
  # multi-entry NixOS PATH gets truncated and breaks OpenVPN startup.
  daemonBin = pkgs.symlinkJoin {
    name = "pia-bin";
    paths = with pkgs; [
      bash
      coreutils
      e2fsprogs
      findutils
      gawk
      gnugrep
      gnused
      iproute2
      iptables
      kmod
      openresolv
      procps
      psmisc
      systemd
      util-linux
    ];
  };
in
{
  options.services.piavpn = {
    enable = lib.mkEnableOption "Private Internet Access VPN client and daemon";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.piavpn;
      defaultText = lib.literalExpression "pkgs.piavpn";
      description = "The Private Internet Access package to use.";
    };

    unmanagedWireguard = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Configure NetworkManager to leave PIA's WireGuard interfaces (wgpia*)
        unmanaged so DNS settings are preserved across network changes.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    boot.kernelModules = [ "wireguard" ];

    environment.systemPackages = [ cfg.package ];

    users.groups = {
      piavpn = { };
      piahnsd = { };
    };

    systemd.tmpfiles.rules = [
      "d /opt/piavpn 0755 root piavpn -"
      "d /opt/piavpn/etc 0755 root piavpn -"
      "d /opt/piavpn/etc/ssl 0755 root piavpn -"
      "L+ /opt/piavpn/etc/ssl/cert.pem - - - - /etc/ssl/certs/ca-certificates.crt"
      "d /opt/piavpn/var 0755 root piavpn -"
      "L+ /opt/piavpn/bin - - - - ${cfg.package}/opt/piavpn/bin"
      "L+ /opt/piavpn/lib - - - - ${cfg.package}/opt/piavpn/lib"
      "L+ /opt/piavpn/plugins - - - - ${cfg.package}/opt/piavpn/plugins"
      "L+ /opt/piavpn/qml - - - - ${cfg.package}/opt/piavpn/qml"
      "L+ /opt/piavpn/share - - - - ${cfg.package}/opt/piavpn/share"
    ];

    systemd.services.piavpn = {
      description = "Private Internet Access daemon";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      environment = {
        PATH = lib.mkForce "${daemonBin}/bin";
        SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";
        SSL_CERT_DIR = "/etc/ssl/certs";
      };

      serviceConfig = {
        ExecStart = "${cfg.package}/bin/pia-daemon";
        Restart = "always";
        # kapps_core invokes /bin/bash directly for iptables/ip route commands
        BindReadOnlyPaths = [
          "${pkgs.bash}/bin/bash:/bin/bash"
        ];
      };
    };

    networking.networkmanager.unmanaged =
      lib.mkIf (cfg.unmanagedWireguard && config.networking.networkmanager.enable)
        [
          "interface-name:wgpia*"
        ];
  };
}
