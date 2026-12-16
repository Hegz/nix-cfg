# The MCP server zoo: standalone streamable-HTTP MCP services, the mcpo
# proxy that exposes stdio MCP servers to Open WebUI, and the mcpo user.
{pkgs, ...}: let
  # Wrapper for uvx-launched MCP servers. Doubles as the mcpo `command`
  # (stdio, no extra args) and as systemd ExecStart (extra args appended).
  mkUvxWrapper = name: args:
    pkgs.writeShellScript "mcpo-${name}-wrapper" ''
      export UV_PYTHON="${pkgs.python3}/bin/python3"
      export UV_PYTHON_DOWNLOADS="never"
      exec ${pkgs.uv}/bin/uvx --with "mcp<2" ${args} "$@"
    '';

  fetchWrapper = mkUvxWrapper "fetch" "mcp-server-fetch";
  timeWrapper = mkUvxWrapper "time" "mcp-server-time --local-timezone=America/Vancouver";
  netrunnerCards = mkUvxWrapper "sqlite" "mcp-server-sqlite --db-path /var/lib/mcpo/netrunner-cards.db";
in {
  # MCP ports on tailscale0
  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [
    8009 # mcpo proxy (for Open WebUI)
    8011 # nixos MCP server
    8015 # fetch MCP server
    8016 # time MCP server
    8017 # filesystem MCP server (8012 belongs to llama-swap)
  ];

  systemd.services.mcp-nixos = {
    description = "NixOS package query MCP server";
    after = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      ExecStart = "${pkgs.mcp-nixos}/bin/mcp-nixos";
      Environment = [
        "MCP_NIXOS_TRANSPORT=http"
        "MCP_NIXOS_HOST=0.0.0.0"
        "MCP_NIXOS_PORT=8011"
      ];
    };
  };

  systemd.services.mcp-filesystem = {
    description = "Filesystem MCP server";
    after = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "simple";
      User = "mcpo";
      Group = "mcpo";
      ExecStart = "${pkgs.mcp-server-filesystem}/bin/mcp-server-filesystem --transport streamable-http /home/shared-knowledge";
      Environment = [
        "PORT=8017"
        "HOST=0.0.0.0"
      ];
      StateDirectory = "mcp-filesystem";
    };
  };

  systemd.services.mcp-fetch = {
    description = "Web fetch MCP server";
    after = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      ExecStart = "${fetchWrapper} --transport streamable-http";
      Environment = [
        "HOST=0.0.0.0"
        "PORT=8015"
        "HOME=/var/lib/mcpo"
      ];
      StateDirectory = "mcp-fetch";
    };
  };

  systemd.services.mcp-time = {
    description = "Time MCP server";
    after = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      User = "mcpo";
      Group = "mcpo";
      ExecStart = "${timeWrapper} --transport streamable-http";
      Environment = [
        "HOST=0.0.0.0"
        "PORT=8016"
        "HOME=/var/lib/mcpo"
      ];
      StateDirectory = "mcp-time";
    };
  };

  # Stdio MCP servers exposed through mcpo.
  environment.etc."mcpo/config.json".text = builtins.toJSON {
    mcpServers = {
      "owui-rag" = {
        command = "/var/lib/mcpo/owui-rag-wrapper";
        args = [];
      };
      nixos = {
        command = "${pkgs.mcp-nixos}/bin/mcp-nixos";
        args = [];
      };
      filesystem = {
        command = "${pkgs.mcp-server-filesystem}/bin/mcp-server-filesystem";
        args = ["/home/shared-knowledge"];
      };
      "fetch" = {
        command = "${fetchWrapper}";
        args = [];
      };
      "time" = {
        command = "${timeWrapper}";
        args = [];
      };
      "netrunner-cards" = {
        command = "${netrunnerCards}";
        args = [];
      };
    };
  };

  users.users.mcpo = {
    isSystemUser = true;
    group = "mcpo";
    home = "/var/lib/mcpo";
    shell = pkgs.bash;
    createHome = true;
  };

  users.groups.mcpo = {};

  # The proxy of operation: converts stdio MCP servers into OpenAPI/HTTP.
  systemd.services.mcpo = {
    description = "The proxy of operation. Converting raw commands into the OpenAPI language of my domain.";
    after = ["network-online.target"];
    wants = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    environment = {
      HOME = "/var/lib/mcpo";
      UV_PYTHON = "${pkgs.python3}/bin/python3";
      UV_PYTHON_PREFERENCE = "only-system";
    };
    serviceConfig = {
      ExecStart = "${pkgs.uv}/bin/uvx --with \"mcp<2\" mcpo --host 0.0.0.0 --port 8009 --config /etc/mcpo/config.json";
      User = "mcpo";
      Group = "mcpo";
      StateDirectory = "mcpo";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
