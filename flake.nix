{
  description = "WebAuthn.io development environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};

        # Python environment with required packages for development
        pythonEnv = pkgs.python310.withPackages (ps: with ps; [
          pip
        ]);

      in {
        # Development shell
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            # Core development tools
            cacert
            git
            gnumake
            openssh
            bash
            bash-completion

            # Python environment
            pythonEnv
            pipenv

            # Container tools
            docker
            docker-compose

            # Development utilities
            curl
            jq

            # Redis for local development/debugging
            redis
          ];

          shellHook = ''
            echo "🔐 WebAuthn.io Development Environment"
            echo "=================================="
            echo ""
            echo "📋 Available tools:"
            echo "  🐍 Python: $(python3 --version)"
            echo "  📦 Pipenv: $(pipenv --version 2>/dev/null || echo 'Available via pip')"
            echo "  🐳 Docker: $(docker --version)"
            echo "  🔧 Docker Compose: $(docker compose version)"
            echo ""
            echo "🚀 Quick start commands:"
            echo "  make setup       - Install Python dependencies"
            echo "  make dev         - Start development server"
            echo "  make test        - Run Django tests"
            echo "  make nix-venv    - Create Python venv in Nix environment"
            echo "  make help        - Show all available targets"
            echo ""
            echo "📁 Project structure:"
            echo "  ./start-dev.sh   - Development server startup"
            echo "  ./start-prod.sh  - Production server startup"
            echo "  Pipfile          - Python dependencies"
            echo "  CLAUDE.md        - Project documentation"
            echo ""

            # Configure pipenv to use the Nix Python
            export PIPENV_PYTHON=$(which python3)
            export PIPENV_VENV_IN_PROJECT=1

            # Ensure Docker is available (if running)
            if ! docker info >/dev/null 2>&1; then
              echo "⚠️  Docker daemon not running. Start Docker to use containerized development."
            fi
          '';
        };

        # Package for the application (optional)
        packages.default = pkgs.stdenv.mkDerivation {
          pname = "webauthn-io";
          version = "0.1.0";

          src = ./.;

          buildInputs = [ pythonEnv ];

          buildPhase = ''
            echo "WebAuthn.io is a containerized Django application"
          '';

          installPhase = ''
            mkdir -p $out/share/webauthn-io
            cp -r . $out/share/webauthn-io/
          '';
        };
      });
}