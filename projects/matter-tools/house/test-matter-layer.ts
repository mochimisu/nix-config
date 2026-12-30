// Run from the Matter Layer checkout with node --import tsx --test PATH/TO/THIS/FILE.
import assert from "node:assert/strict";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { test, type TestContext } from "node:test";
import { setImmediate as flushCommands } from "node:timers/promises";
import { fileURLToPath } from "node:url";
import { MatterLayerRuntime, RoomApi, type ProviderAdapter } from "matter-layer";
import { loadRulesModule } from "matter-layer/loader";

const rules = new URL("../../../machines/gaia/services/matter-layer/rules.ts", import.meta.url);

async function simulate(t: TestContext, provider?: ProviderAdapter) {
  let now = new Date(2026, 5, 10, 12).getTime();
  t.mock.method(Date, "now", () => now);
  const runtime = new MatterLayerRuntime({ dryRun: true });
  if (provider) runtime.registerProvider(provider);
  t.after(() => runtime.stop());
  runtime.loadModules(await loadRulesModule(fileURLToPath(rules)));
  await runtime.start();
  return {
    runtime,
    api: new RoomApi(runtime),
    advance(ms: number) { now += ms; runtime.flushDue(); },
    report(source: string, value: number | boolean | string | undefined) {
      assert(runtime.sources.has(source), source);
      runtime.updateSource({ source, value, observedAt: now, provider: "fake" });
    },
  };
}

test("dry air releases the shared fan while occupancy can still hold it on", async t => {
  const { runtime, api, report, advance } = await simulate(t);
  const fan = "mbrBathroom.toiletFan";
  const humidity = (value: number) => report("mbrBathroom.environment.humidity", value);
  const occupied = (value: boolean) => report("mbrBathroom.toiletPresence.presence", value);
  const owner = () => api.device(fan).winners.power.writer;
  const power = () => api.device(fan).desired?.power;
  const indicator = () => api.device(fan + ".endpoint.6.statusLed").desired;

  humidity(45);
  occupied(true);
  advance(119_999);
  assert.equal(power(), "off");
  advance(1);
  assert.equal(power(), "on");
  assert.equal(owner(), "mbrBathroom.delayed-toilet-fan");
  assert.equal(indicator()?.level, "50%");
  occupied(false);
  advance(299_999);
  assert.equal(power(), "on");
  advance(1);
  assert.equal(power(), "off");
  assert.equal(api.device(fan).winners.power.layer, "default");
  assert.deepEqual(indicator(), { power: "on", color: "green", level: "2%" });

  humidity(75);
  assert.equal(owner(), "mbrBathroom.humidity-control");
  humidity(45);
  advance(479_999);
  occupied(true);
  advance(120_000);
  assert.equal(owner(), "mbrBathroom.humidity-control");
  advance(1);
  assert.equal(owner(), "mbrBathroom.delayed-toilet-fan");
  runtime.dispatchEvent(fan + ".paddle.down.singlePress");
  assert.equal(power(), "off");
  assert.equal(owner(), "manual");
  assert.deepEqual(indicator(), { power: "on", color: "purple", level: "10%" });
  advance(30 * 60_000);
  assert.equal(power(), "on");
  assert.equal(owner(), "mbrBathroom.delayed-toilet-fan");
});

test("a late wake preserves the bathroom occupancy hold from the actual expiry", async t => {
  const { runtime, api, report, advance } = await simulate(t);
  const source = "mbrBathroom.toiletPresence.presence";
  const fan = () => api.device("mbrBathroom.toiletFan");
  report("mbrBathroom.environment.humidity", 45);
  report(source, false);
  runtime.setSourceOverride(source, true, { ttl: "121s" });
  advance(121_001);
  assert.equal(fan().desired?.power, "on");
  assert.equal(fan().winners.power.writer, "mbrBathroom.delayed-toilet-fan");
  advance(299_998);
  assert.equal(fan().desired?.power, "on");
  advance(1);
  assert.equal(fan().desired?.power, "off");
});

