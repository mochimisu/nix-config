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
    // Keep the bedroom indicator below 1%. The dimmer rounds "1%" to 3 of 254.
    room.blindsStatus.auto(room.blindsOverrideActive
      ? { power: "on", color: "purple", level: 2 }
      : false);
  });

  const defaultScene = scene("Default", [presenceBedLight, scheduledBlinds]);
  scene("Blackout", [defaultScene, blackoutBlinds]);
});
