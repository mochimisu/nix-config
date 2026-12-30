import { time } from "matter-layer/rules";
import { bindBilresaBlinds } from "matter-layer/presets";
import bedroom from "./mbr.devices";

export default bedroom.withRules(({ room, rule, scene }) => {
  bindBilresaBlinds(room.blindsRemote, room.blinds);
  bindBilresaBlinds(room.blindsRemote2, room.blinds);

  const presenceBedLight = rule("presence-bed-light", () => {
    room.bedLight.auto(room.presence);
  });
  const scheduledBlinds = rule("scheduled-blinds", () => {
    if (time.minuteBetween("8:00", "17:00")) {
      room.blinds.open();
    } else {
      room.blinds.close();
    }
  });
  const blackoutBlinds = rule("blackout-blinds", () => {
    room.blinds.close();
  });

  rule("blinds-status", () => {
    // Level 2 of 254 stays below 1%. Matter Layer rounds "1%" up to 3.
    room.blindsStatus.auto(room.blindsOverrideActive
      ? { power: "on", color: "purple", level: 2 }
      : false);
  });

  const defaultScene = scene("Default", [presenceBedLight, scheduledBlinds]);
  scene("Blackout", [defaultScene, blackoutBlinds]);
});
