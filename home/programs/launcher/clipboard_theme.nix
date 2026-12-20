{ appearance }:
let
  n = appearance.palettes.nord;
  h = appearance.toHex;
in
(import ./mk-theme.nix { inherit appearance; }).mkRofiTheme {
  windowWidth = "42%";
  lines = 12;
  placeholder = "Search clipboard...";
  extraListview = ''
    fixed-height: false;
    scrollbar:    true;
    cycle:        true;
  '';
  extraWidgets = ''
    mainbox {
      children: [ inputbar, message, listview ];
    }

    message {
      background-color: @al;
      border:           0px;
      margin:           0px 12px 4px 12px;
      padding:          4px 10px;
    }

    textbox {
      background-color: inherit;
      text-color:       ${h n.nord4};
      font:             "${appearance.font.name} 10";
      horizontal-align: 0;
    }

    scrollbar {
      handle-width:     4px;
      handle-color:     @se;
      background-color: @al;
      border-radius:    4px;
      margin:           0px 0px 0px 6px;
    }
  '';
}
