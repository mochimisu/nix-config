import { defineRoom, defineRules, signal } from "matter-layer/rules";
import {
  bilresa, bindBilresaBlinds, fp300, innovelli, kajplats,
  ms605Presence, myggbett, smartwingsGroup,
} from "matter-layer/presets";

function occupancyLight<T extends { presence: boolean | undefined }>(name: string, sensor: (id: string) => T) {
  return defineRoom(name, key => {
    const light = innovelli(key("light"));
    const occupancy = sensor(key("presence"));
    // Keep the published room signal for existing clients.
    return { light, occupancy, presence: signal(() => occupancy.presence) };
  }, ({ room, rule }) => {
    rule("light", () => room.light.auto(room.presence));
  });
}

function remoteBlinds(name: string, members: string[], options?: { travelTime: string }) {
  return defineRoom(name, key => ({
    blindsRemote: bilresa(key("blindsRemote")),
    blinds: smartwingsGroup(members.map(key), options),
  }), ({ room }) => bindBilresaBlinds(room.blindsRemote, room.blinds));
}

const networkCloset = defineRoom("networkCloset", key => ({
  light: kajplats(key("light")),
  door: myggbett(key("door")),
}), ({ room, rule }) => {
  rule("light", () => room.light.auto(room.door.open));
});

export default defineRules([
  remoteBlinds("nursery", ["blinds"]),
  occupancyLight("pantry", ms605Presence),
  occupancyLight("upstairsBathroom", fp300),
  networkCloset,
  remoteBlinds("guestBedroom", ["windowBlinds", "doorBlinds"], { travelTime: "30s" }),
]);
