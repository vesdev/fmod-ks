# scuffed package definition
{ lib, stdenv, stdenvNoCC, requireFile, libpulseaudio, alsa-lib }:

let
  fmodVersion = "20401";

  # i hate nix
  sdk-hashes = {
    linux = "sha256-QCTWJPNN9D8WPGVIpZUEs4kpzlkchIutE6s24ZNMbug=";
    windows = "sha256-PmEa7H5uTeKs3RHDG/sjKbPXoiigd8Vnx52TVXtcH+w=";
    html5 = "sha256-3rAFdSLL+iZUt5v+1eK9SvFQi5PQaB21JQcTaAHO9oY=";
  };

in
stdenvNoCC.mkDerivation {
  name = "fmod-ks";

  src = lib.fileset.toSource {
    root = ./.;

    fileset = lib.fileset.unions [
      ./src
      ./LICENSE
    ];

  };

  dontBuild = true;

  installPhase = ''
    mkdir -p $out
    cp -r src $out/src
    cp LICENSE $out/LICENSE
  '';

  passthru = {
    kastDeps = [ ];

    inherit fmodVersion;

    sdk = lib.mapAttrs
      (platform: hash: requireFile {
        name = "fmod-sdk-${platform}-${fmodVersion}";
        hashMode = "recursive";
        inherit hash;
        message = "run `get-fmod ${platform}`";
      })
      sdk-hashes;

    runtimeLibs = [
      stdenv.cc.cc.lib
      libpulseaudio
      alsa-lib
    ];

    cflags = { sdk, release ? false }: [
      "-I${sdk}/api/core/inc"
      "-I${sdk}/api/studio/inc"
      "-L${sdk}/api/core/lib/x86_64"
      "-L${sdk}/api/studio/lib/x86_64"
      "-lfmodstudio"
      "-lfmod"
    ] ++ (if release then [
      "-Wl,-rpath,$ORIGIN"
      "-Wl,--dynamic-linker=/lib64/ld-linux-x86-64.so.2"
    ] else [
      "-Wl,-rpath,${sdk}/api/core/lib/x86_64:${sdk}/api/studio/lib/x86_64"
    ]);

    # see: https://fmod.com/docs/2.04/api/platforms-html5.html#using-fmod-with-cc
    webCflags = { sdk, threads ? false, logging ? false }:
      let
        variant = if threads then "pthreads" else "single_threaded";
        name = "fmodstudio"
          + (if threads then "P" else "")
          + (if logging then "L" else "");
      in
      [
        "-I${sdk}/api/core/inc"
        "-I${sdk}/api/studio/inc"
        "${sdk}/api/studio/lib/browser/${variant}/c_cpp/${name}.a"
        "-sWASM=1"
        "-sALLOW_MEMORY_GROWTH=1"
        "-sEXPORTED_RUNTIME_METHODS=ccall,cwrap,setValue,getValue"
      ] ++ lib.optionals threads [
        "-pthread"
        "-sPTHREAD_POOL_SIZE=9"
        "-sAUDIO_WORKLET"
        "-sWASM_WORKERS"
      ];
  };
}
