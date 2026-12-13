{
  overlay =
    final: prev:
    let
      dirContents = builtins.readDir ../pkgs;
      genPackage = name: {
        inherit name;
        value = final.callPackage (../pkgs + "/${name}") { };
      };
      names = builtins.filter (name: dirContents.${name} == "directory") (builtins.attrNames dirContents);
    in
    builtins.listToAttrs (map genPackage names)
    // {
      # Temporary workaround for NixOS/nixpkgs#601724 (fixed by #601729):
      # sway 1.12 fails with libinput 1.32 (-Werror=switch on LIBINPUT_CONFIG_SCROLL_CIRCULAR)
      sway-unwrapped = prev.sway-unwrapped.overrideAttrs (old: {
        mesonFlags = (old.mesonFlags or [ ]) ++ [ "-Dwerror=false" ];
      });
    };
}
