{ ... }: {
  flake.nixosModules.locale = { ... }: {
    time.timeZone = "America/Matamoros";
    i18n.defaultLocale = "es_MX.UTF-8";
    console.keyMap = "la-latin1";
    # xkb no aplica en COSMIC (Wayland); se conserva para X11/consola. Ver OQ-023.
    services.xserver.xkb = {
      layout = "latam";
      variant = "nodeadkeys";
    };
  };
}
