{
  pkgs,
  camoufox-mcp,
  claude-desktop,
  ...
}: let
  orca-slicer-appimage = pkgs.appimageTools.wrapType2 {
    pname = "orca-slicer";
    version = "2.5.0-alpha";
    src = pkgs.fetchurl {
      url = "https://github.com/OrcaSlicer/OrcaSlicer/releases/download/v2.5.0-alpha/OrcaSlicer_Linux_AppImage_Ubuntu2404_V2.5.0-alpha.AppImage";
      hash = "sha256-OGpe84mRpPwyri417kJhvqQ9mDaDrGdaLC4jlasrx7s=";
    };
    extraPkgs = pkgs:
      with pkgs; [
        gst_all_1.gst-libav
        gst_all_1.gst-plugins-bad
        (gst_all_1.gst-plugins-good.override {gtkSupport = true;})
        libsoup_3
        webkitgtk_4_1
      ];
  };
  orca-slicer-mime-types = [
    "application/sla"
    "application/vnd.ms-3mfdocument"
    "application/x-amf"
    "model/3mf"
    "model/stl"
  ];
in {
  home.packages = with pkgs; [
    vlc
    libreoffice-qt-fresh
    godot
    devenv
    orca-slicer-appimage
    glow
    sqlite
    typora
    qbittorrent
    ghidra
    moonlight-qt
    yandex-cloud
    shadps4
    telegram-desktop
    claude-code
    claude-desktop
    camoufox-mcp
    opencode-desktop
  ];

  xdg.desktopEntries.orca-slicer = {
    name = "OrcaSlicer";
    exec = "orca-slicer %F";
    terminal = false;
    categories = ["Graphics" "3DGraphics" "Engineering"];
    mimeType = orca-slicer-mime-types;
  };
}
