{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  wrapGAppsHook4,
  glib,
  gtk4,
  libadwaita,
  clapper-unwrapped,
  gst_all_1,
  ffmpeg,
  gpu-screen-recorder,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "wow-recorder-linuxwayland";
  version = "1.0.12";

  src = fetchFromGitHub {
    owner = "JohanWes";
    repo = "wow-recorder-linuxwayland";
    tag = "v${finalAttrs.version}";
    hash = "sha256-w89CC0RKwU15Zv4K0oSAE6es/RXGSPvt0idDMgGEH5I=";
  };

  cargoRoot = "native";
  buildAndTestSubdir = "native";
  cargoHash = "sha256-UpOe3/v36cgeIlm6jPgkAFewtXwKBgSXVCsBImpgze8=";

  postPatch = ''
    patchShebangs tests/native/bin
  '';

  # The sandbox filesystem gives consecutively-created test logs identical
  # mtimes, so these rotation-ordering tests cannot identify the newest file.
  checkFlags = [
    "--skip"
    "logwatch::tests::rotation_restores_the_base_layout_until_a_new_header_reseeds"
    "--skip"
    "logwatch::tests::same_file_truncation_and_new_active_file_restart_at_zero"
  ];

  nativeBuildInputs = [
    glib
    pkg-config
    wrapGAppsHook4
  ];

  buildInputs = [
    clapper-unwrapped
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-ugly
    gtk4
    libadwaita
  ];

  postInstall = ''
    install -Dm644 data/io.github.JohanWes.WarcraftRecorder.desktop \
      "$out/share/applications/io.github.JohanWes.WarcraftRecorder.desktop"
    install -Dm644 data/io.github.JohanWes.WarcraftRecorder.metainfo.xml \
      "$out/share/metainfo/io.github.JohanWes.WarcraftRecorder.metainfo.xml"
    install -Dm644 data/icons/io.github.JohanWes.WarcraftRecorder.svg \
      "$out/share/icons/hicolor/scalable/apps/io.github.JohanWes.WarcraftRecorder.svg"
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix PATH : ${
        lib.makeBinPath [
          ffmpeg
          gpu-screen-recorder
        ]
      }
    )
  '';

  meta = {
    description = "Automatically record and review World of Warcraft gameplay";
    homepage = "https://github.com/JohanWes/wow-recorder-linuxwayland";
    changelog = "https://github.com/JohanWes/wow-recorder-linuxwayland/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.gpl3Plus;
    mainProgram = "warcraft-recorder";
    maintainers = [ ];
    platforms = lib.platforms.linux;
  };
})
