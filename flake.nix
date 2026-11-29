{
  # Sophia is a Rust workspace plus experiments that measure other languages' tools (Julia,
  # Metamath, Lean). This flake builds no package; it sets up the tools, in shells:
  #
  #   nix develop              Rust (cargo, clippy, rustfmt, rust-analyzer), sqlite3 (dbstat),
  #                            zstd, metamath, Julia 1.13 (`julia`, the conformance ground truth)
  #                            and Julia 1.12 (`julia112`, the AD experiment), git, jq, Python
  #   nix develop .#lean       + elan: Lean toolchains are fetched per project by elan
  #   nix develop .#wasm       + the wasm tests of sophia-interface, as CI's `wasm` job:
  #                            wasm-bindgen-test-runner (at Cargo.lock's wasm-bindgen
  #                            version), Node 22 and clang for SQLite's C; nixpkgs' rustc
  #                            already has the wasm32-unknown-unknown target. Run with
  #                            cargo test -p sophia-interface --no-default-features --features sqlite \
  #                              --target wasm32-unknown-unknown --test wasm_read --test wasm_deep
  #
  # Every shell also offers Graphicle (`graphicle`, `graphicle-graph`), the code-graph and
  # memory server for coding agents, from its prebuilt release, but only where the system has
  # no `graphicle` of its own (Homebrew, install.sh): that one is then used, as before.
  # `nix run .#graphicle -- ...` runs this one directly.
  #
  # Scripts (on the PATH in every shell, also `nix run .#<name>`):
  #
  #   sophia-corpora           clone the real-code corpora (set.mm) into $SOPHIA_CORPORA
  #   sophia-mathlib           clone Mathlib, fetch its build cache, build lean4export
  #                            (several GB; needs the .#lean shell's elan)
  #
  # Large data stays outside the repository, in $SOPHIA_CORPORA (default
  # ~/.cache/sophia-corpora), as before.
  description = "Sophia: a content-addressed store for code in every language";

  # The same revision as LenticulumLM's flake, so its Julia 1.12 is shared, not rebuilt.
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/55bfb4d7437bd4e09ab7cba58a43bd68eb310044";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      scripts = pkgs: {
        sophia-corpora = pkgs.writeShellApplication {
          name = "sophia-corpora";
          runtimeInputs = [ pkgs.git ];
          text = ''
            dir="''${SOPHIA_CORPORA:-$HOME/.cache/sophia-corpora}"
            mkdir -p "$dir"
            if [ ! -d "$dir/set.mm/.git" ]; then
              git clone --depth 1 https://github.com/metamath/set.mm "$dir/set.mm"
            else
              echo "set.mm already at $dir/set.mm ($(git -C "$dir/set.mm" rev-parse --short HEAD))"
            fi
          '';
        };

        # Mathlib for B-16 rung 5 (vault/Languages/Lean/Lean Overview.md): the source, its
        # prebuilt .olean cache (`lake exe cache get`), and lean4export at Mathlib's toolchain.
        # Exporting kernel terms is a separate, explicit step (see the message at the end).
        sophia-mathlib = pkgs.writeShellApplication {
          name = "sophia-mathlib";
          runtimeInputs = [ pkgs.git pkgs.curl pkgs.gnutar pkgs.gzip pkgs.zstd ];
          text = ''
            command -v lake >/dev/null || { echo "run this in 'nix develop .#lean' (needs elan)" >&2; exit 1; }
            dir="''${SOPHIA_CORPORA:-$HOME/.cache/sophia-corpora}"
            mkdir -p "$dir"
            if [ ! -d "$dir/mathlib4/.git" ]; then
              git clone --depth 1 https://github.com/leanprover-community/mathlib4 "$dir/mathlib4"
            fi
            (cd "$dir/mathlib4" && lake exe cache get)
            toolchain="$(cat "$dir/mathlib4/lean-toolchain")"
            if [ ! -d "$dir/lean4export/.git" ]; then
              git clone https://github.com/leanprover/lean4export "$dir/lean4export"
            fi
            (cd "$dir/lean4export" && echo "$toolchain" > lean-toolchain && lake build)
            echo "Mathlib at $dir/mathlib4 ($toolchain); lean4export built."
            echo "Export kernel terms with:"
            echo "  cd $dir/mathlib4 && lake env $dir/lean4export/.lake/build/bin/lean4export Mathlib > $dir/mathlib.export"
          '';
        };
      };
      # Graphicle's prebuilt release for each system; to update, set `version` and the three
      # hashes (each release publishes graphicle-<version>-<target>.tar.gz.sha256).
      graphicle = pkgs:
        let
          version = "0.1.19";
          releases = {
            x86_64-linux = { target = "x86_64-unknown-linux-gnu"; hash = "sha256-MhDu1FEDuMJlb3yquuLF1EeUc/FUgvhSrGJxYiTunio="; };
            aarch64-linux = { target = "aarch64-unknown-linux-gnu"; hash = "sha256-n05T9w8jV/eHJ4P85WlpO9aeEjpf/en+zdTFmz94Wlg="; };
            aarch64-darwin = { target = "aarch64-apple-darwin"; hash = "sha256-OWnKaJesl455UU2SpI2lh+NE55bMuZOmoQ/JVaHHDuI="; };
          };
          release = releases.${pkgs.stdenv.hostPlatform.system};
        in
        pkgs.stdenv.mkDerivation {
          pname = "graphicle";
          inherit version;
          src = pkgs.fetchurl {
            url = "https://github.com/graphicle-ai/graphicle/releases/download/v${version}/graphicle-${version}-${release.target}.tar.gz";
            inherit (release) hash;
          };
          sourceRoot = "graphicle-${version}-${release.target}";
          # The Linux programs link glibc, zlib and libgcc_s dynamically.
          nativeBuildInputs = pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.autoPatchelfHook ];
          buildInputs = pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.zlib pkgs.stdenv.cc.cc.lib ];
          dontConfigure = true;
          dontBuild = true;
          installPhase = ''
            install -Dm755 graphicle graphicle-graph -t $out/bin
            mkdir -p $out/share/doc/graphicle
            cp -r LICENSE NOTICE NOTICE.md README.md CHANGELOG.md licenses $out/share/doc/graphicle/
          '';
          meta = {
            description = "Code graph and project memory for coding agents (prebuilt release)";
            homepage = "https://github.com/graphicle-ai/graphicle";
            license = pkgs.lib.licenses.asl20;
            sourceProvenance = [ pkgs.lib.sourceTypes.binaryNativeCode ];
            platforms = builtins.attrNames releases;
            mainProgram = "graphicle";
          };
        };
    in
    {
      packages = forAllSystems (pkgs: {
        graphicle = graphicle pkgs;
        # Julia 1.12, as Lenticulum.jl and the AD experiment use; its install check runs Julia's
        # whole test suite, so it is off (as in LenticulumLM).
        julia112 = pkgs.julia_112-bin.overrideAttrs (_: { doInstallCheck = false; });
      } // scripts pkgs);

      apps = forAllSystems (pkgs: nixpkgs.lib.mapAttrs
        (name: drv: { type = "app"; program = "${drv}/bin/${name}"; })
        (scripts pkgs // { graphicle = graphicle pkgs; }));

      devShells = forAllSystems (pkgs:
        let
          system = pkgs.stdenv.hostPlatform.system;
          julia112 = pkgs.writeShellScriptBin "julia112" ''
            exec ${self.packages.${system}.julia112}/bin/julia "$@"
          '';
          base = [
            pkgs.rustc
            pkgs.cargo
            pkgs.clippy
            pkgs.rustfmt
            pkgs.rust-analyzer
            pkgs.pkg-config
            pkgs.sqlite # sqlite3 with dbstat, for storage measurements
            pkgs.zstd
            pkgs.metamath # metamath.exe: the oracle for sophia-mm-check
            pkgs.julia-bin # 1.13: methods.jl, the conformance ground truth
            julia112
            pkgs.git
            pkgs.jq
            pkgs.python3
          ] ++ builtins.attrValues (scripts pkgs);

          env = ''
            export SOPHIA_ROOT="$PWD"
            # Graphicle from the flake only where the system has none: its two programs come
            # as a pair from one release, so a system `graphicle` keeps its own engine.
            command -v graphicle >/dev/null || export PATH="$PATH:${self.packages.${system}.graphicle}/bin"
            export SOPHIA_CORPORA="''${SOPHIA_CORPORA:-$HOME/.cache/sophia-corpora}"
            export RUST_SRC_PATH="${pkgs.rustPlatform.rustLibSrc}"
          '';

          # wasm-bindgen-test-runner must be the wasm-bindgen crate's version in Cargo.lock
          # (CI reads it from there too), so the nixpkgs attribute is chosen from the lock.
          wasmBindgenVersion = (nixpkgs.lib.findFirst (p: p.name == "wasm-bindgen")
            (throw "Cargo.lock has no wasm-bindgen")
            (builtins.fromTOML (builtins.readFile ./Cargo.lock)).package).version;
          wasmBindgenAttr = "wasm-bindgen-cli_" + builtins.replaceStrings [ "." ] [ "_" ] wasmBindgenVersion;
          wasm-bindgen-cli = pkgs.${wasmBindgenAttr} or (throw
            "nixpkgs has no ${wasmBindgenAttr} for Cargo.lock's wasm-bindgen ${wasmBindgenVersion}; update the nixpkgs input or the lock");

          shell = { name, extra ? [ ], hook ? "" }: pkgs.mkShell {
            inherit name;
            packages = base ++ extra;
            shellHook = env + hook + ''
              echo "Sophia (${name}): $(rustc --version), $(julia --version), corpora in $SOPHIA_CORPORA"
            '';
          };
        in
        {
          default = shell { name = "default"; };
          lean = shell {
            name = "lean";
            extra = [ pkgs.elan ];
            hook = ''
              export ELAN_HOME="''${ELAN_HOME:-$HOME/.elan}"
            '';
          };
          wasm = shell {
            name = "wasm";
            extra = [ wasm-bindgen-cli pkgs.nodejs_22 pkgs.llvmPackages.clang-unwrapped pkgs.llvmPackages.bintools-unwrapped ];
            hook = ''
              export CARGO_TARGET_WASM32_UNKNOWN_UNKNOWN_RUNNER=wasm-bindgen-test-runner
              # The unwrapped clang: Nix's cc wrapper adds host flags that do not suit wasm32.
              export CC_wasm32_unknown_unknown=${pkgs.llvmPackages.clang-unwrapped}/bin/clang
              export AR_wasm32_unknown_unknown=${pkgs.llvmPackages.bintools-unwrapped}/bin/llvm-ar
            '';
          };
        });
    };
}