test("live fan settings reuse elapsed occupancy and dry intervals", async t => {
  const { runtime, api, report, advance } = await simulate(t);
  const delay = "mbrBathroom.delayed-toilet-fan";
  const humidity = "mbrBathroom.humidity-control";
  const fan = () => api.device("mbrBathroom.toiletFan");

  report("mbrBathroom.toiletPresence.presence", true);
  advance(65_000);
  assert.equal(fan().desired?.power, "off");
  runtime.updateRule(delay, { values: { occupancyDelay: "1m" } });
  assert.equal(fan().winners.power.writer, delay);
  report("mbrBathroom.toiletPresence.presence", false);
  advance(45_000);
  assert.equal(fan().desired?.power, "on");
  runtime.updateRule(delay, { values: { runOn: "30s" } });
  assert.equal(fan().desired?.power, "off");

  report("mbrBathroom.environment.humidity", 65);
  assert.equal(fan().desired?.power, "off");
  assert.throws(() => runtime.updateRule(humidity, { values: { startAbove: 49 } }));
  runtime.updateRule(humidity, { values: { startAbove: 60 } });
  assert.equal(fan().winners.power.writer, humidity);
  const runs = runtime.rules.get(humidity)!.runs;
  for (let i = 0; i < 100; i++) report("mbrBathroom.environment.humidity", 62 + i % 8);
  assert.equal(runtime.rules.get(humidity)!.runs, runs);
  report("mbrBathroom.environment.humidity", 45);
  advance(60_000);
  assert.equal(fan().desired?.power, "on");
  runtime.updateRule(humidity, { values: { dryFor: "45s" } });
  assert.equal(fan().desired?.power, "off");
});

test("office ignores redundant lux updates but always captures the door opening", async t => {
  const { runtime, report, advance } = await simulate(t);
  const dark = runtime.signals.get("office.dark")!;
  const presence = runtime.signals.get("office.presence")!;
  report("office.presence.presence", false);
  report("office.presenceFar.presence", false);
  const idle = dark.registration.runs;
  for (let i = 0; i < 100; i++) report("office.presence.lux", i % 2 ? 150 : 100);
  assert.equal(dark.registration.runs, idle);
  report("office.presence.presence", true);
  report("office.presence.lux", 35);
  assert.equal(dark.peek(), true);
  const before = dark.registration.runs;
  report("office.presenceFar.lux", 190);
  assert.equal(dark.registration.runs, before);
  report("office.presence.lux", 160);
  assert(dark.registration.deps.has("office.presenceFar.lux"));
  report("office.presenceFar.lux", 35);
  assert.equal(dark.peek(), true);

  report("office.door.open", false);
  report("office.door.open", true);
  report("office.presence.presence", false);
  advance(14_999);
  assert.equal(presence.peek(), true);
  advance(1);
  assert.equal(presence.peek(), false);
  const asleep = dark.registration.runs;
  report("office.presenceFar.lux", 190);
  report("office.presence.lux", 100);
  assert.equal(dark.registration.runs, asleep);
  assert.equal(dark.registration.initialized, false);
});

test("a cached zero lux reading cannot keep the main office light on in daylight", async t => {
  const { runtime, api, report } = await simulate(t);
  const main = () => api.device("office.light").desired?.power;
  const cachedZero = () => runtime.updateSource({
    source: "office.presence.lux", value: 0, observedAt: Date.now(), provider: "matter",
    baseline: true, markUpdated: false,
  });
  cachedZero();
  report("office.presenceFar.lux", 342);
  report("office.presenceFar.presence", true);
  assert.equal(main(), "off");
  for (const lamp of ["floorLamp", "deskLight1", "deskLight2"]) {
    assert.equal(api.device("office." + lamp).desired?.power, "on");
  }
  report("office.presence.lux", 0);
  assert.equal(main(), "on");
  cachedZero();
  assert.equal(main(), "off");
  report("office.presenceFar.lux", 119);
  assert.equal(main(), "on");
  report("office.presenceFar.lux", 120);
  assert.equal(main(), "off");
});

