{
  runCommand,
  python3,
  makeWrapper,
}:
let
  python = python3.withPackages (ps: [ ps.dbus-next ]);
in
runCommand "discord-shortcut-portal" { nativeBuildInputs = [ makeWrapper ]; } ''
  mkdir -p "$out/bin" "$out/share/dbus-1/services" "$out/share/xdg-desktop-portal/portals"
  makeWrapper ${python}/bin/python "$out/bin/discord-shortcut-portal" \
    --add-flags ${./portal.py}

  cat > "$out/share/dbus-1/services/org.freedesktop.impl.portal.desktop.discord_shortcuts.service" <<EOF
  [D-BUS Service]
  Name=org.freedesktop.impl.portal.desktop.discord_shortcuts
  Exec=$out/bin/discord-shortcut-portal
  EOF

  cat > "$out/share/xdg-desktop-portal/portals/discord_shortcuts.portal" <<EOF
  [portal]
  DBusName=org.freedesktop.impl.portal.desktop.discord_shortcuts
  Interfaces=org.freedesktop.impl.portal.GlobalShortcuts;
  UseIn=niri;
  EOF
''
