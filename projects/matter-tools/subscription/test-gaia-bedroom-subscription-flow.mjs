import assert from "node:assert/strict";
import { setTimeout as delay } from "node:timers/promises";
import { Crypto, Entropy, Environment, Logger, MemoryStorageDriver, MockCrypto, MockStorageService, Network, NetworkSimulator, Seconds } from "@matter/general";
import "@matter/nodejs";
import { ServerNode } from "@matter/node";
import { ControllerBehavior } from "./node_modules/@matter/node/dist/esm/behavior/system/controller/ControllerBehavior.js";
import { OccupancySensingServer } from "@matter/node/behaviors/occupancy-sensing";
import { OccupancySensorDevice } from "@matter/node/devices/occupancy-sensor";
import { ClientStructure } from "./node_modules/@matter/node/dist/esm/node/client/ClientStructure.js";
import { InteractionClientMessenger } from "./node_modules/@matter/protocol/dist/esm/interaction/InteractionMessenger.js";
import { TlvReadRequest, TlvSubscribeRequest } from "@matter/types";
Logger.level = "fatal";
const simulatedNetwork = new NetworkSimulator();
const root = ServerNode.RootEndpoint.with(ControllerBehavior);
function virtualNode(index, options) {
  const id = "fixture" + index;
  const environment = new Environment(id);
  const crypto = MockCrypto(index);
  crypto.entropic = true;
  environment.set(Entropy, crypto);
  environment.set(Crypto, crypto);
  environment.set(Network, simulatedNetwork.addHost(index));
  const data = {};
  new MockStorageService(environment, () => new MemoryStorageDriver(data));
  return new ServerNode(root, {id, environment, ...options});
}
async function waitFor(test, message) {
  const until = Date.now() + 25000;
  while (!test()) {
    if (Date.now() > until) throw Error(message);
    await delay(100);
  }
}
const sizes = [];
const original = InteractionClientMessenger.prototype.send;
InteractionClientMessenger.prototype.send = function(type, payload, options) {
  if ((type === 2 || type === 3) && this.session.peerNodeId === 715n) {
    const schema = type === 2 ? TlvReadRequest : TlvSubscribeRequest;
    sizes.push({type, size: payload.length, filterCount: schema.decode(payload).dataVersionFilters?.length ?? 0});
  }
  return original.call(this,type,payload,options);
};
const controller = virtualNode(1, {controller: {adminFabricId: 1n}, commissioning: {enabled: false}});
const sensor = virtualNode(2, {});
try {
  const endpoint = await sensor.add(OccupancySensorDevice.with(OccupancySensingServer.with("PassiveInfrared")), {id: "presence"});
  await sensor.start();
  await controller.start();
  const {passcode, discriminator} = sensor.state.commissioning;
  await controller.peers.commission({passcode, discriminator, nodeId: 715n, timeout: Seconds(60)});
  const peer = [...controller.peers.commissioned][0];
  assert.equal(peer.state.commissioning.peerAddress.nodeId,715n);
  const readCache = () => peer.env.get(ClientStructure).endpointFor(endpoint.number)?.state.occupancySensing?.occupancy?.occupied;
  await waitFor(() => readCache() === false && sizes.length > 0, "initial occupancy missing");
  // Recreate the default subscription after the controller has cached the device.
  await peer.set({network: {autoSubscribe: false}});
  sizes.length = 0;
  await peer.set({network: {autoSubscribe: true}});
  await waitFor(() => sizes.some(s => s.type === 3), "warm-cache subscription missing");
  await endpoint.set({occupancySensing: {occupancy: {occupied: true}}});
  await waitFor(() => readCache() === true, "occupied update missing");
  await endpoint.set({occupancySensing: {occupancy: {occupied: false}}});
  await waitFor(() => readCache() === false, "clear update missing");
  assert(sizes.some(s => s.type === 2), "warm-cache bootstrap missing");
  if (process.argv[2] === "trial") assert(sizes.every(s => !s.filterCount && s.size <= 64));
  else assert(sizes.some(s => s.filterCount > 0));
  console.log("Virtual sensor commissioned; controller received occupied and clear through its default subscription.", sizes);
} finally {
  await controller.close();
  await sensor.close();
}
