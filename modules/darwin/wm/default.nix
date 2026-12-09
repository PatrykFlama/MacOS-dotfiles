# Window manager, chosen per host with `windowManager = "…"` in flake.nix, then `drs`.
#
# Each window manager is one module here (aerospace.nix, …) that owns everything that
# only exists because of it: apps, helper apps, services, macOS settings, and its own
# cleanup when another one is selected. The rest of the setup (launcher, Karabiner
# launchers, terminal, …) doesn't depend on which one – or none – is active.
#
# Adding one later (e.g. yabai, HyprMac): create wm/<name>.nix following aerospace.nix,
# import it below, add the name to `supported`, and – if it needs keys remapped – add
# its rules in scripts/gen-karabiner.py and its config links in modules/home/dotfiles.nix.
{
  lib,
  user,
  windowManager,
  ...
}:
let
  supported = [
    "aerospace"
    "none" # plain macOS windows and Spaces
  ];

  # ⌥1 … ⌥9 -> "Switch to Desktop N" (symbolic hotkeys 118…126), only with plain macOS
  # Spaces so they never fight a window manager's own keys. Written disabled otherwise,
  # so switching to a window manager turns them back off.
  # macOS can't tell left from right ⌥, so right ⌥ + digit switches desktops too.
  # Only works for desktops that exist (add them in Mission Control).
  nativeDesktopKeys = windowManager == "none";
  digitKeyCodes = [
    18
    19
    20
    21
    23
    22
    26
    28
    25
  ];
  desktopShortcut =
    i: keyCode:
    "${toString (118 + i)} '<dict><key>enabled</key><${lib.boolToString nativeDesktopKeys}/><key>value</key><dict><key>parameters</key><array><integer>65535</integer><integer>${toString keyCode}</integer><integer>524288</integer></array><key>type</key><string>standard</string></dict></dict>'";
in
{
  imports = [ ./aerospace.nix ];

  assertions = [
    {
      assertion = lib.elem windowManager supported;
      message = "windowManager must be one of: ${lib.concatStringsSep ", " supported} (got \"${windowManager}\")";
    }
  ];

  # macOS's own 3-finger gestures (Spaces swipe, Mission Control) unless a window
  # manager module takes them over.
  system.defaults.trackpad = {
    TrackpadThreeFingerHorizSwipeGesture = lib.mkDefault 2;
    TrackpadThreeFingerVertSwipeGesture = lib.mkDefault 2;
  };

  system.activationScripts.postActivation.text = ''
    sudo -u ${user} defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add \
      ${lib.concatStringsSep " " (lib.imap0 desktopShortcut digitKeyCodes)}
    sudo -u ${user} /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
  '';
}
