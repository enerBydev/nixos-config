{ moduleWithSystem, ... }:
{
  # Wrapper nativo de zsh (#18/#56): nix-wrapper-modules construye
  # packages.<sys>.zsh a partir de esta definición.
  flake.wrappers.zsh = { pkgs, wlib, ... }: {
    # wlib.modules.default aporta el conjunto completo del builder
    # (makeWrapper, constructFiles, symlinkScript, stdenvPhases). Los módulos
    # integrados concretos (zsh/foot) ya importan lo que necesitan, pero se
    # deja explícito: un wrapper propio sin ningún módulo que aporte el
    # builder falla con "builder failed to produce output path" (spike de
    # hello).
    imports = [
      wlib.modules.default
      wlib.wrapperModules.zsh
    ];
    # SPEC-09: el wrapper define su paquete base.
    config.package = pkgs.zsh;
    # El dot-dir del wrapper delega en los dotfiles de Home Manager: hace
    # source de /home/enerby/.zshenv/.zshrc/.zlogin/.zlogout si existen.
    # HM sigue siendo el dueño de ~/.zshrc y de su único compinit.
    config.zdotdir = "/home/enerby";
    # zsh -d: no cargar /etc/zshrc ni /etc/zprofile. Así el historial y los
    # aliases interactivos son solo de Home Manager. /etc/zshenv se lee
    # siempre (zsh no permite saltarlo) y aporta el entorno del sistema.
    config.skipGlobalRC = true;
    # nwm no genera .zprofile y el .zshenv de HM se salta las session
    # variables en shells de login: se hace source explícito del .zprofile.
    config.zshenv.content = ''
      if [[ -o login && -f /home/enerby/.zprofile ]]; then
        source /home/enerby/.zprofile
      fi
    '';
  };

  # Módulo NixOS del wrapper (#18): el sistema y el login shell de enerby
  # usan el zsh envuelto (user.nix hereda programs.zsh.package). No toca Home
  # Manager: es reutilizable en cualquier NixOS. El pin del zsh de HM vive en
  # modules/home, donde HM sí está importado.
  flake.nixosModules.wrapper-zsh = moduleWithSystem (
    { self', ... }: {
      programs.zsh.package = self'.packages.zsh;
    }
  );
}
