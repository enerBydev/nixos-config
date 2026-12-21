{ inputs, ... }: {
  imports = [ inputs.wrappers.flakeModules.default ];
  config.systems = [ "x86_64-linux" ];
}
