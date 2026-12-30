import { any, defineRoom, signal, solarDark } from "matter-layer/rules";
import {
  alpstuga, bilresa, bindBilresaBlinds, innovelli, matterLight,
  ms605Presence, myggbett, smartwingsGroup,
} from "matter-layer/presets";
import { doorPulse } from "./door";

export default defineRoom("office", key => {
  const main = innovelli(key("light"), { on: { level: "15%" }, paddleDimming: true });
  const floorLamp = matterLight(key("floorLamp"));
  const deskLight1 = matterLight(key("deskLight1"));
  const deskLight2 = matterLight(key("deskLight2"));
  const blindsRemote = bilresa(key("blindsRemote"));
  const blinds = smartwingsGroup([key("blinds")], { travelTime: "45s" });
  const nearPresence = ms605Presence(key("presence"));
  const farPresence = ms605Presence(key("presenceFar"));
  const door = myggbett(key("door"));
  const recentEntry = doorPulse(door);

  return {
    main, floorLamp, deskLight1, deskLight2, blindsRemote, blinds, nearPresence, farPresence, door, recentEntry,
    airQuality: alpstuga(key("airQuality")),
    presence: signal(() => any(nearPresence.presence, farPresence.presence, recentEntry.read())),
    // Only the main light needs this calculation, and only while occupied.
    get dark() {
      return (nearPresence.lux ?? Infinity) < 120 || (farPresence.lux ?? Infinity) < 120 || solarDark();
    },
  };
}, ({ room, rule, scene }) => {
  bindBilresaBlinds(room.blindsRemote, room.blinds);
  const lamps = [room.floorLamp, room.deskLight1, room.deskLight2];
  const lights = [room.main, ...lamps];

  const normal = rule("normal-lights", () => {
    const occupied = room.presence;
    room.main.auto(occupied && room.dark);
    for (const lamp of lamps) lamp.auto(occupied);
  });
  const off = rule("lights-off", () => lights.forEach(light => light.auto(false)));
  const closed = rule("blinds-closed", () => room.blinds.close());
  const bright = rule("bright-lights", () => {
    for (const light of lights) light.set({ power: "on", level: "100%" });
  });

  const base = scene("Default", normal);
  const dark = scene("Dark", [base, off]);
  scene("Blackout", [dark, closed]);
  scene("Bright", [base, bright]);
});