test("the office paddle keeps the selected brightness for 30 minutes while the room keeps tracking daylight", async t => {
  const { runtime, api, report, advance } = await simulate(t);
  const light = () => api.device("office.light");
  report("office.presence.presence", true);
  report("office.presence.lux", 35);
  report("office.presenceFar.lux", 220);
  assert.deepEqual(light().desired, { power: "on", level: "15%" });
  const releasedAt = Date.now();
  advance(200);
  assert(runtime.dispatchEvent("office.light.paddle.up.dim", { releasedAt, level: 173 }));
  assert.deepEqual(light().desired, { power: "on", level: 173 });
  assert.equal(light().winners.level.control?.kind, "device");
  assert.equal(light().winners.power.event, "office.light.paddle.up.dim");
  assert.equal(api.device("office.light.endpoint.6.statusLed").desired?.color, "purple");
  assert.equal(runtime.actionsFor("mbrBathroom.fan.paddle.up.dim").length, 0);
  report("office.presence.lux", 220);
  advance(30 * 60_000 - 201);
  assert.equal(light().desired?.level, 173);
  advance(1);
  assert.deepEqual(light().desired, { power: "off" });
  assert.equal(light().winners.power.writer, "office.normal-lights");
});

test("camera metrics distinguish a text label, counts and an unavailable feed", async t => {
  const { api, report } = await simulate(t);
  const readings = (area: string) => api.device("cars." + area).display.metrics?.map(metric => metric.value);
  report("cars.garage.cars", "None");
  report("cars.driveway.cars", "Car A");
  report("cars.driveway.vehicleCount", 2);
  report("cars.driveway.unknownCount", 1);
  assert.deepEqual(readings("garage"), ["None"]);
  assert.deepEqual(readings("driveway"), ["Car A", 2, 1]);
  report("cars.driveway.cars", undefined);
  assert.deepEqual(readings("driveway"), [undefined, 2, 1]);
});

test("an opening during occupancy still lights the bathroom for exactly 15 seconds", async t => {
  const { api, report, advance } = await simulate(t);
  const lit = () => api.device("mbrBathroom.main").desired?.power;
  report("mbrBathroom.door.open", false);
  report("mbrBathroom.showerPresence.presence", true);
  report("mbrBathroom.door.open", true);
  report("mbrBathroom.showerPresence.presence", false);
  advance(14_999);
  assert.equal(lit(), "on");
  advance(1);
  assert.equal(lit(), "off");
});

test("bathroom uses local humidity only while the preferred sensor is missing", async t => {
  const { api, report } = await simulate(t);
  const power = () => api.device("mbrBathroom.dehumidifier").desired?.power;
  report("mbrBathroom.environment.humidity", 42);
  report("mbrBathroom.mainPresence.humidity", 75);
  assert.equal(power(), "off");
  report("mbrBathroom.environment.humidity", undefined);
  assert.equal(power(), "on");
});

test("a disconnected humidity feed yields to the local sensor until it reconnects", async t => {
  let online = true;
  const { runtime, api, report, advance } = await simulate(t, { name: "ha", availability: () => online ? "online" : "offline" });
  const power = () => api.device("mbrBathroom.dehumidifier").desired?.power;
  report("mbrBathroom.environment.humidity", 42);
  report("mbrBathroom.mainPresence.humidity", 80);
  assert.equal(power(), "off");
  online = false;
  runtime.notifyProviderChanged("ha");
  assert.equal(power(), "on");
  online = true;
  runtime.notifyProviderChanged("ha");
  advance(599_999);
  assert.equal(power(), "on");
  advance(1);
  assert.equal(power(), "off");
});

test("dry air and a sensor outage must each last a full interval to clear ventilation", async t => {
  const { api, report, advance } = await simulate(t);
  const humidity = (value?: number) => report("mbrBathroom.environment.humidity", value);
  const power = () => api.device("mbrBathroom.dehumidifier").desired?.power;
  humidity(75);
  humidity(45);
  advance(599_999);
  humidity(undefined);
  advance(1_000);
  assert.equal(power(), "on");
  humidity(45);
  advance(599_999);
  assert.equal(power(), "on");
  advance(1);
  assert.equal(power(), "off");

  humidity(75);
  humidity(undefined);
  advance(599_999);
  assert.equal(power(), "on");
  advance(1);
  assert.equal(power(), "off");
});

test("both bedroom remotes share one group and indicator", async t => {
  const { runtime, api, report, advance } = await simulate(t);
  const indicator = () => api.device("mbr.blindsStatus").desired;
  const blinds = ["mbr.doorBlindsLeft", "mbr.doorBlindsRight", "mbr.windowBlinds"];
  report("mbr.bedLeft.presence", true);
  assert.equal(api.device("mbr.bedLight").desired?.power, "on");
  assert.equal(indicator()?.power, "off");
  runtime.dispatchEvent("mbr.blindsRemote.button.2.initialPress");
  for (const id of blinds) assert.equal(api.device(id).desired?.position, "closed");
  assert.deepEqual(indicator(), { power: "on", color: "purple", level: 2 });
  advance(2_200);
  runtime.dispatchEvent("mbr.blindsRemote2.button.2.initialPress");
  for (const id of blinds) assert.equal(api.device(id).desired?.position, "open");
  assert.equal(indicator()?.power, "off");
});

