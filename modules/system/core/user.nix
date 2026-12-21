{ ... }: {
  flake.nixosModules.user = { pkgs, ... }: {
    users.users.enerby = {
      isNormalUser = true;
      description = "enerby";
      extraGroups = [ "networkmanager" "wheel" ];
      shell = pkgs.zsh;
      openssh.authorizedKeys.keys = [ "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKr0/LVBl8x1U9pR8RsPmzVcWaOrJhVJK+noglEyeJuR enerby@users.noreply.github.com" ];
    };
    programs.zsh.enable = true;
  };
}
