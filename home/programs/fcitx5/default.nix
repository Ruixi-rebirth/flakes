{
  inputs,
  pkgs,
  appearance,
  ...
}:
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      addons = with pkgs; [
        (fcitx5-rime.override {
          rimeDataPkgs = [
            rime-ice
            rime-zhwiki
            rime-moegirl
          ];
        })
        qt6Packages.fcitx5-chinese-addons
        fcitx5-table-extra
        fcitx5-pinyin-moegirl
        fcitx5-pinyin-zhwiki
      ];
      waylandFrontend = true;
    };
  };
  home.file = {
    ".config/fcitx5/conf/classicui.conf".text = import ./classicui.nix { inherit appearance; };
    ".config/fcitx5/profile".text = import ./profile.nix;
    ".local/share/fcitx5/rime/rime_ice.dict.yaml".source =
      pkgs.runCommand "rime_ice.dict.yaml" { } ''
        substitute "${pkgs.rime-ice}/share/rime-data/rime_ice.dict.yaml" "$out" \
          --replace-fail $'\n...\n' $'\n  - zhwiki\n  - moegirl\n...\n'
      '';
    ".local/share/fcitx5/rime/default.custom.yaml".text = ''
      patch:
        __include: rime_ice_suggestion:/
        schema_list:
          - schema: rime_ice
        "menu/page_size": 7
    '';
    ".local/share/fcitx5/rime/rime_ice.custom.yaml".text = ''
      patch:
        grammar:
          language: wanxiang-lts-zh-hans
          collocation_max_length: 6
          collocation_min_length: 2
          collocation_penalty: -14
          non_collocation_penalty: -6
          weak_collocation_penalty: -100
          rear_penalty: -18
        "translator/contextual_suggestions": false
        "translator/max_homophones": 8
    '';
    ".local/share/fcitx5/rime/wanxiang-lts-zh-hans.gram".source = inputs.wanxiang-grammar.outPath;
    ".local/share/fcitx5/themes/Nord/theme.conf".text = import ./theme.nix { inherit appearance; };
  };
}
