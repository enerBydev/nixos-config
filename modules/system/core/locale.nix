_: {
  flake.nixosModules.locale = _: {
    time.timeZone = "America/Matamoros";
    i18n.defaultLocale = "es_MX.UTF-8";
    i18n.extraLocaleSettings = {
      LC_TIME = "es_MX.UTF-8";
      LC_MONETARY = "es_MX.UTF-8";
      LC_COLLATE = "es_MX.UTF-8";
    };
    console.keyMap = "la-latin1";
    # COSMIC (Wayland) no lee XKB_DEFAULT_*: usa cosmic-config
    # com.system76.CosmicComp/v1/xkb_config. Se conserva xkb porque X11 y
    # systemd-localed lo usan, y COSMIC lo importa en su primer arranque.
    # Ver OQ-023.
    services.xserver.xkb = {
      layout = "latam";
      variant = "nodeadkeys";
    };
  };
}
