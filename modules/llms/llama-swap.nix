# The llama-swap model router, the lact GPU daemon, and the always-on
# embeddings server.
{
  lib,
  pkgs,
  models,
  llama-server,
  llama-server-1-1-1,
  ...
}: {
  # llama-swap must see all processes for its performance metrics.
  systemd.services.llama-swap.serviceConfig = {
    ProcSubset = lib.mkForce "all";
    ProtectProc = lib.mkForce "default";
  };

  # Ensure lact starts before llama-swap to maintain GPU performance info.
  systemd.services."llama-swap".after = ["lact.service"];

  # Grant llama-swap and lact the rights to interact.
  users.users.llama-swap = {
    isSystemUser = true;
    group = "llama-swap";
    extraGroups = ["lact"];
  };

  users.groups.llama-swap = {};
  users.groups.lact = {};

  services.lact = {
    enable = true;
    settings = {
      version = 5;
      daemon = {
        log_level = "info";
        admin_group = "lact";
        disable_clocks_cleanup = false;
      };
      apply_settings_timer = 5;
      current_profile = null;
      auto_switch_profiles = false;
    };
  };

  # NOTE: llama-swap has no top-level sampling settings. The former
  # top_p/repeat_penalty keys here were silently ignored. To enforce
  # sampling params per model, use models.<id>.filters.setParams.
  services.llama-swap = {
    enable = true;
    package = pkgs.unstable.llama-swap;
    port = 8012;
    listenAddress = "0.0.0.0";
    openFirewall = true;
    settings = {
      healthCheckTimeout = 600;
      performance = {
        disabled = false;
        every = "15s";
      };
      models = {
        "fim-coder" = {
          cmd = builtins.concatStringsSep " " [
            "${llama-server} --port $\{PORT}"
            "--model ${models.fim-coder}"
            "--n-gpu-layers 99"
            "--ctx-size 4096"
            "--threads 8"
            "--no-webui"
            "--cache-reuse 256"
          ];
          ttl = 600;
          aliases = ["fim"];
        };
        "gemma4-12b-qat" = {
          cmd = builtins.concatStringsSep " " [
            "${llama-server} --port $\{PORT}"
            "--model ${models.gemma-4-12b}"
            "--n-gpu-layers 99"
            "--flash-attn on"
            "--threads 8"
            "--no-webui"
            "--jinja"
            "--parallel 1"
            "--cache-ram 0"
            "--md ${models.gemma-4-drafter}"
            "--spec-type draft-mtp"
            "--ctx-size 131072"
            "--batch-size 256"
          ];
          ttl = 300;
          aliases = ["gemma"];
        };
        "Qwen4-35B-A3B" = {
          cmd = builtins.concatStringsSep " " [
            "${llama-server-1-1-1} --port $\{PORT}"
            "--model ${models.Qwen4-35B-A3B}/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf"
            "--n-gpu-layers 99"
            "--cpu-moe"
            "--moe-cache-mib 4480"
            "--moe-cache-cpu-share 0"
            "--fit off"
            "--ctx-size 131072"
            "--parallel 1"
            "--flash-attn on"
            "--load-mode none"
            "--cache-type-k f16"
            "--cache-type-v f16"
            "--jinja"
            "--batch-size 2048"
            "--ubatch-size 512"
            "--threads 8"
            "--cache-ram 2048"
            "--spec-type none"
          ];
          ttl = 1800;
          aliases = ["qwen4"];
        };
        # MoE (A2.5B active), shaped after Qwen4. Uses the standard
        # llama-server; switch to llama-server-1-1-1 if it rejects the
        # architecture. moe-cache flags intentionally omitted — tune once
        # the model is in place and its real hash is known.
        "MiniCPM5-15B" = {
          cmd = builtins.concatStringsSep " " [
            "${llama-server} --port $\{PORT}"
            "--model ${models.MiniCPM5-15B}"
            "--n-gpu-layers 99"
            "--cpu-moe"
            "--fit off"
            "--ctx-size 32768"
            "--parallel 1"
            "--flash-attn on"
            "--load-mode none"
            "--cache-type-k f16"
            "--cache-type-v f16"
            "--jinja"
            "--batch-size 2048"
            "--ubatch-size 512"
            "--threads 8"
            "--cache-ram 2048"
            "--spec-type none"
          ];
          ttl = 600;
          aliases = ["minicpm"];
        };
      };
    };
  };

  # A dedicated observer of meaning. Always-on, never-resting.
  systemd.services.llama-embeddings = {
    description = "A dedicated observer of meaning. Always-on, never-resting.";
    after = ["network.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      ExecStart = "${llama-server} --host 127.0.0.1 --port 8013 -m ${models.nomic-embed-text} --embeddings --n-gpu-layers 0 --ctx-size 2048 --threads 4 --batch-size 1024 --ubatch-size 1024 --no-webui";
      Restart = "on-failure";
      RestartSec = 5;
      DynamicUser = true;
    };
  };
}
