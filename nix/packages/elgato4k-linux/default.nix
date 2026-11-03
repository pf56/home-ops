{
  lib,
  fetchFromGitHub,
  rustPlatform,
  libusb1,
  pkg-config,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "elgato4k-linux";
  version = "0.2.5";

  src = fetchFromGitHub {
    owner = "13bm";
    repo = "elgato4k-linux";
    rev = "f654c66ad4b14eb3537d9469d3f128e8f69caf10";
    hash = "sha256-FBME40JCZ/Vrgu2Wc311mmClkJFKDvkjerhvuuy2tO4=";
  };

  cargoHash = "sha256-tHZKPZqivmlgVonLd0ZItVAufxjuRtS66OAwYTwCv+g=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ libusb1 ];

  meta = {
    description = "USB control utility for Elgato 4K X and 4K S capture cards";
    homepage = "https://github.com/13bm/elgato4k-linux";
    license = lib.licenses.gpl3Plus;
    mainProgram = "elgato4k-linux";
    platforms = lib.platforms.linux;
  };
})
