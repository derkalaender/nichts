{
  stdenv,
  lib,
  fetchurl,
  cmake,
  davinci-resolve-studio-unwrapped,
}:
let
  # FDK-AAC from the exact commit pinned by dvcp-aac's sources.lock.json.
  fdk-aac = stdenv.mkDerivation {
    pname = "fdk-aac-static";
    version = "2.0.3-unstable-716f439";

    src = fetchurl {
      name = "fdk-aac-716f439.tar.gz";
      url = "https://codeload.github.com/mstorsjo/fdk-aac/tar.gz/716f4394641d53f0d79c9ddac3fa93b03a49f278";
      hash = "sha256-YwSPPDWV8WEwnqlnUx0rmd5xxB7LHxc9ROrM2JyBM8M=";
    };
    sourceRoot = "fdk-aac-716f4394641d53f0d79c9ddac3fa93b03a49f278";

    nativeBuildInputs = [ cmake ];

    cmakeFlags = [
      "-DBUILD_SHARED_LIBS=OFF"
      "-DBUILD_PROGRAMS=OFF"
      "-DCMAKE_POSITION_INDEPENDENT_CODE=ON"
      "-DCMAKE_INSTALL_LIBDIR=lib"
    ];

    # The generated pkg-config file contains a malformed path that trips Nix's
    # fixup check; the plugin links the static archive directly.
    postInstall = ''
      rm -f "$out/lib/pkgconfig/fdk-aac.pc"
    '';
  };

  # Encoder plugin source pinned by dvcp-aac's build.py.
  encoderSrc = fetchurl {
    name = "aac-fdk-encoder-src.tar.gz";
    url = "https://codeload.github.com/hexitnz/Resolve-Linux-Studio-AAC-FDK-Encoder-plugin/tar.gz/232a5e04cb605236541cf0cd08bde3eed9f1f20a";
    hash = "sha256-ajoFWrlnHIBZPdxcltRGCaGwcRaMm29cVO3+LT1Lz+s=";
  };
in
stdenv.mkDerivation {
  pname = "dvcp-aac";
  version = "0.2.0-unstable-2026-10-01";

  src = fetchurl {
    name = "dvcp-aac-src.tar.gz";
    url = "https://codeload.github.com/GloriousEggroll/dvcp-aac/tar.gz/9441c967a64a17791f665092c8f9833973be41dc";
    hash = "sha256-Nhx4GqMs8ceCC87rjEMw8YcvCdEraV5cuRK72K+hN8E=";
  };
  sourceRoot = "dvcp-aac-9441c967a64a17791f665092c8f9833973be41dc";

  nativeBuildInputs = [ cmake ];

  cmakeFlags = [
    "-DRESOLVE_SDK=${davinci-resolve-studio-unwrapped}/Developer/CodecPlugin/Examples/x264_encoder_plugin"
    "-DFDK_ROOT=${fdk-aac}"
  ];

  doCheck = true;

  postBuild = ''
    mkdir -p encoder
    tar -xzf ${encoderSrc} --strip-components=1 -C encoder
    patch -d encoder -p1 < ../packaging/encoder-esds.patch
    mkdir -p aac_fdk_plugin.dvcp.bundle/Contents/Linux-x86-64
    (
      cd encoder/src
      $CXX -std=c++11 -O2 -fPIC -shared \
        -I. -Iinclude -I${fdk-aac}/include \
        plugin.cpp aac_encoder.cpp wrapper/host_api.cpp wrapper/plugin_api.cpp \
        ${fdk-aac}/lib/libfdk-aac.a -Wl,-z,defs -lpthread -lm \
        -o "$PWD/../../aac_fdk_plugin.dvcp.bundle/Contents/Linux-x86-64/aac_fdk_plugin.dvcp"
    )
  '';

  installPhase = ''
    runHook preInstall
    cmake --install . --prefix "$out"
    rm -rf "$out/tools"
    install -Dm755 aac_fdk_plugin.dvcp.bundle/Contents/Linux-x86-64/aac_fdk_plugin.dvcp \
      "$out/aac_fdk_plugin.dvcp.bundle/Contents/Linux-x86-64/aac_fdk_plugin.dvcp"
    runHook postInstall
  '';

  meta = {
    description = "AAC decoder bridge and FDK-AAC encoder plugins for DaVinci Resolve Studio on Linux";
    homepage = "https://github.com/GloriousEggroll/dvcp-aac";
    license = with lib.licenses; [
      gpl2Only
      fraunhofer-fdk
    ];
    platforms = [ "x86_64-linux" ];
  };
}
