import { any, defineRoom, signal, state } from "matter-layer/rules";
import { fp300, haEnvironmentSensor, innovelli, matterSwitch, ms605Presence, myggbett } from "matter-layer/presets";
import { doorPulse } from "./door";

export default defineRoom("mbrBathroom", key => {
  const main = innovelli(key("main"), {
    commandTimeoutMs: 30_000,
    useLevelForOn: true,
  });
  const mirror = innovelli(key("mirror"));
  const warm = innovelli(key("warm"), {
    on: { level: "40%" },
  });
  const toiletLight = innovelli(key("toiletLight"));
  const toiletFan = innovelli(key("toiletFan"));
  const fan = innovelli(key("fan"));
  const showerLight = innovelli(key("shower"));
  const dehumidifier = matterSwitch(key("dehumidifier"), { endpoint: 2, displayName: "Dehumidifier" });
  const environment = haEnvironmentSensor(key("environment"), {
    humidity: {
      label: "Humidity",
      uniqueId: "8CEDE1B2EE0C_humidity_level",
      unit: "%",
    },
    temperature: {
      label: "Temp",
      uniqueId: "8CEDE1B2EE0C_temperature_level",
      unit: "°",
    },
  });
  const mainPresence = fp300(key("mainPresence"));
  const toilet = ms605Presence(key("toiletPresence"));
  const shower = ms605Presence(key("showerPresence"));
  const door = myggbett(key("door"));
  const recentEntry = doorPulse(door);

  const humidity = signal(() => {
    // Home Assistant retains its last sample during a disconnect.
    const preferred = environment.availability === "offline" ? undefined : environment.humidity;
    // Give the preferred provider its first attempt to connect. A partial
    // inventory must not reset a dry interval or latch a new request.
    return preferred ?? (state.starting() ? undefined : mainPresence.humidity);
  });
  const toiletPresence = signal(() => toilet.presence);
  const showerPresence = signal(() => shower.presence);
  const daytime = signal(() => state.timeBetween("6:00", "20:00"));
  const morning = signal(() => state.timeBetween("6:00", "11:00"));

  const presence = signal(() =>
    any(
      mainPresence.presence,
      toiletPresence.read(),
      showerPresence.read(),
      recentEntry.read(),
    ),
  );
  return {
    main, mirror, warm, toiletLight, toiletFan, fan, showerLight, dehumidifier,
    environment, mainPresence, toilet, shower, door, recentEntry,
    humidity, toiletPresence, showerPresence, daytime, morning, presence,
  };
});