test("blinds can finish their observed trips without a second move", async t => {
  t.mock.timers.enable({ apis: ["setTimeout"] });
  const window = "guestBedroom.windowBlinds", door = "guestBedroom.doorBlinds", office = "office.blinds";
  const left = "mbr.doorBlindsLeft", right = "mbr.doorBlindsRight", bedroomWindow = "mbr.windowBlinds";
  const sends: string[] = [];
  const { runtime, api, report, advance } = await simulate(t, {
    name: "matter",
    async apply(command) {
      if (command.state?.position) sends.push(command.target);
      return { command, ok: true, dryRun: true, provider: "matter", appliedAt: Date.now() };
    },
  });
  async function elapse(ms: number) {
    await flushCommands();
    advance(ms);
    t.mock.timers.tick(ms);
    await flushCommands();
  }
  async function travel(group: string[], position: number, arrivals: [target: string, afterMs: number][]) {
    await flushCommands();
    assert.deepEqual(sends.splice(0).sort(), [...group].sort());
    let elapsed = 0;
    for (const [id, at] of arrivals) {
      await elapse(at - elapsed);
      assert.deepEqual(sends, []);
      report(id + ".position", position);
      assert.equal(api.device(id).delivery?.confirmed, true);
      elapsed = at;
    }
  }
  for (const key of [window, door, office, left, right]) report(key + ".position", 0);
  report(bedroomWindow + ".position", 70);
  await flushCommands();
  sends.length = 0;
  report(window + ".position", 100); // Closing the window also closes the door.
  await travel([door, window], 100, [[door, 9_842]]);
  await elapse(120_000);
  report(door + ".position", 0); // Opening the door also opens the slower window.
  await travel([door, window], 0, [[window, 21_563]]);
  runtime.dispatchEvent("office.blindsRemote.button.2.initialPress");
  await travel([office], 100, [[office, 34_234]]);
  runtime.dispatchEvent("mbr.blindsRemote.button.2.initialPress");
  await travel([left, right, bedroomWindow], 100, [
    [bedroomWindow, 8_725],
    [left, 35_750],
    [right, 35_786],
  ]);
  await elapse(60_000);
  assert.deepEqual(sends, []);
});

test("the bedroom window blind stays open at its configured 70% position without repeated commands", async t => {
  const { runtime, api, report, advance } = await simulate(t);
  const blind = "mbr.windowBlinds";
  runtime.setWebOverride(blind, { position: "open" });
  report(blind + ".position", 70);
  const position = api.device(blind).delivery?.fields.position;
  assert.equal(position?.expected, 70);
  assert.equal(position?.status, "matches");
  await flushCommands();
  let sends = 0;
  runtime.onEvent(event => {
    if (event.type === "command" && event.result.command.target === blind) sends++;
  });
  for (let i = 0; i < 10; i++) {
    advance(60_000);
    report(blind + ".position", 70);
  }
  advance(290 * 60_000); // The 17:00 close schedule is still masked by the override.
  await flushCommands();
  assert.equal(sends, 0);
  assert.equal(api.device(blind).desired?.position, "open");
  runtime.withdrawOpinion(blind);
  await flushCommands();
  assert.equal(api.device(blind).desired?.position, "closed");
  assert.equal(sends, 1);
});

test("the bedroom indicator subscribes to override ownership, independent of position", async t => {
  const { runtime, api } = await simulate(t);
  const blind = "mbr.doorBlindsLeft";
  const status = runtime.signals.get("mbr.blindsOverrideActive")!;
  const before = status.registration.runs!;
  for (let i = 0; i < 100; i++) {
    runtime.setClientOpinion(blind, "phone", { position: i % 2 === 0 ? "open" : "closed" });
  }
  assert.equal(api.device("mbr.blindsStatus").desired?.color, "purple");
  runtime.withdrawOpinion(blind, "phone");
  assert.equal(api.device("mbr.blindsStatus").desired?.power, "off");
  assert.equal(status.registration.runs, before + 2);
});

