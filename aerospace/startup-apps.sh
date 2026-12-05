#!/usr/bin/env bash
# Open default apps and place them on their workspaces (startup only).

move_app_to_workspace() {
  local app="$1"
  local bundle_id="$2"
  local workspace="$3"

  open -a "$app"

  local wid=""
  for _ in $(seq 1 60); do
    wid=$(aerospace list-windows --monitor all --app-bundle-id "$bundle_id" --format '%{window-id}' 2>/dev/null | head -n1)
    if [[ -n "$wid" ]]; then
      while IFS= read -r window_id; do
        [[ -n "$window_id" ]] || continue
        aerospace move-node-to-workspace --window-id "$window_id" "$workspace"
      done < <(aerospace list-windows --monitor all --app-bundle-id "$bundle_id" --format '%{window-id}' 2>/dev/null)
      return 0
    fi
    sleep 0.25
  done
}

move_app_to_workspace "Brave Browser" "com.brave.Browser" "1"
move_app_to_workspace "Slack" "com.tinyspeck.slackmacgap" "2"
# Ships inside Xcode.app; LaunchServices knows it as "DeviceHub"
move_app_to_workspace "DeviceHub" "com.apple.dt.Devices" "2"
move_app_to_workspace "Notion" "notion.id" "3"
move_app_to_workspace "Shottr" "cc.ffitch.shottr" "4"
move_app_to_workspace "Maccy" "org.p0deje.Maccy" "4"
move_app_to_workspace "Bitwarden" "com.bitwarden.desktop" "4"
move_app_to_workspace "Tailscale" "io.tailscale.ipn.macsys" "4"
move_app_to_workspace "Mullvad VPN" "net.mullvad.vpn" "4"
move_app_to_workspace "Discord" "com.hnc.Discord" "4"
move_app_to_workspace "Ghostty" "com.mitchellh.ghostty" "5"
