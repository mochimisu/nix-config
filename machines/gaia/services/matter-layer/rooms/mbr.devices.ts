import { any, defineRoom, signal } from "matter-layer/rules";
import {
  bilresa,
  matterLight,
  ms605Presence,
  myggbett,
  myggspray,
  nanoleafLight,
  smartwings,
  smartwingsGroup,
} from "matter-layer/presets";
import { doorPulse } from "./door";

export default defineRoom("mbr", key => {
  const bedLight = nanoleafLight(key("bedLight"), {
    on: { level: 2 },
  });
  const blindsRemote = bilresa(key("blindsRemote"));
  const blindsRemote2 = bilresa(key("blindsRemote2"));
  const doorBlinds = smartwingsGroup([
    key("doorBlindsLeft"),
    key("doorBlindsRight"),
  ], { travelTime: "45s" });
  const windowBlinds = smartwings(key("windowBlinds"), {
    openPosition: "70%",
    travelTime: "15s",
  });
  const blinds = smartwingsGroup([...doorBlinds.covers, windowBlinds]);
  const blindsStatus = matterLight(key("blindsStatus"), {
    vendor: "Brandon Wang",
    product: "Custom LED",
    color: {
      cluster: 768,
      endpoint: 1,
      mode: "xy",
      colors: {
        // The handmade LED's red/green output channels are swapped.
        purple: [14723, 21544],
      },
    },
  });
  const blindLayers = blinds.covers.map((blind) => blind.activeLayer());
  const blindsOverrideActive = signal(() =>
    blindLayers.some(({ layer }) => layer === "override" || layer === "webOverride"),
  );
  const door = myggbett(key("door"));
  const recentEntry = doorPulse(door);
  const occupancy = ms605Presence(key("presence2"));
  const bedLeft = myggspray(key("bedLeft"));
  const bedRight = myggspray(key("bedRight"));

  const presence = signal(() =>
    any(
      occupancy.presence,
      bedLeft.presence,
      bedRight.presence,
      recentEntry.read(),
    ),
  );
  return {
    bedLight, blindsRemote, blindsRemote2, doorBlinds, windowBlinds, blinds, blindsStatus, blindsOverrideActive,
    door, recentEntry, occupancy, bedLeft, bedRight, presence,
  };
});
