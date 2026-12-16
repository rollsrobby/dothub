{ moduleWithSystem, lib, ... }:
{
  flake.homeModules.waybar = moduleWithSystem (
    {
      pkgs,
      config,
      ...
    }:
    let
      colors = (import ../../lib/desktop-colors.nix).bar;
      colorFormats = import ../../lib/desktop-color-formats.nix { inherit lib; };
      ghostty = "${pkgs.ghostty}/bin/ghostty";
      btop = "${pkgs.btop}/bin/btop";
      hyprlock = "${pkgs.hyprlock}/bin/hyprlock";
      nmtui = "${pkgs.networkmanager}/bin/nmtui";
      wifitui = "${pkgs.wifitui}/bin/wifitui";
      bluetui = "${pkgs.bluetui}/bin/bluetui";
      pavucontrol = "${pkgs.pavucontrol}/bin/pavucontrol";
      wpctl = "${pkgs.wireplumber}/bin/wpctl";
      hyprshutdown = "${pkgs.hyprshutdown}/bin/hyprshutdown";
      # Run outside Waybar's cgroup so closing the session cannot kill the power action.
      powerAction =
        action: label:
        "${pkgs.systemd}/bin/systemd-run --user --collect "
        + "--unit=waybar-power-action -- ${hyprshutdown} --no-fork "
        + "-t '${label}' --post-cmd '${pkgs.systemd}/bin/systemctl ${action}'";
      powerPolicy = "${config.packages.power-profile-policy}/bin/power-profile-policy";
      # Refresh every bar after successful actions, without polling every two seconds.
      selectPowerProfile =
        profile: "${powerPolicy} ${profile} && ${pkgs.procps}/bin/pkill -RTMIN+9 -x waybar";
      powerMenuActions = {
        automatic = selectPowerProfile "auto";
        "power-saver" = selectPowerProfile "power-saver";
        balanced = selectPowerProfile "balanced";
        performance = selectPowerProfile "performance";
      };
      networkActions = "\nClick: Wi-Fi settings\nRight-click: network settings";
      bluetoothActions = "\nClick: Bluetooth devices\nRight-click: toggle Bluetooth power";
      showFailedUnits = pkgs.writeShellScript "show-failed-units" ''
        set -u

        show_failures() {
          scope="$1"
          shift

          echo "$scope units"
          "$@" --failed --no-pager

          while read -r unit _; do
            [ -n "$unit" ] || continue
            echo
            "$@" status "$unit" --no-pager || true
            if [ "$scope" = User ]; then
              ${pkgs.systemd}/bin/journalctl --user -b -u "$unit" -n 50 --no-pager
            else
              ${pkgs.systemd}/bin/journalctl -b -u "$unit" -n 50 --no-pager
            fi
          done < <("$@" --failed --no-legend --plain)
        }

        show_failures System ${pkgs.systemd}/bin/systemctl
        echo
        show_failures User ${pkgs.systemd}/bin/systemctl --user
        echo
        read -r -p "Press Enter to close..." _
      '';
      toggleBluetooth = pkgs.writeShellScript "toggle-bluetooth" ''
        set -eu

        if ${pkgs.bluez}/bin/bluetoothctl show | ${pkgs.gnugrep}/bin/grep -q "Powered: yes"; then
          ${pkgs.bluez}/bin/bluetoothctl power off
        else
          ${pkgs.bluez}/bin/bluetoothctl power on
        fi
      '';

      waybarSettings = [
        {
          reload_style_on_change = true;
          layer = "top";
          position = "top";
          spacing = 0;
          height = 45;
          "modules-left" = [
            "custom/nixos"
            "hyprland/workspaces"
          ];
          "modules-center" = [
            "privacy"
            "clock"
            "custom/weather"
          ];
          "modules-right" = [
            "group/system-monitor"
            "group/connections"
            "systemd-failed-units"
            "idle_inhibitor"
            "custom/notification"
            "group/tray-expander"
          ];

          "custom/nixos" = {
            format = "";
            tooltip-format = "Click: lock, suspend, restart or shut down";
            menu = "on-click";
            menu-file = "~/.config/waybar/power_menu.xml";
            menu-actions = {
              shutdown = powerAction "poweroff" "Shutting down...";
              reboot = powerAction "reboot" "Restarting...";
              suspend = "${pkgs.systemd}/bin/systemctl suspend";
              lock = "${pkgs.procps}/bin/pidof hyprlock >/dev/null || ${hyprlock}";
            };
          };

          "custom/notification" = {
            # Subscribe to history/DND changes instead of polling every second.
            exec = "${pkgs.swaynotificationcenter}/bin/swaync-client -swb";
            return-type = "json";
            format = "{icon}";
            format-icons = {
              none = "";
              notification = "󱅫";
              dnd-none = "";
              dnd-notification = "";
              inhibited-none = "";
              inhibited-notification = "";
              dnd-inhibited-none = "";
              dnd-inhibited-notification = "";
            };
            on-click = "${pkgs.swaynotificationcenter}/bin/swaync-client -t -sw";
            on-click-right = "${pkgs.swaynotificationcenter}/bin/swaync-client -d -sw";
            exec-on-event = false;
            tooltip-format = "Notifications\nClick: open history\nRight-click: Do Not Disturb";
            escape = true;
            restart-interval = 5;
          };

          "custom/weather" = {
            exec = "~/.config/waybar/scripts/get_weather.sh";
            signal = 8;
            # The signal already refreshes every instance, including this one.
            exec-on-event = false;
            on-click = "${pkgs.procps}/bin/pkill -RTMIN+8 -x waybar";
            return-type = "json";
            format = "{}";
            tooltip = true;
            interval = 900;
          };

          privacy = {
            icon-spacing = 8;
            icon-size = 18;
            transition-duration = 250;
            modules = [
              {
                type = "screenshare";
                tooltip = true;
                tooltip-icon-size = 24;
              }
              {
                type = "audio-in";
                tooltip = true;
                tooltip-icon-size = 24;
              }
            ];
            ignore-monitor = true;
          };

          "hyprland/workspaces" = {
            on-click = "activate";
            tooltip = false;
            format = "{icon}";
            format-icons = {
              default = "";
              active = "󱓻";
              "1" = "1";
              "2" = "2";
              "3" = "3";
              "4" = "4";
              "5" = "5";
              "6" = "6";
              "7" = "7";
              "8" = "8";
              "9" = "9";
              "10" = "0";
            };
            persistent-workspaces = {
              "1" = [ ];
              "2" = [ ];
              "3" = [ ];
              "4" = [ ];
              "5" = [ ];
              "6" = [ ];
              "7" = [ ];
              "8" = [ ];
            };
          };

          cpu = {
            interval = 5;
            format = "CPU {usage}%";
            tooltip-format = "CPU: {usage}%\nLoad: {load}\nClick: system monitor\nRight-click: terminal";
            on-click = "${ghostty} -e ${btop}";
            on-click-right = ghostty;
          };

          memory = {
            interval = 10;
            format = "RAM {percentage}%";
            tooltip-format = "Memory: {used:0.1f}/{total:0.1f} GiB ({percentage}%)\nZram: {swapUsed:0.1f}/{swapTotal:0.1f} GiB ({swapPercentage}%)\nClick: system monitor";
            on-click = "${ghostty} -e ${btop}";
            states = {
              warning = 80;
              critical = 90;
            };
          };

          # Stable controls: scroll audio to adjust volume, click for the mixer.
          "group/connections" = {
            orientation = "inherit";
            modules = [
              "network"
              "bluetooth"
              "pulseaudio"
              "custom/power-profile"
              "battery"
            ];
          };

          "group/system-monitor" = {
            orientation = "inherit";
            # Keep metrics stationary and clickable; no hover-to-reveal drawer.
            modules = [
              "temperature"
              "cpu"
              "memory"
            ];
          };

          # An empty format hides the module until the CPU runs hot.
          temperature = {
            hwmon-path-abs = "/sys/devices/pci0000:00/0000:00:18.3/hwmon";
            input-filename = "temp1_input";
            interval = 5;
            critical-threshold = 85;
            format = "";
            format-critical = "󰔏 {temperatureC}°C";
            tooltip-format = "CPU temperature: {temperatureC}°C\nClick: system monitor";
            on-click = "${ghostty} -e ${btop}";
          };

          backlight = {
            format = "{icon} {percent}%";
            format-icons = [
              "󰃞"
              "󰃟"
              "󰃠"
            ];
            scroll-step = 5;
            tooltip-format = "Laptop display brightness: {percent}%\nScroll: adjust brightness";
          };

          idle_inhibitor = {
            format = "{icon}";
            format-icons = {
              activated = "";
              deactivated = "";
            };
            timeout = 120;
            tooltip-format-activated = "Idle inhibition active (click to disable)";
            tooltip-format-deactivated = "Idle inhibition inactive (click to enable for up to 2 hours)";
          };

          systemd-failed-units = {
            hide-on-ok = true;
            format = " {nr_failed}";
            system = true;
            user = true;
            on-click = "${ghostty} --title=failed-units -e ${showFailedUnits}";
          };

          clock = {
            format = "<span weight='normal'>{0:L%a %b %d}</span>  <b>{0:%H:%M}</b>";
            tooltip-format = "<tt><small>{calendar}</small></tt>\nScroll: change month\nClick: return to current month";
            actions = {
              on-scroll-up = "shift_up";
              on-scroll-down = "shift_down";
              on-click = "shift_reset";
            };
            calendar = {
              mode = "month";
              on-scroll = 1;
              format = {
                today = "<span color='${colorFormats.css colors.accent}'><b>{}</b></span>";
              };
            };
          };

          network = {
            format-icons = [
              "󰤯"
              "󰤟"
              "󰤢"
              "󰤥"
              "󰤨"
            ];
            format-wifi = "{icon} Wi-Fi";
            format-ethernet = "󰀂 LAN";
            format-disconnected = "󰤮";
            tooltip-format-wifi =
              "{essid} · {signalStrength}% · {frequency} GHz\n{ifname} · {ipaddr}/{cidr}\n⇣{bandwidthDownBytes}  ⇡{bandwidthUpBytes}"
              + networkActions;
            tooltip-format-ethernet =
              "{ifname} · {ipaddr}/{cidr}\n⇣{bandwidthDownBytes}  ⇡{bandwidthUpBytes}" + networkActions;
            tooltip-format-disconnected = "Disconnected" + networkActions;
            interval = 10;
            spacing = 1;
            on-click = "${ghostty} --title=wifitui -e ${wifitui}";
            on-click-right = "${ghostty} -e ${nmtui}";
          };

          # Read the actual daemon profile plus the session's policy mode.
          "custom/power-profile" = {
            exec = "${powerPolicy} status";
            return-type = "json";
            signal = 9;
            interval = 30;
            menu = "on-click";
            menu-file = "~/.config/waybar/power_profile_menu.xml";
            menu-actions = powerMenuActions;
          };

          battery = {
            format = "{icon} {capacity}%";
            format-discharging = "{icon} {capacity}%";
            format-charging = "{icon} {capacity}%";
            format-plugged = " {capacity}%";
            format-icons = {
              charging = [
                "󰢜"
                "󰂆"
                "󰂇"
                "󰂈"
                "󰢝"
                "󰂉"
                "󰢞"
                "󰂊"
                "󰂋"
                "󰂅"
              ];
              default = [
                "󰁺"
                "󰁻"
                "󰁼"
                "󰁽"
                "󰁾"
                "󰁿"
                "󰂀"
                "󰂁"
                "󰂂"
                "󰁹"
              ];
            };
            format-full = "󰂅 {capacity}%";
            tooltip-format = "Battery: {capacity}% · {timeTo}\nClick to choose a power profile";
            tooltip-format-discharging = "Discharging: {capacity}%\nEstimated remaining: {time} · {power:0.1f} W\nClick to choose a power profile";
            tooltip-format-charging = "Charging: {capacity}%\nEstimated time to full: {time} · {power:0.1f} W\nClick to choose a power profile";
            tooltip-format-full = "Battery: {capacity}% · {timeTo}\nConfigured charge target reached\nClick to choose a power profile";
            interval = 5;
            full-at = 80;
            menu = "on-click";
            menu-file = "~/.config/waybar/power_profile_menu.xml";
            menu-actions = powerMenuActions;
            states = {
              warning = 30;
              critical = 15;
            };
          };

          "custom/bluetooth-settings" = {
            format = "";
            tooltip-format = "Bluetooth settings" + bluetoothActions;
            on-click = "${ghostty} --title=bluetui -e ${bluetui}";
            on-click-right = toggleBluetooth;
          };

          bluetooth = {
            format = "";
            format-off = "";
            format-disabled = "";
            format-connected = "󰂱";
            format-no-controller = "";
            tooltip-format = "Devices connected: {num_connections}" + bluetoothActions;
            tooltip-format-connected =
              "Devices connected: {num_connections}\n{device_enumerate}" + bluetoothActions;
            on-click = "${ghostty} --title=bluetui -e ${bluetui}";
            on-click-right = toggleBluetooth;
          };

          pulseaudio = {
            format = "{icon} {volume}%{format_source}";
            on-click = "${pavucontrol}";
            on-click-right = "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle";
            on-click-middle = "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
            tooltip-format = "{desc}\nOutput: {icon} · {volume}%\nScroll: adjust volume\nClick: audio mixer\nRight-click: toggle mute\nMiddle-click: toggle microphone mute";
            scroll-step = 5;
            # The microphone only takes bar space while it is muted.
            format-source = "";
            format-source-muted = " 󰍭";
            format-muted = " Muted{format_source}";
            format-icons = {
              headphone = "";
              headset = "";
              # {icon} supplies the tooltip's mute status; format-muted stays compact.
              "headphone-muted" = " Muted";
              "headset-muted" = " Muted";
              "default-muted" = " Muted";
              default = [
                ""
                ""
                ""
              ];
            };
          };

          "group/tray-expander" = {
            orientation = "inherit";
            drawer = {
              transition-duration = 200;
              children-class = "tray-group-item";
              click-to-reveal = true;
            };
            modules = [
              "custom/expand-icon"
              "backlight"
              "custom/bluetooth-settings"
              "tray"
            ];
          };

          "custom/expand-icon" = {
            format = "󰍜";
            tooltip-format = "Click to show/hide brightness, Bluetooth and tray";
          };

          tray = {
            icon-size = 16;
            # CSS gives every app icon the same padded slot as the drawer controls.
            spacing = 0;
          };
        }
      ];

      waybarStyle = colorFormats.gtkDefinitions colors + builtins.readFile ./files/waybar/waybar.css;
    in
    {
      programs.waybar = {
        enable = true;
        # Waybar positions both module and tray menus at the pointer. Anchor
        # their top center to the bottom center of the corresponding button.
        package = pkgs.waybar.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            # Backport upstream's longer watchdog for the SleeperThread stress test.
            substituteInPlace test/utils/sleeper_thread.cpp \
              --replace-fail 'alarm(5);' 'alarm(60);'
            substituteInPlace src/AModule.cpp \
              --replace-fail 'gtk_menu_popup_at_pointer(GTK_MENU(menu_),' \
                'gtk_menu_popup_at_widget(GTK_MENU(menu_), GTK_WIDGET(event_box_.gobj()), GDK_GRAVITY_SOUTH, GDK_GRAVITY_NORTH,'
            substituteInPlace src/modules/sni/item.cpp \
              --replace-fail 'gtk_menu->popup_at_pointer(' \
                'gtk_menu_popup_at_widget(gtk_menu->gobj(), GTK_WIDGET(event_box.gobj()), GDK_GRAVITY_SOUTH, GDK_GRAVITY_NORTH, '
          '';
        });
        systemd.enable = true;
        settings = waybarSettings;
        style = waybarStyle;
      };

      xdg.configFile."waybar/power_profile_menu.xml".text = ''
        <?xml version="1.0" encoding="UTF-8"?>
        <interface>
          <object class="GtkMenu" id="menu">
            <child>
              <object class="GtkMenuItem" id="automatic">
                <property name="label">Automatic</property>
              </object>
            </child>
            <child>
              <object class="GtkMenuItem" id="power-saver">
                <property name="label">Power Saver</property>
              </object>
            </child>
            <child>
              <object class="GtkMenuItem" id="balanced">
                <property name="label">Balanced</property>
              </object>
            </child>
            <child>
              <object class="GtkMenuItem" id="performance">
                <property name="label">Performance</property>
              </object>
            </child>
          </object>
        </interface>
      '';

      xdg.configFile."waybar/power_menu.xml".text = ''
        <?xml version="1.0" encoding="UTF-8"?>
        <interface>
            <object class="GtkMenu" id="menu">
                <child>
                    <object class="GtkMenuItem" id="lock">
                        <property name="label">Lock</property>
                    </object>
                </child>
                <child>
                    <object class="GtkMenuItem" id="suspend">
                        <property name="label">Suspend</property>
                    </object>
                </child>
                <child>
                    <object class="GtkSeparatorMenuItem" id="delimiter1" />
                </child>
                <child>
                    <object class="GtkMenuItem" id="reboot">
                        <property name="label">Restart</property>
                    </object>
                </child>
                <child>
                    <object class="GtkMenuItem" id="shutdown">
                        <property name="label">Shut Down</property>
                    </object>
                </child>
            </object>
        </interface>
      '';

      xdg.configFile."waybar/scripts/get_weather.sh" = {
        executable = true;
        text = ''
          #!/usr/bin/env bash
          exec ${pkgs.python3}/bin/python3 ${./files/waybar/weather.py}
        '';
      };

    }
  );
}
