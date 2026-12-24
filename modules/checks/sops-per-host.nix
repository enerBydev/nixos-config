_: {
  perSystem = { pkgs, ... }: {
    # Guardia de la separación de secretos por host (#29): cada fichero de
    # modules/system/secrets/hosts/<host>/ debe llevar EXACTAMENTE los
    # recipients de su regla de .sops.yaml, y cada host al menos una clave
    # que no comparta con los demás. Falla el build si alguien mete un host
    # de más en una regla o cifra un fichero con la regla equivocada.
    checks.sops-per-host =
      pkgs.runCommand "sops-per-host"
        {
          nativeBuildInputs = [
            (pkgs.python3.withPackages (ps: [ ps.pyyaml ]))
          ];
        }
        ''
          python3 ${./check_sops_recipients.py} \
            --sops-yaml ${../../.sops.yaml} \
            --secrets-root ${../system/secrets}
          mkdir -p $out
        '';
  };
}