// Exercise an actual database across fresh runtime instances. Providers
// supply only the readings available at the time of each boot.
async function restarting(t: TestContext) {
  type Reading = number | boolean;
  type Samples = Reading | [Reading, ...(Reading | undefined)[]];
  const dir = mkdtempSync(join(tmpdir(), "house-restart-"));
  const house = await loadRulesModule(fileURLToPath(rules));
  let now = new Date(2026, 5, 10, 12).getTime();
  let runtime: MatterLayerRuntime | undefined;
  t.mock.method(Date, "now", () => now);
  t.after(() => {
    runtime?.stop();
    rmSync(dir, { recursive: true });
  });
  return {
    async boot(gap: number, readings: Record<string, Samples>, preferredFirst = false) {
      runtime?.stop();
      now += gap;
      const home = runtime = new MatterLayerRuntime({ dryRun: true, overrideDbPath: join(dir, "house.sqlite") });
      home.loadModules(house);
      const providers = ["matter", "ha"] as const;
      for (const name of preferredFirst ? [...providers].reverse() : providers) home.registerProvider({
        name,
        availability: () => "online",
        start(adapter) {
          for (const [source, value] of Object.entries(readings)) {
            assert(home.sources.has(source), source);
            if (home.sources.get(source)!.binding.provider !== name) continue;
            const [first, ...rest] = Array.isArray(value) ? value : [value];
            adapter.updateSource({ source, value: first, observedAt: now, baseline: true, provider: name });
            for (const next of rest) {
              now += 1_000;
              adapter.updateSource({ source, value: next, observedAt: now, provider: name });
            }
          }
        },
      });
      await home.start();
      for (const rule of home.rules.values()) assert.equal(rule.lastError, undefined);
      for (const signal of home.signals.values()) assert.equal(signal.registration.lastError, undefined);
      return new RoomApi(home);
    },
    advance(ms: number) { now += ms; runtime!.flushDue(); },
    report(source: string, value: boolean | number | undefined) {
      runtime!.updateSource({ source, value, observedAt: now, provider: "fake" });
    },
  };
}

test("a restart preserves the two fan requests independently and keeps their original deadlines", async t => {
  const { boot, advance, report } = await restarting(t);
  const humidity = "mbrBathroom.environment.humidity";
  const occupied = "mbrBathroom.toiletPresence.presence";
  const fan = "mbrBathroom.toiletFan";
  const dry = { [humidity]: 47 };
  const present = { ...dry, [occupied]: true };
  await boot(0, { [humidity]: 77 });
  report(humidity, 47);
  advance(420_000);
  report(occupied, true);
  advance(65_000);
  let api = await boot(20_000, present);
  const owner = () => api.device(fan).winners.power.writer;
  assert.equal(owner(), "mbrBathroom.humidity-control");
  advance(94_999);
  assert.equal(owner(), "mbrBathroom.humidity-control");
  advance(1);
  assert.equal(owner(), "mbrBathroom.delayed-toilet-fan");
  assert.equal(api.device("mbrBathroom.dehumidifier").desired?.power, "off");
  report(occupied, false);
  advance(210_000);
  api = await boot(20_000, { ...dry, [occupied]: false });
  advance(69_999);
  assert.equal(owner(), "mbrBathroom.delayed-toilet-fan");
  advance(1);
  assert.equal(api.device(fan).desired?.power, "off");
  assert.equal(api.device(fan + ".endpoint.6.statusLed").desired?.level, "2%");
});

test("the humidity latch survives a short gap, expires on missing readings and resets overnight", async t => {
  const { boot, advance, report } = await restarting(t);
  const source = "mbrBathroom.environment.humidity";
  const neutral = { [source]: 55 };
  await boot(0, { [source]: 80 });
  report(source, 55);
  let api = await boot(30_000, neutral);
  const power = () => api.device("mbrBathroom.dehumidifier").desired?.power;
  assert.equal(power(), "on");
  api = await boot(20_000, {});
  advance(450_000);
  api = await boot(20_000, {});
  advance(129_999);
  assert.equal(power(), "on");
  advance(1);
  assert.equal(power(), "off");
  report(source, 80);
  report(source, 55);
  assert.equal(power(), "on");
  api = await boot(19 * 3_600_000, neutral);
  assert.equal(power(), "off");
});

