# Downloaded model weights, pinned by hash. Consumed by llama-swap.nix.
{pkgs}: {
  # Fill in the middle coder for vim.
  fim-coder = pkgs.fetchurl {
    url = "https://huggingface.co/Qwen/Qwen2.5-Coder-7B-Instruct-GGUF/resolve/main/qwen2.5-coder-7b-instruct-q8_0.gguf";
    hash = "sha256-s2pOHD3fK6b9VQG5JhKOX8ZDCIHKr/B+lim9GPBvaF8=";
  };
  # A persistent shadow of memory. Anchors data in the digital void.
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

  # PLACEHOLDER HASH — replace with the real sha256 before building.
  MiniCPM5-15B = pkgs.fetchurl {
    url = "https://huggingface.co/openbmb/MiniCPM5-15B-A2.5B-GGUF/resolve/main/MiniCPM5-15B-A2.5B-Q8_0.gguf";
    hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  };
}
