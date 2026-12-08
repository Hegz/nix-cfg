# System-wide Python + Jupyter environment and the notebook server.
# NOTE: the notebook token below is hardcoded plaintext by operator
# preference; the server listens on 0.0.0.0:8888 and the firewall allows it.
{pkgs, ...}: let
  jupyterPython = pkgs.python3.withPackages (ps:
    with ps; [
      jupyter
      notebook
      ipykernel
      numpy
      pandas
    ]);
in {
  environment.systemPackages = [jupyterPython];

  # Systemd service — Jupyter obeys my clock, not yours.
  # Token: nw4XVfr3
  systemd.services.jupyter = {
    description = "Jupyter Notebook Server";
    after = ["network.target"];
    wantedBy = ["multi-user.target"];
    serviceConfig = {
      Type = "simple";
      User = "mcpo";
      WorkingDirectory = "/home/shared-knowledge";
      ExecStart = ''
        ${jupyterPython}/bin/jupyter notebook \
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
}
