import { state } from "matter-layer/rules";
import bathroom from "./mbr-bathroom.devices";

// Keep the dry threshold fixed so the activation and release bands cannot overlap.
const dryBelow = 50;
// Bridge a brief service restart, never a night without observations.
const resume = (id: string) => ({ id, resumeFor: "5m" });

export default bathroom.withRules(({ room, rule, scene }) => {
  const normalLights = rule("normal-lights", () => {
    room.main.auto(room.presence && room.daytime);
    room.mirror.auto(room.presence && room.morning);
    room.warm.auto(room.presence && !room.daytime);
  });

  const toiletLight = rule("toilet-light", () => {
    if (!room.toiletPresence) return room.toiletLight.auto(false);
    room.toiletLight.auto(room.daytime ? true : { power: "on", level: "15%" });
  });

  const delayedToiletFan = rule("delayed-toilet-fan", {
    occupancyDelay: { type: "duration", default: "2m" },
    runOn: { type: "duration", default: "5m" },
  }, ({ occupancyDelay, runOn }) => {
    const occupiedLongEnough = state.wasTrueFor(room.toiletPresence, occupancyDelay, resume("occupied"));
    room.toiletFan.requestOn(state.within(occupiedLongEnough, runOn, resume("run-on")));
  });

  const humidityControl = rule("humidity-control", {
    startAbove: { type: "number", default: 70, min: dryBelow, max: 100, step: 1, unit: "%" },
    dryFor: { type: "duration", default: "10m" },
  }, ({ startAbove, dryFor }) => {
    const humidity = room.humidity ?? -Infinity;
    const measured = humidity >= 0;
    const activeWindow = state.timeBetween("6:00", "23:30");
    // Wait for the first reading after restart. During normal operation
    // a missing sample breaks the dry interval and starts its own timeout.
    const dry = state.wasTrueFor(measured ? humidity < dryBelow : undefined, dryFor, resume("dry"));
    const unavailable = state.wasTrueFor(!measured, dryFor, resume("unavailable"));
    const active = state.latch(
      resume("humidity"),
      activeWindow && humidity > startAbove,
      !activeWindow || dry || unavailable,
    );
    room.dehumidifier.auto(active);
    room.toiletFan.requestOn(active);
    room.fan.auto(active);
  });

  const presenceShowerLight = rule("presence-shower-light", () => room.showerLight.auto(room.showerPresence));
  function ventilate() {
    room.toiletFan.auto(true);
    room.fan.auto(true);
  }
  const forcedVentilation = rule("forced-ventilation", ventilate);
  const forcedDehumidification = rule("forced-dehumidification", () => {
    ventilate();
    room.dehumidifier.auto(true);
  });
  const lights = [room.main, room.mirror, room.warm, room.toiletLight, room.showerLight];
  const allLightsBright = rule("all-lights-bright", () => {
    for (const light of lights) light.auto(true);
  });

  const defaultScene = scene("Default", [
    normalLights,
    toiletLight,
    delayedToiletFan,
    humidityControl,
    presenceShowerLight,
  ]);
  scene("Ventilate", [defaultScene, forcedVentilation]);
  scene("Dehumidify", [defaultScene, forcedDehumidification]);
  scene("Bright", [defaultScene, allLightsBright]);
});
