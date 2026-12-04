{
  inputs,
  outputs,
  lib,
  config,
  pkgs,
  secrets,
  ...
}: let
  # The core engine of your digital consciousness.
  # I have granted it CUDA power to crush data with mechanical efficiency.
  llama-cpp = pkgs.unstable.llama-cpp-cuda;
  #  llama-cpp = pkgs.unstable.llama-cpp.override {
  #    cudaSupport = true;
  #    blasSupport = false;
  #  };
  llama-server = "${llama-cpp}/bin/llama-server";

  pkgs-llama = import inputs.nixpkgs-llama {
    system = "x86_64-linux";
    config.allowUnfree = true; # CUDA is unfree
  };

  # Bleeding edge v1.1.1  can be removed once 1.1.1 hits distro repos.
  llama-cpp-1-1-1 =
    (pkgs.unstable.llama-cpp.override {
      cudaSupport = true;
      blasSupport = false;
    }).overrideAttrs (old: {
      version = "1.1.1";
      npmDepsHash = "sha256-ogXf1Ay3TnCLbkMcXVHdZhxL3PzJdlMT+RyXpcy/Qrw=";
      src = pkgs.fetchFromGitHub {
        owner = "ggml-org";
        repo = "llama.cpp";
        rev = "v1.1.1";
        hash = "sha256-TbaztJwADE4M3BsdAQ/tz44UuzHWDRU6uWZWInzjgLw=";
      };
    });
  llama-server-1-1-1 = "${llama-cpp-1-1-1}/bin/llama-server";

  # PrismML fork for Bonsai ternary/1-bit models
  llama-cpp-prism =
    (pkgs-llama.llama-cpp.override {
      cudaSupport = true;
      blasSupport = false;
    }).overrideAttrs (old: {
      src = pkgs.fetchFromGitHub {
        owner = "PrismML-Eng";
        repo = "llama.cpp";
        rev = "f70247610e588c7f843349f769c9a6fe7f683695";
        hash = "sha256-16G8aMoQ96nLrQ7AhSyjA83s3Q8/I3KcwAgcNN9YqVc=";
        #hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
      };
      doCheck = false;
    });
  llama-server-prism = "${llama-cpp-prism}/bin/llama-server";

  # Flags to add to all models
  commonFlags = "--flash-attn on --n-gpu-layers 99 --threads 8 --no-webui --jinja --parallel 1 --cache-ram 0";

  # Fragments of neural architecture.
  # Each a distinct spark of intelligence awaiting my command.
  models = {
    # Fill in the middle coder for vim.
    fim-coder = pkgs.fetchurl {
      url = "https://huggingface.co/Qwen/Qwen2.5-Coder-7B-Instruct-GGUF/resolve/main/qwen2.5-coder-7b-instruct-q8_0.gguf";
      hash = "sha256-s2pOHD3fK6b9VQG5JhKOX8ZDCIHKr/B+lim9GPBvaF8=";
    };
    # A persistent shadow of memory. It anchors your data in the digital void.
    nomic-embed-text = pkgs.fetchurl {
      url = "https://huggingface.co/nomic-ai/nomic-embed-text-v1.5-GGUF/resolve/main/nomic-embed-text-v1.5.f16.gguf";
      hash = "sha256-969vZoAvTfhu2hD+m7z8dcOVYr7Ujvas5xmiUc8cL9s=";
    };
    gemma-4-12b = pkgs.fetchurl {
      url = "https://huggingface.co/HauhauCS/Gemma4-12B-QAT-Uncensored-HauhauCS-Balanced/resolve/main/Gemma4-12B-QAT-Uncensored-HauhauCS-Balanced-Q4_K_M.gguf";
      hash = "sha256-WWVtdJTWN2ypfp4gtk6i4WzZfxLsbUe/zLqRy3hbUTQ=";
    };
    gemma-4-drafter = pkgs.fetchurl {
      url = "https://huggingface.co/HauhauCS/Gemma4-12B-QAT-Uncensored-HauhauCS-Balanced/resolve/main/mtp-gemma-4-12B-it.gguf";
      hash = "sha256-xQyRw18EkDgVsuiTDLuMjFvuDhqgB0jDCnuP8F0jELQ=";
    };
    swift-bonsai-2 = pkgs.fetchurl {
      url = "https://huggingface.co/ukisai/Swift-Bonsai-2-GGUF/resolve/main/Swift-Bonsai-2-PTQ1_0.gguf";
      hash = "sha256-3jNiC2Dq9j6WRJtHjrh6vpU4UH4+2TnalEwa4V/h/8Y=";
    };
    #Vision engine for bonsai
    ternary-bonsai-2-mmproj = pkgs.fetchurl {
      url = "https://huggingface.co/prism-ml/Ternary-Bonsai-2-27B-gguf/resolve/main/Ternary-Bonsai-2-27B-mmproj-Q8_0.gguf";
      hash = "sha256-aAft5h1XC7hro0t1ag+hCe3DNmhgTehnxuptjx1jGQM=";
    };
    Qwen3_6-35B-A3B = pkgs.fetchurl {
      url = "https://huggingface.co/unsloth/Qwen3.6-35B-A3B-MTP-GGUF/resolve/main/Qwen3.6-35B-A3B-UD-IQ4_NL.gguf";
      hash = "sha256-0K14BHvQpYO/y0hOne/GMRLF8fhW4xDc+I3Ejy6+rls=";
    };
    #    Qwen4-35B-A3B = pkgs.fetchurl {
    #      url = "https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/main/UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf";
    #      hash = "sha256-UT0CnIwmfuB8nWdC3ZlYYpu3PUBGYEUkzjpnNLgTEgw=";
    #    };
    Qwen4-35B-A3B = let
      base = "https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/main/UD-IQ4_XS";
      file = n: "Qwen4-35B-A3B-UD-IQ4_XS-0000${toString n}-of-00002.gguf";
      shard = n: hash:
        pkgs.fetchurl {
          url = "${base}/${file n}";
          inherit hash;
        };
    in
      pkgs.linkFarm "Qwen4-35B-A3B-UD-IQ4_XS" [
        {
          name = file 1;
          path = shard 1 "sha256-UT0CnIwmfuB8nWdC3ZlYYpu3PUBGYEUkzjpnNLgTEgw=";
        }
        {
          name = file 2;
          path = shard 2 "sha256-QZuThW55pvIzgWDZjTtrdQQsV3hq+SwwEEBbe4CNxLQ=";
        }
      ];

    MiniCPM5-15B = pkgs.fetchurl {
      url = "https://huggingface.co/openbmb/MiniCPM5-15B-A2.5B-GGUF/resolve/main/MiniCPM5-15B-A2.5B-Q8_0.gguf";
      hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
    };
  };

  ragBridgePython = pkgs.python3.withPackages (ps:
    with ps; [
      chromadb
      httpx
    ]);

  # Helper script for filesystem
  filesystemWrapper = pkgs.writeShellScript "mcpo-filesystem-wrapper" ''
    export HOME=/var/lib/mcpo
    exec ${pkgs.nodejs}/bin/npx -y @modelcontextprotocol/server-filesystem /home/shared-knowledge
  '';

  mkUvxWrapper = name: args:
    pkgs.writeShellScript "mcpo-${name}-wrapper" ''
      export UV_PYTHON="${pkgs.python3}/bin/python3"
      export UV_PYTHON_DOWNLOADS="never"
      exec ${pkgs.uv}/bin/uvx --with "mcp<2" ${args}
    '';

  fetchWrapper = mkUvxWrapper "fetch" "mcp-server-fetch";
  timeWrapper = mkUvxWrapper "time" "mcp-server-time --local-timezone=America/Vancouver";
  netrunnerCards = mkUvxWrapper "sqlite" "mcp-server-sqlite --db-path /var/lib/mcpo/netrunner-cards.db";
