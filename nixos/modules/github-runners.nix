{ config, lib, pkgs, ... }:

let
  cfg = config.my.github-runners;
  hostName = config.networking.hostName;

  runnerModule = lib.types.submodule (
    { name, ... }:
    {
      options = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Whether to enable this runner entry.";
        };

        url = lib.mkOption {
          type = lib.types.str;
          example = "https://github.com/my-org";
          description = ''
            GitHub URL to register the runner with. Use an organization URL
            (`https://github.com/<org>`) for an organization-wide runner, or
            a repository URL (`https://github.com/<owner>/<repo>`) for a
            repository runner. Personal accounts have no account-wide
            runners, so repositories under a personal account need one entry
            each.
          '';
        };

        name = lib.mkOption {
          type = lib.types.str;
          default = "${hostName}-${name}";
          defaultText = lib.literalExpression ''"''${config.networking.hostName}-''${name}"'';
          description = ''
            Base name used when registering the runner(s) with GitHub. With
            `count > 1`, nixpkgs appends `-1`, `-2`, ... to each instance.
            Must be unique within the configured GitHub organization or
            repository.
          '';
        };

        count = lib.mkOption {
          type = lib.types.ints.positive;
          default = 1;
          description = ''
            Number of identical runner instances to run. Each instance
            handles one job at a time.
          '';
        };

        tokenFile = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.tokenDir}/${name}.token";
          defaultText = lib.literalExpression ''"''${config.my.github-runners.tokenDir}/<entry>.token"'';
          description = ''
            Absolute path to a file containing the GitHub token used to
            register this runner. This is a string rather than a Nix path so
            the secret is never copied into the world-readable Nix store; see
            the host documentation for provisioning it.
          '';
        };

        extraLabels = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Extra labels for this runner, appended to the global `extraLabels`.";
        };

        extraPackages = lib.mkOption {
          type = lib.types.listOf lib.types.package;
          default = [ ];
          description = "Extra packages for this runner's `PATH`, in addition to the global `extraPackages`.";
        };

        docker = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = ''
            Allow this runner to use the host Docker daemon for container
            jobs (and enable the Docker daemon when needed).

            WARNING: access to the Docker socket is equivalent to root on the
            host. Only enable this for organizations/repositories whose
            workflows you fully trust.
          '';
        };

        serviceOverrides = lib.mkOption {
          type = lib.types.attrs;
          default = { };
          example = { LimitNOFILE = 4096; };
          description = ''
            Extra systemd service settings for this runner, merged on top of
            the global `serviceOverrides`.
          '';
        };
      };
    }
  );
in
{
  options.my.github-runners = {
    enable = lib.mkEnableOption "declarative GitHub Actions self-hosted runners";

    tokenDir = lib.mkOption {
      type = lib.types.str;
      default = "/var/lib/github-runners/tokens";
      description = ''
        Directory where per-entry token files are expected by default. It is
        created with mode 0700, root-owned, on activation.
      '';
    };

    ephemeral = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Run each runner in ephemeral mode: it processes one job, deregisters
        and starts a fresh registration for the next job. Requires a PAT (or
        GitHub App) in `tokenFile`; one-hour registration tokens will fail
        after the first restart.
      '';
    };

    replace = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Replace an existing runner registration with the same name, avoiding
        conflicts after a crash or reboot leaves a stale registration behind.
      '';
    };

    extraLabels = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Extra labels added to every runner.";
    };

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Extra packages added to the `PATH` of every runner.";
    };

    serviceOverrides = lib.mkOption {
      type = lib.types.attrs;
      default = { };
      description = "Extra systemd service settings applied to every runner.";
    };

    instances = lib.mkOption {
      type = lib.types.attrsOf runnerModule;
      default = { };
      description = ''
        Runner entries keyed by a local name. Each entry targets one
        organization or repository URL and has its own token file.
      '';
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      systemd.tmpfiles.rules = [
        "d ${cfg.tokenDir} 0700 root root -"
      ];

      # `user` and `group` are intentionally left unset: the nixpkgs module
      # then runs every runner instance under its own systemd DynamicUser.
      services.github-runners = lib.mapAttrs (
        entry: runner:
        let
          mergedOverrides = cfg.serviceOverrides // runner.serviceOverrides;
        in
        {
          enable = runner.enable;
          inherit (runner)
            url
            name
            count
            tokenFile
            ;
          extraLabels = cfg.extraLabels ++ runner.extraLabels;
          extraPackages = cfg.extraPackages ++ runner.extraPackages ++ lib.optional runner.docker pkgs.docker;
          ephemeral = cfg.ephemeral;
          replace = cfg.replace;
          # Ephemeral runners re-register on every start, so the token file
          # must always be a PAT. Forcing `access` makes a one-hour runner
          # registration token fail immediately instead of working until it
          # expires and then returning a confusing 404 from the registration
          # endpoint on a later restart.
          tokenType = "access";
          serviceOverrides =
            mergedOverrides
            // lib.optionalAttrs runner.docker {
              # Docker's socket group cannot be used from inside the minimal
              # user namespace created by PrivateUsers=yes.
              PrivateUsers = false;
              SupplementaryGroups =
                (mergedOverrides.SupplementaryGroups or [ ]) ++ [ "docker" ];
            };
        }
      ) cfg.instances;
    })

    (lib.mkIf (cfg.enable && lib.any (runner: runner.enable && runner.docker) (lib.attrValues cfg.instances)) {
      virtualisation.docker.enable = true;
    })
  ];
}
