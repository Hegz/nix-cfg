# Aggregator for the LLM/AI stack. Shared bindings (llama-server binaries,
# downloaded model weights) are computed here and injected into submodules.
{
  lib,
  pkgs,
  ...
}: let
  # The core engine of your digital consciousness. CUDA-enabled.
  llama-cpp = pkgs.unstable.llama-cpp-cuda;
  llama-server = "${llama-cpp}/bin/llama-server";

  # Bleeding edge v1.1.1, required by Qwen4-35B-A3B.
  # Can be removed once 1.1.1 hits distro repos.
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

  models = import ./models.nix {inherit pkgs;};

  # Background AI services yield CPU and IO to interactive work.
  idleServices = [
    "chromadb"
    "jupyter"
    "llama-swap"
    "searx"
    "redis-searx"
  ];
in {
  # NOTE: the NixOS module system only passes a module the arguments its
  # function declares, so each wrapper below declares what it needs and
  # forwards the shared bindings from this file's scope via closure.
  imports = [
    ({
      pkgs,
      lib,
      ...
    }:
      (import ./llama-swap.nix) {
        inherit pkgs lib llama-server llama-server-1-1-1 models;
      })
    ({
      pkgs,
      secrets,
      ...
    }:
      (import ./rag-ui.nix) {inherit pkgs secrets;})
    ({pkgs, ...}: (import ./mcp-servers.nix) {inherit pkgs;})
    ({pkgs, ...}: (import ./jupyter.nix) {inherit pkgs;})
  ];

  # Constraints on build focus: serialize builds so compilation does not
  # compete with running models for CPU/IO.
  nix.settings = {
    max-jobs = 1;
    cores = 8;
  };

  # CUDA target for this GPU.
  nixpkgs.config = {
    cudaCapabilities = ["8.6"];
    cudaForwardCompat = false;
  };

  systemd.services = lib.genAttrs idleServices (name: {
    serviceConfig.Nice = 15;
    serviceConfig.IOSchedulingClass = "idle";
  });
}