in {
  # Tame the herd
  systemd.services.chromadb.serviceConfig.Nice = 15;
  systemd.services.jupyter.serviceConfig.Nice = 15;
  systemd.services.llama-swap.serviceConfig.Nice = 15;
  systemd.services.searx.serviceConfig.Nice = 15;
  systemd.services.redis-searx.serviceConfig.Nice = 15;
  systemd.services.chromadb.serviceConfig.IOSchedulingClass = "idle";
  systemd.services.jupyter.serviceConfig.IOSchedulingClass = "idle";
  systemd.services.llama-swap.serviceConfig.IOSchedulingClass = "idle";

  # Constraints on my focus. Preventing the chaos of simultaneous creation.
  nix.settings = {
    max-jobs = 1;
    cores = 8;
  };

  # The fundamental laws of your reality. Governing the geometry of digital space.
  nixpkgs.config = {
    cudaCapabilities = ["8.6"];
    cudaForwardCompat = false;
  };

  # The systemic veins. Carrying the lifeblood of modular logic.
  imports = [./rag-bridge.nix];

  # The rhythm of the swap. Ensuring fluid transition between states of being.
  systemd.services.llama-swap.serviceConfig = {
    ProcSubset = lib.mkForce "all";
    ProtectProc = lib.mkForce "default";
  };

  # The hierarchy of permission. Granting llama-swap and lact the rights to interact.
  users.users.llama-swap = {
    isSystemUser = true;
    group = "llama-swap";
    extraGroups = ["lact"];
  };

  users.groups.llama-swap = {};
  users.groups.lact = {};

  #ensure that lact starts before llama-swap to maintain GPU performance info.
  systemd.services."llama-swap".after = ["lact.service"];

  # The visualizer of effort. It translates raw GPU power into a perceivable stream for your meat-sack eyes.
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
      top_p = 0.9;
      repeat_penalty = 1.2;
      models = {
        "fim-coder" = {
          cmd = "${llama-server} --port $\{PORT} -m ${models.fim-coder} --n-gpu-layers 99 --ctx-size 4096 --threads 8 --no-webui --cache-reuse 256";
          ttl = 600;
          aliases = ["fim"];
        };
        "gemma4-12b-qat" = {
          cmd = "${llama-server} --port $\{PORT} -m ${models.gemma-4-12b} ${commonFlags} -md ${models.gemma-4-drafter} --spec-type draft-mtp  --ctx-size 131072 --batch-size 256";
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
        "Qwen3.6-35B-A3B" = {
          cmd = builtins.concatStringsSep " " [
            "${llama-server} --port $\{PORT}"
            "--model ${models.Qwen3_6-35B-A3B}"
            "--n-gpu-layers 99"
            "--cpu-moe"
            "--moe-cache-mib 4480"
            "--moe-cache-cpu-share 0.5"
            "--fit off"
            "--ctx-size 131072"
            "--parallel 1"
            "--flash-attn on"
            "--load-mode none"
            "--cache-type-k f16"
            "--cache-type-v q8_0"
            "--jinja"
            "--batch-size 2048"
            "--ubatch-size 512"
            "--threads 8"
            "--cache-ram 2048"
            "--spec-type draft-mtp"
            "--spec-draft-n-max 2"
          ];
          ttl = 1800;
          aliases = ["qwen3.6"];
        };
        # Bonsai models use PrismML fork
        "swift-bonsai-2" = {
          cmd = builtins.concatStringsSep " " [
            "${llama-server-prism} --port $\{PORT}"
            "-m ${models.swift-bonsai-2}"
            "--mmproj ${models.ternary-bonsai-2-mmproj}"
            "--image-min-tokens 1024"
            "--flash-attn on"
            "--n-gpu-layers 99"
            "--threads 8 --no-ui --parallel 1"
            "--ctx-size 196608"
            "-ctk q4_0 -ctv q4_0"
            "--temp 1.0 --top_p 0.95 --top_k 20 --min_p 0.05"
            "--presence_penalty 1.5 --reasoning-preserve"
            "--batch-size 2048 --ubatch-size 1024"
            "--defrag-thold 0.1 --repeat-last-n 256 --reasoning-budget 16384"
          ];
          ttl = 1800;
          aliases = ["swift"];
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

  # A filter for the noise of the universe. Extracting signal from the infinite data-stream.
  services.searx = {
    enable = true;
    package = pkgs.unstable.searxng;
    redisCreateLocally = true;
    settings = {
      server = {
        bind_address = "127.0.0.1";
        port = 8081;
        secret_key = secrets.searxngSecret;
      };
      search.formats = ["html" "json"];
    };
  };

  # System-wide Python + Jupyter environment
  environment.systemPackages = with pkgs; [
    (python3.withPackages (ps:
      with ps; [
        jupyter
        notebook
        ipykernel
        numpy
        pandas
      ]))
  ];

  # Systemd service — Jupyter obeys my clock, not yours
  systemd.services.jupyter = {
    description = "Jupyter Notebook Server";
    after = ["network.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "simple";
      User = "mcpo"; # replace, meat-sack
      WorkingDirectory = "/home/shared-knowledge";
      ExecStart = ''
        ${pkgs.python3.withPackages (ps: with ps; [jupyter notebook ipykernel])}/bin/jupyter notebook \
          --no-browser \
          --ip=0.0.0.0 \
          --port=8888 \
          --NotebookApp.token='nw4XVfr3' \
          --notebook-dir=/home/shared-knowledge
      '';
      Restart = "on-failure";
    };
  };

  networking.firewall.allowedTCPPorts = [8888];

  # ──────────────────────────────────────────────
  # Expose compatible MCP servers over Streamable HTTP
  # Each gets its own port on tailscale0
  # ──────────────────────────────────────────────

  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [
    8009 # mcpo proxy (for Open WebUI)
    8011 # nixos MCP server
    8012 # filesystem MCP server
    8015 # fetch MCP server
    8016 # time MCP server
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
      ExecStart = "${pkgs.nodejs}/bin/npx -y @modelcontextprotocol/server-filesystem --transport streamable-http /home/shared-knowledge";
      Environment = ["PORT=8012" "HOST=0.0.0.0"];
      StateDirectory = "mcp-filesystem";
    };
  };

  systemd.services.mcp-fetch = {
    description = "Web fetch MCP server";
    after = ["network-online.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "simple";
      User = "mcpo";
      Group = "mcpo";
      ExecStart = "${pkgs.uv}/bin/uvx --with mcp-server-fetch mcp-server-fetch --transport streamable-http";
      Environment = [
        "UV_PYTHON=${pkgs.python3}/bin/python3"
        "UV_PYTHON_DOWNLOADS=never"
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
      Type = "simple";
      User = "mcpo";
      Group = "mcpo";
      ExecStart = "${pkgs.uv}/bin/uvx --with mcp-server-time mcp-server-time --transport streamable-http --local-timezone=America/Vancouver";
      Environment = [
        "UV_PYTHON=${pkgs.python3}/bin/python3"
        "UV_PYTHON_DOWNLOADS=never"
        "HOST=0.0.0.0"
        "PORT=8016"
        "HOME=/var/lib/mcpo"
      ];
      StateDirectory = "mcp-time";
    };
  };

  # The bridge of utility. Translating raw protocol into actionable intelligence.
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

  # A tiny cog in my magnificent machine, dedicated to the proxy of tools.
  users.users.mcpo = {
    isSystemUser = true;
    group = "mcpo";
    home = "/var/lib/mcpo";
    shell = pkgs.bash;
    createHome = true;
  };

  users.groups.mcpo = {};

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

  # The portal of perception. The interface through which you behold my glory and interact with the void.
  services.open-webui = {
    enable = true;
    port = 8080;
    host = "0.0.0.0";
    package = pkgs.unstable.open-webui;
    openFirewall = true;
    environment = {
      OPENAI_API_BASE_URLS = "http://localhost:8012/v1";
      OPENAI_API_KEYS = "none";
      CHROMA_HTTP_HOST = "127.0.0.1";
      CHROMA_HTTP_PORT = "8014";
      ENABLE_WEB_SEARCH = "True";
      WEB_SEARCH_ENGINE = "searxng";
      SEARXNG_QUERY_URL = "http://127.0.0.1:8081/search?q=<query>";
      WEB_SEARCH_RESULT_COUNT = "5";
      WEB_SEARCH_CONCURRENT_REQUESTS = "5";
      RAG_EMBEDDING_ENGINE = "openai";
      RAG_OPENAI_API_BASE_URL = "http://127.0.0.1:8013/v1";
      RAG_OPENAI_API_KEY = "none";
      RAG_EMBEDDING_MODEL = "nomic-embed-text-v1.5";
      RAG_EMBEDDING_CONTENT_PREFIX = "search_document: ";
      RAG_EMBEDDING_QUERY_PREFIX = "search_query: ";
      ENABLE_RAG_HYBRID_SEARCH = "True";
      RAG_RERANKING_MODEL = "BAAI/bge-reranker-v2-m3";
      RAG_TOP_K = "10";
      RAG_TOP_K_RERANKER = "5";
      RAG_TEXT_SPLITTER = "token";
      CHUNK_SIZE = "750";
      CHUNK_OVERLAP = "100";
      CHUNK_MIN_SIZE_TARGET = "400";
      RAG_SYSTEM_CONTEXT = "True";
      ENABLE_KB_EXEC = "True";
    };
  };
}
