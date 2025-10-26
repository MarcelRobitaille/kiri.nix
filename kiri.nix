{
  lib,
  stdenv,
  fetchgit,
  python3,
  patch,
  dos2unix,
  imagemagick,
  xdotool,
  perl,
  python3Packages,
  rename,
}:

stdenv.mkDerivation rec {
  pname = "kiri-git";
  version = "1.2.0";

  src = fetchgit {
    url = "https://github.com/leoheck/kiri.git";
    rev = "4a736e021a14440a44a78fd8c63a550f802daa90";
    sha256 = "sha256-r6TYkl0eCcgoISTJkK60RrpohIxna9PhnC+1OnDZa5s=";
    fetchSubmodules = true;
  };

  nativeBuildInputs = [
    python3
    patch
    dos2unix
  ];
  buildInputs = [
    python3
    imagemagick
    xdotool
    perl
    rename
    python3Packages.kicad
    python3Packages.wxpython
    python3Packages.pytz
    python3Packages.dateutil
    python3Packages.six
    python3Packages.pillow
  ];

  unpackPhase = ''
    runHook preUnpack

    # Unpack main repo
    cp -r ${src} kiri

    runHook postUnpack
  '';

  installPhase = ''
    mkdir -p $out/opt/kiri
    cp -r kiri/* $out/opt/kiri

    mkdir -p $out/bin
    for bin in find_kicad5_sch_hier find_kicad6_sch_hier fix_svg_vias git-imgdiff \
      kicad6_sheet_instances kicad_rev kicad_version kicad_version.py \
      kicad_version_cliclick kicad_version_xdotool kiri kiri-file-picker \
      kiri-server plot_kicad_sch plot_kicad_sch_macos plotgitsch_svg_tweaks; do
        ln -s $out/opt/kiri/bin/$bin $out/bin/$bin
    done

    for bin in kicad_svg_tweaks kidiff plot_kicad_pcb; do
      ln -s $out/opt/kiri/submodules/KiCad-Diff/bin/$bin $out/bin/$bin
    done

    runHook postInstall
  '';

  postInstall = ''
    chmod -R u+w $out/opt/kiri/

    pythonVersion=$(echo ${python3Packages.python.version} | sed 's/\.[0-9]*$//')
    runtimePath="$out/bin:${
      lib.makeBinPath [
        imagemagick
        xdotool
        dos2unix
        perl
        rename
        python3
      ]
    }"
    pythonPathKicad="${python3Packages.kicad}/lib/python$pythonVersion/site-packages"
    pythonPathWx="${python3Packages.wxpython}/lib/python$pythonVersion/site-packages"

    for filename in find_kicad5_sch_hier find_kicad6_sch_hier fix_svg_vias git-imgdiff \
      kicad6_sheet_instances kicad_rev kicad_version kicad_version.py \
      kicad_version_cliclick kicad_version_xdotool kiri kiri-file-picker \
      kiri-server plot_kicad_sch plot_kicad_sch_macos plotgitsch_svg_tweaks; do

      filepath="$out/opt/kiri/bin/$filename"
      echo "   Patching: $filepath"

      if head -n1 "$filepath" | grep -qE '^#!.*bash'; then
        sed -i "1a export PATH=$runtimePath:\$PATH" $filepath
      elif head -n1 "$filepath" | grep -qE '^#!.*python'; then
        sed -i "s|^import pcbnew|import sys; sys.path.insert(0, '$pythonPathKicad')\nimport pcbnew|" $filepath
      else
        echo "Could not determine file type of $filepath"
        exit 1
      fi
    done

    for f in $out/opt/kiri/submodules/KiCad-Diff/kidiff/*.py; do
      sed -i "1a import sys; sys.path.insert(0, '$pythonPathKicad'); sys.path.insert(0, '$pythonPathWx')" $f
    done
  '';

  meta = with lib; {
    description = "Kiri is a visual tool designed for reviewing schematics and layouts of KiCad projects that are version-controlled with Git. ";
    homepage = "https://github.com/leoheck/kiri";
    license = licenses.mit;
    maintainers = with maintainers; [ ];
    platforms = platforms.linux;
  };
}
