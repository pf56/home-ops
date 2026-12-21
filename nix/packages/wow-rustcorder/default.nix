{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  python3,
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
  pname = "wow-rustcorder";
  version = "1.0.25";

  src = fetchFromGitHub {
    owner = "JohanWes";
    repo = "wow-rustcorder";
    tag = "v${finalAttrs.version}";
    hash = "sha256-BWnPfIBq4YlnUhcPvqnq4PFEOWtK6otsCfCXThxczHc=";
  };

  cargoRoot = "native";
  buildAndTestSubdir = "native";
  cargoHash = "sha256-MD7f6SBnhwgveTROyA3YATSWROfbRQmQNWPG0MZrTY0=";

  postPatch = ''
    patchShebangs --build tests/native/bin

    # Rapid file creation can leave the directory mtime unchanged. Make the
    # fallback scan due before these tests poll for newly created logs.
    for write in \
      'fs::write(directory.join("WoWCombatLog-1.txt"), EVENT).unwrap();' \
      'fs::write(&second, EVENT).unwrap();' \
      'fs::write(&second, LEGACY_DAMAGE).unwrap();' \
      'fs::write(&third, format!("{V22_HEADER}{V22_DAMAGE}")).unwrap();'
    do
      substituteInPlace native/src/logwatch.rs \
        --replace-fail "$write" "$write tailer.next_scan = std::time::Instant::now();"
    done
  '';

  # Interpreter for tests/native/bin/fake-gsr.py.
  nativeCheckInputs = [ python3 ];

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
    install -Dm644 data/io.github.JohanWes.WarcraftRustcorder.desktop \
      "$out/share/applications/io.github.JohanWes.WarcraftRustcorder.desktop"
    install -Dm644 data/io.github.JohanWes.WarcraftRustcorder.metainfo.xml \
      "$out/share/metainfo/io.github.JohanWes.WarcraftRustcorder.metainfo.xml"
    install -Dm644 data/icons/io.github.JohanWes.WarcraftRustcorder.svg \
      "$out/share/icons/hicolor/scalable/apps/io.github.JohanWes.WarcraftRustcorder.svg"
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
    homepage = "https://github.com/JohanWes/wow-rustcorder";
    changelog = "https://github.com/JohanWes/wow-rustcorder/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.gpl3Plus;
    mainProgram = "warcraft-rustcorder";
    maintainers = [ ];
    platforms = lib.platforms.linux;
  };
})
