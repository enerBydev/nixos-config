{ self, ... }:
{
  # Smoke tests de wrappers (#47): cada check ejecuta el binario envuelto,
  # valida sus flags/env y el contrato de rc files, y falla con el nombre
  # del wrapper en el mensaje.
  perSystem =
    { pkgs, self', ... }:
    let
      zsh = self'.packages.zsh;
      foot = self'.packages.foot;

      # Wrapper de prueba sobre el mismo módulo zsh: solo añade un env
      # marcador. Así se valida el mecanismo env del wrapper sin ensuciar
      # el paquete real.
      zshSmoke = self.wrappers.zsh.wrap {
        inherit pkgs;
        env.SDN_SMOKE = "ok";
      };

      # Wrapper de prueba sobre el mismo módulo foot: solo cambia la config
      # generada para comprobar que el --config apunta a ella.
      footSmoke = self.wrappers.foot.wrap {
        inherit pkgs;
        settings.main.term = "foot-smoke";
      };

      # Contrato del host que consume los wrappers (enerbyvm): un solo
      # compinit (el de Home Manager, con dump en $HOME), sin rc global de
      # NixOS y el mismo zsh envuelto en sistema, login shell y HM.
      enerbyvm = self.nixosConfigurations.enerbyvm.config;
      etcZshrc = pkgs.writeText "enerbyvm-etc-zshrc" enerbyvm.environment.etc."zshrc".text;
      hmZshInit = pkgs.writeText "enerbyvm-hm-zsh-init" enerbyvm.home-manager.users.enerby.programs.zsh.initContent;
      hostFootInstalled = builtins.any (
        p: (p.outPath or (toString p)) == foot.outPath
      ) enerbyvm.environment.systemPackages;
    in
    {
      checks.wrapper-zsh = pkgs.runCommand "wrapper-zsh" { } ''
        set -eu
        export HOME=$TMPDIR/home
        mkdir -p "$HOME"

        fail() { echo "wrapper-zsh: $*" >&2; exit 1; }

        # 1) El binario envuelto ejecuta.
        version="$(${zsh}/bin/zsh --version)"
        echo "wrapper-zsh: $version"
        case "$version" in
          "zsh "[0-9]*) ;;
          *) fail "versión inesperada: $version" ;;
        esac

        # 2) Flags: arranque interactivo (-i) con comando (-c).
        #    (No usar $out como variable: el builder la reserva para la salida.)
        cmd_out="$(${zsh}/bin/zsh -ic 'print -r -- WRAPPER_OK')"
        case "$cmd_out" in
          *WRAPPER_OK*) ;;
          *) fail "zsh -ic no ejecutó el comando: $cmd_out" ;;
        esac

        # 3) Env ZDOTDIR: apunta al dot-dir del wrapper dentro del store.
        zdotdir="$(${zsh}/bin/zsh -ic 'print -r -- "$ZDOTDIR"')"
        echo "wrapper-zsh: ZDOTDIR=$zdotdir"
        [ "$zdotdir" = "${zsh.ZDOTDIR}" ] || fail "ZDOTDIR ($zdotdir) != dot-dir del wrapper (${zsh.ZDOTDIR})"
        case "$zdotdir" in
          /nix/store/*) ;;
          *) fail "ZDOTDIR fuera del store: $zdotdir" ;;
        esac

        # 4) Env real: el wrapper de prueba declara SDN_SMOKE=ok y el
        #    proceso lo ve.
        smoke="$(${zshSmoke}/bin/zsh -ic 'print -r -- "''${SDN_SMOKE:-missing}"')"
        [ "$smoke" = "ok" ] || fail "env del wrapper no aplicado: SDN_SMOKE=$smoke"

        # 5) El dot-dir delega en los dotfiles de Home Manager: .zshenv,
        #    .zshrc y (en login) .zprofile.
        grep -q -F 'source "/home/enerby/.zshenv"' "${zsh.ZDOTDIR}/.zshenv" || fail ".zshenv no delega en /home/enerby/.zshenv"
        grep -q -F 'source "/home/enerby/.zshrc"' "${zsh.ZDOTDIR}/.zshrc" || fail ".zshrc no delega en /home/enerby/.zshrc"
        grep -q -F '/home/enerby/.zprofile' "${zsh.ZDOTDIR}/.zshenv" || fail ".zshenv no hace source de /home/enerby/.zprofile en login"

        # 6) Un solo compinit: el dot-dir del wrapper no lo ejecuta, /etc/zshrc
        #    tampoco (y con skipGlobalRC ni se carga) y Home Manager lo
        #    ejecuta exactamente una vez, con dump en $HOME.
        if grep -R -n 'compinit' "${zsh.ZDOTDIR}"; then
          fail "el dot-dir del wrapper define compinit; HM debe ser el único dueño"
        fi
        etc_compinit="$(grep -c 'compinit' ${etcZshrc} || true)"
        [ "$etc_compinit" -eq 0 ] || fail "/etc/zshrc define $etc_compinit compinit; debe ser 0"
        hm_compinit="$(grep -c 'compinit' ${hmZshInit} || true)"
        [ "$hm_compinit" -eq 1 ] || fail "HM initContent define $hm_compinit compinit; debe ser 1"
        grep -q -F 'compinit -d "$HOME/.zcompdump"' ${hmZshInit} || fail 'HM initContent no usa compinit -d "$HOME/.zcompdump" (ZDOTDIR es read-only)'

        # 7) Sin duplicados de historial: el wrapper no define HISTFILE,
        #    HISTSIZE ni SAVEHIST. Con skipGlobalRC /etc/zshrc no se ejecuta,
        #    así que Home Manager es el único dueño en los shells del wrapper.
        if grep -R -n -E '(HISTFILE|HISTSIZE|SAVEHIST)' "${zsh.ZDOTDIR}"; then
          fail "el wrapper define variables de historial; HM debe ser el único dueño"
        fi
        hm_history="$(grep -c -E '(HISTFILE|HISTSIZE|SAVEHIST)' ${hmZshInit} || true)"
        [ "$hm_history" -ge 3 ] || fail "HM initContent no define el historial completo ($hm_history); HM debe ser el único dueño"

        # 8) Cableado del host: sistema, login shell y HM usan el wrapper, y
        #    foot está instalado por su módulo.
        [ "${enerbyvm.programs.zsh.package.outPath}" = "${zsh.outPath}" ] || fail "programs.zsh.package del host no es el wrapper"
        [ "${enerbyvm.users.users.enerby.shell.outPath}" = "${zsh.outPath}" ] || fail "el login shell de enerby no es el wrapper"
        [ "${enerbyvm.home-manager.users.enerby.programs.zsh.package.outPath}" = "${zsh.outPath}" ] || fail "el zsh de Home Manager no es el wrapper"
        ${if hostFootInstalled then "" else ''fail "foot no está en environment.systemPackages del host"''}
        ${
          if self.wrappers.zsh.skipGlobalRC then
            ""
          else
            ''fail "skipGlobalRC debe ser true (zsh -d): /etc/zshrc no debe cargarse"''
        }

        touch $out
      '';

      checks.wrapper-foot = pkgs.runCommand "wrapper-foot" { } ''
        set -eu

        fail() { echo "wrapper-foot: $*" >&2; exit 1; }

        # 1) El binario envuelto ejecuta.
        version="$(${foot}/bin/foot --version)"
        echo "wrapper-foot: $version"
        case "$version" in
          "foot version: "[0-9]*) ;;
          *) fail "versión inesperada: $version" ;;
        esac

        # 2) Flags: el wrapper pasa --config con la config generada y el
        #    fichero existe.
        conf="${foot}/foot.ini"
        [ -f "$conf" ] || fail "falta la config generada: $conf"
        grep -q -- "--config $conf" "${foot}/bin/foot" || fail "el wrapper no pasa --config $conf"

        # 3) La config del wrapper de prueba refleja los settings del módulo.
        smoke_conf="${footSmoke}/foot.ini"
        grep -q '^term=foot-smoke$' "$smoke_conf" || fail "settings del módulo no llegan a foot.ini: $(cat "$smoke_conf")"

        touch $out
      '';
    };
}
