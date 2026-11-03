#!/usr/bin/env python3
"""A narrowly scoped GlobalShortcuts backend for Discord's toggle actions."""

import asyncio
import logging
import time

from dbus_next import DBusError, Variant
from dbus_next.aio import MessageBus
from dbus_next.constants import PropertyAccess
from dbus_next.service import ServiceInterface, dbus_property, method, signal

BUS_NAME = "org.freedesktop.impl.portal.desktop.discord_shortcuts"
OBJECT_PATH = "/org/freedesktop/portal/desktop"

# These descriptions must match the actual bindings in niri.nix. The backend
# does not register or listen for keys itself.
SHORTCUTS = {
    "discord-toggle-mute": "Ctrl+F9",
    "discord-toggle-deafen": "Ctrl+F10",
}


class Session(ServiceInterface):
    def __init__(self, portal, path):
        super().__init__("org.freedesktop.impl.portal.Session")
        self.portal = portal
        self.path = path

    @method()
    def Close(self):
        # The portal frontend closes this object when the application session ends.
        self.portal.sessions.pop(self.path, None)
        self.portal.bus.unexport(self.path, self)

    @dbus_property(access=PropertyAccess.READ)
    def version(self) -> 'u':
        return 1


class Portal(ServiceInterface):
    def __init__(self, bus):
        super().__init__("org.freedesktop.impl.portal.GlobalShortcuts")
        self.bus = bus
        self.sessions = {}

    @dbus_property(access=PropertyAccess.READ)
    def version(self) -> 'u':
        return 1

    @method()
    def CreateSession(self, handle: 'o', session_handle: 'o', app_id: 's', options: 'a{sv}') -> 'ua{sv}':
        session = Session(self, session_handle)
        self.sessions[session_handle] = []
        self.bus.export(session_handle, session)
        logging.info("Created shortcut session for %s", app_id)
        return [0, {}]

    @method()
    def BindShortcuts(self, handle: 'o', session_handle: 'o', shortcuts: 'a(sa{sv})', parent_window: 's', options: 'a{sv}') -> 'ua{sv}':
        if session_handle not in self.sessions:
            raise DBusError("org.freedesktop.DBus.Error.InvalidArgs", "Unknown session")

        # Accept only the Discord actions wired up in niri; report all others
        # as unbound rather than claiming to support arbitrary shortcuts.
        bound = []
        for shortcut_id, properties in shortcuts:
            if shortcut_id in SHORTCUTS:
                description = properties.get("description", Variant("s", shortcut_id))
                bound.append([shortcut_id, {
                    "description": description,
                    "trigger_description": Variant("s", SHORTCUTS[shortcut_id]),
                }])

        self.sessions[session_handle] = bound
        logging.info("Bound %s", [item[0] for item in bound])
        return [0, {"shortcuts": Variant("a(sa{sv})", bound)}]

    @method()
    def ListShortcuts(self, handle: 'o', session_handle: 'o') -> 'ua{sv}':
        if session_handle not in self.sessions:
            raise DBusError("org.freedesktop.DBus.Error.InvalidArgs", "Unknown session")
        return [0, {"shortcuts": Variant("a(sa{sv})", self.sessions[session_handle])}]

    @signal()
    def Activated(self, session_handle: 'o', shortcut_id: 's', timestamp: 't', options: 'a{sv}') -> 'osta{sv}':
        return [session_handle, shortcut_id, timestamp, options]

    @signal()
    def Deactivated(self, session_handle: 'o', shortcut_id: 's', timestamp: 't', options: 'a{sv}') -> 'osta{sv}':
        return [session_handle, shortcut_id, timestamp, options]


class Control(ServiceInterface):
    def __init__(self, portal):
        super().__init__("org.homeops.DiscordShortcuts")
        self.portal = portal

    @method()
    def Trigger(self, shortcut_id: 's') -> 'u':
        if shortcut_id not in SHORTCUTS:
            raise DBusError("org.freedesktop.DBus.Error.InvalidArgs", "Unknown shortcut")

        # Niri invokes this custom interface through busctl. Emit portal signals
        # for each session that registered the requested shortcut; the portal
        # frontend forwards them to the application.
        count = 0
        for session, shortcuts in self.portal.sessions.items():
            if any(item[0] == shortcut_id for item in shortcuts):
                timestamp = time.monotonic_ns() // 1_000_000
                self.portal.Activated(session, shortcut_id, timestamp, {})
                # Toggles need only an instantaneous press/release, not the
                # separate key-down and key-up events needed for push-to-talk.
                self.portal.Deactivated(session, shortcut_id, timestamp, {})
                count += 1
        return count


async def main():
    logging.basicConfig(level=logging.INFO)
    bus = await MessageBus().connect()
    portal = Portal(bus)
    bus.export(OBJECT_PATH, portal)
    bus.export(OBJECT_PATH, Control(portal))
    await bus.request_name(BUS_NAME)
    await bus.wait_for_disconnect()


if __name__ == "__main__":
    asyncio.run(main())