test("a reboot during a door pulse keeps the remainder without replaying an opening", async t => {
  const { boot, advance, report } = await restarting(t);
  const door = "office.door.open";
  await boot(0, { [door]: false });
  report(door, true);
  report(door, false);
  advance(6_000);
  const api = await boot(3_000, { [door]: true });
  const power = () => api.device("office.floorLamp").desired?.power;
  assert.equal(power(), "on");
  advance(5_999);
  assert.equal(power(), "on");
  advance(1);
  assert.equal(power(), "off");
});

test("a late humidity baseline confirms the original dry deadline without extending it", async t => {
  const { boot, advance, report } = await restarting(t);
  const source = "mbrBathroom.environment.humidity";
  await boot(0, { [source]: 77 });
  report(source, 45);
  advance(480_000);
  const api = await boot(1_000, {});
  const power = () => api.device("mbrBathroom.dehumidifier").desired?.power;
  assert.equal(power(), "on");
  advance(200);
  report(source, 45);
  advance(118_799);
  assert.equal(power(), "on");
  advance(1);
  assert.equal(power(), "off");
});

for (const preferredFirst of [false, true]) {
  test(`the preferred dry reading wins when ${preferredFirst ? "HA" : "Matter"} connects first`, async t => {
    const { boot, advance, report } = await restarting(t);
    const source = "mbrBathroom.environment.humidity";
    const fallback = "mbrBathroom.mainPresence.humidity";
    const dehumidifier = "mbrBathroom.dehumidifier";
    await boot(0, { [source]: 78 });
    report(source, 45);
    advance(480_000);
    const api = await boot(1_000, { [source]: 45, [fallback]: 80 }, preferredFirst);
    const power = () => api.device(dehumidifier).desired?.power;
    advance(118_999);
    assert.equal(power(), "on");
    advance(1);
    assert.equal(power(), "off");
    const local = await boot(1_000, { [fallback]: 80 });
    assert.equal(local.device(dehumidifier).desired?.power, "on");
  });
}

test("a humid reading followed by a neutral reading during startup sets the latch regardless of prior history", async t => {
  const { boot } = await restarting(t);
  const source = "mbrBathroom.environment.humidity";
  const power = (api: RoomApi) => api.device("mbrBathroom.dehumidifier").desired?.power;
  for (const previous of [60, 45]) {
    // The dry reading saves an interval, the neutral reading saves none.
    assert.equal(power(await boot(600_000, { [source]: previous })), "off");
    const restarted = await boot(600_000, { [source]: [80, 60] }, true);
    assert.equal(power(restarted), "on");
  }
});

for (const preferredFirst of [false, true]) {
  test(`an unrelated startup report cannot count as a humidity outage with ${preferredFirst ? "HA" : "Matter"} first`, async t => {
    const { boot, advance, report } = await restarting(t);
    const preferred = "mbrBathroom.environment.humidity";
    const fallback = "mbrBathroom.mainPresence.humidity";
    const motion = "mbrBathroom.showerPresence.presence";
    for (const healthy of [preferred, fallback, undefined]) {
      await boot(600_000, { [preferred]: 80 });
      report(preferred, undefined);
      advance(599_000);
      const restart = await boot(2_000, {
        ...(healthy && { [healthy]: 55 }),
        [motion]: [false, true],
      }, preferredFirst);
      assert.equal(restart.device("mbrBathroom.dehumidifier").desired?.power, healthy ? "on" : "off", healthy);
    }
  });
}

test("a door opening during discovery counts even while the motion sensors are connecting", async t => {
  const { boot, advance } = await restarting(t);
  const api = await boot(0, { "office.door.open": [false, true] });
  const power = () => api.device("office.floorLamp").desired?.power;
  assert.equal(power(), "on");
  advance(14_999);
  assert.equal(power(), "on");
  advance(1);
  assert.equal(power(), "off");
});

test("a brief loss of the preferred reading during startup cannot latch the fallback", async t => {
  const { boot } = await restarting(t);
  const api = await boot(0, {
    "mbrBathroom.mainPresence.humidity": 80,
    "mbrBathroom.environment.humidity": [55, undefined, 55],
  });
  assert.equal(api.device("mbrBathroom.dehumidifier").desired?.power, "off");
});
