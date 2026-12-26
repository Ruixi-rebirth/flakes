{ pkgs, ... }:
{
  home = {
    packages = with pkgs; [
      binance
    ];
  };
}
