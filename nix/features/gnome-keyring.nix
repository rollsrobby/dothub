{
  flake.homeModules.gnomeKeyring = { lib, pkgs, ... }: {
    services.gnome-keyring.enable = lib.mkForce false;

    home.packages = [
      pkgs.gnome-keyring

      (pkgs.writeShellApplication {
        name = "keyring-unlock";
        runtimeInputs = [
          pkgs.gnome-keyring
          pkgs.procps
          pkgs.systemd
        ];

        # export DBUS_SESSION_BUS_ADDRESS="''${DBUS_SESSION_BUS_ADDRESS:-unix:path=''${XDG_RUNTIME_DIR:?}/bus}"
        text = ''
          locked_state() {
            busctl --user get-property org.freedesktop.secrets \
              /org/freedesktop/secrets/collection/login \
              org.freedesktop.Secret.Collection Locked 2>/dev/null
          }

          # Do not compete with an automatically managed daemon.
          if systemctl --user is-active --quiet gnome-keyring.service; then
            echo "The automatic keyring service is running. Stop it before using this helper." >&2
            exit 1
          fi

          mapfile -t pids < <(
            pgrep -u "$UID" -f '[g]nome-keyring-daemon( |$)' || true
          )

          if (( ''${#pids[@]} > 1 )); then
            echo "Multiple keyring daemons exist; stop the extra daemons before retrying." >&2
            exit 1
          fi

          if [[ "$(locked_state || true)" == "b false" ]]; then
            echo "Keyring is already unlocked."
            exit 0
          fi

          args=(--unlock --components=secrets)

          if (( ''${#pids[@]} == 1 )); then
            # GNOME Keyring 50's --unlock starts another daemon.
            # Replace the existing daemon instead. This briefly interrupts access.
            args+=(--replace)
          fi

          password=
          trap 'unset password' EXIT

          if ! IFS= read -r -s -p 'Keyring password: ' password </dev/tty; then
            printf '\n' >/dev/tty
            exit 1
          fi
          printf '\n' >/dev/tty

          if [[ -z "$password" ]]; then
            echo "Password must not be empty." >&2
            exit 1
          fi

          printf '%s' "$password" |
            gnome-keyring-daemon "''${args[@]}"
          unset password

          # Daemon startup can finish asynchronously.
          for _ in {1..30}; do
            if [[ "$(locked_state || true)" == "b false" ]]; then
              echo "Keyring is unlocked."
              exit 0
            fi
            sleep 0.1
          done

          echo "Keyring did not unlock. Check the password and daemon logs." >&2
          exit 1
        '';
      })

    ];

    systemd.user.services.gnome-keyring = {
      Unit.PartOf = lib.mkForce [ ];
      Install.WantedBy = lib.mkForce [ "default.target" ];
    };
  };

}
