{ pkgs, ... }:
{
  home = {
    packages = with pkgs; [
      (binance.override {
        commandLineArgs = "--ozone-platform=x11";
      })
    ];
  };
}
