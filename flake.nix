{
  description = "intersperse";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils/main";

    freeze-font-src = {
      url = "github:stephaneyfx/freeze-font";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, flake-utils, freeze-font-src }:
  let
    packagesFor = pkgs:
      let
        packageDef = builtins.fromTOML (builtins.readFile "${freeze-font-src}/freeze-font-cli/Cargo.toml");
        freeze-font = pkgs.rustPlatform.buildRustPackage {
          pname = packageDef.package.name;
          version = packageDef.package.version;
          cargoLock = {
            lockFile = "${freeze-font-src}/Cargo.lock";
            allowBuiltinFetchGit = true;
          };
          src = freeze-font-src;
          buildAndTestSubdir = "freeze-font-cli";
        };
        version = "0.1";
        makeKebab = strings:
          pkgs.lib.concatMapStringsSep "-" pkgs.lib.toLower (pkgs.lib.concatMap (pkgs.lib.splitString " ") strings);
        runFreezeFont = { originPath, originName, family, subfamily, features, originalCopyright }:
          let
            postscriptName = pkgs.lib.concatMapStrings (pkgs.lib.replaceString " " "") [family subfamily];
            kebabName = makeKebab [family subfamily];
          in ''
            ${freeze-font}/bin/freeze-font --path '${originPath}' freeze \
              --exclude-platform macintosh --clean-names \
              ${pkgs.lib.concatMapStringsSep " " (f: "--feature ${f}") features} \
              --copyright '(c) 2026 Stephane Raux, ${originalCopyright}' \
              --family '${family}' --subfamily '${subfamily}' --uid ${kebabName}-${version} \
              --full-name '${family} ${subfamily}' --version ${version} \
              --postscript-name ${postscriptName} \
              --description '${originName} with some opentype features frozen' \
              --out $out/share/fonts/truetype/${kebabName}.ttf
          '';
        installRegular = runFreezeFont {
          originPath = "${pkgs.geist-font}/share/fonts/truetype/Geist[wght].ttf";
          originName = "Geist";
          family = "Intersperse";
          subfamily = "Regular";
          features = ["ss01" "ss04" "ss05" "ss06" "ss08"];
          originalCopyright = "2024 The Geist Project Authors";
        };
        installItalic = runFreezeFont {
          originPath = "${pkgs.geist-font}/share/fonts/truetype/Geist-Italic[wght].ttf";
          originName = "Geist Italic";
          family = "Intersperse";
          subfamily = "Italic";
          features = ["ss01" "ss04" "ss05" "ss06" "ss08"];
          originalCopyright = "2024 The Geist Project Authors";
        };
        installCodeRegular = runFreezeFont {
          originPath = "${pkgs.geist-font}/share/fonts/truetype/GeistMono[wght].ttf";
          originName = "Geist Mono";
          family = "Intersperse Code";
          subfamily = "Regular";
          features = ["ss01" "ss03" "ss04" "ss06" "ss08"];
          originalCopyright = "2024 The Geist Project Authors";
        };
        installCodeItalic = runFreezeFont {
          originPath = "${pkgs.geist-font}/share/fonts/truetype/GeistMono-Italic[wght].ttf";
          originName = "Geist Mono Italic";
          family = "Intersperse Code";
          subfamily = "Italic";
          features = ["ss02" "ss04" "ss05" "ss06" "ss08"];
          originalCopyright = "2024 The Geist Project Authors";
        };
        intersperse = pkgs.stdenv.mkDerivation {
          inherit version;
          pname = "intersperse";
          src = self;
          installPhase = ''
            mkdir -p $out/share/fonts/truetype
            ${installRegular}
            ${installItalic}
            ${installCodeRegular}
            ${installCodeItalic}
          '';
          meta = {
            description = "Intersperse fonts";
            homepage = "https://github.com/stephaneyfx/intersperse";
            license = pkgs.lib.licenses.ofl;
            platforms = pkgs.lib.platforms.all;
          };
        };
      in {
        inherit intersperse;
        default = intersperse;
      };
  in {
    overlays.default = final: prev: packagesFor final;
  } // flake-utils.lib.eachDefaultSystem (system: {
    packages = packagesFor nixpkgs.legacyPackages.${system};
  });
}
