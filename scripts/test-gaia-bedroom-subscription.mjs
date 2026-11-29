// Run inside Gaia's pinned Matter Server image with --network=none and no production mounts.
import assert from "node:assert/strict";
import { Environment, Lifecycle, Observable, Seconds } from "@matter/general";
import { ClientInteraction, PeerSet, PhysicalDeviceProperties } from "@matter/protocol";
import { TlvReadRequest, TlvSubscribeRequest } from "@matter/types";
import "@matter/nodejs";
import { NetworkClient } from "./node_modules/@matter/node/dist/esm/behavior/system/network/NetworkClient.js";
import { ClientNodeInteraction } from "./node_modules/@matter/node/dist/esm/node/client/ClientNodeInteraction.js";
import { ClientStructure } from "./node_modules/@matter/node/dist/esm/node/client/ClientStructure.js";

const trial = process.argv[2] === "trial";
const versions = Array.from({length: 32}, (_, i) => ({
  path: {endpointId: 1, clusterId: 1024 + i}, dataVersion: 0xe0000000 + i,
}));
let sent;
ClientInteraction.prototype.subscribe = async request => {
  sent = request;
  return { close() {} };
};
// The lab has no radio. Supply the same bounds for both encoder runs.
PhysicalDeviceProperties.subscriptionIntervalBoundsFor = () => ({
  minIntervalFloor: Seconds(1), maxIntervalCeiling: Seconds(60),
});

async function check(fabricIndex, nodeId, compact) {
  const env = new Environment("test", Environment.default);
  env.set(PeerSet, { for() { return { exchangeProvider: {} }; } });
  env.set(ClientStructure, {
    epoch: {}, changed: Observable(),
    injectVersionFilters(request) { return { ...request, dataVersionFilters: versions }; },
  });
  const node = {
    env, construction: {status: Lifecycle.Status.Active}, owner: {lifecycle: {isOnline: true, goingOffline: Observable()}},
    events: {commissioning: {peerAddress$Changed: Observable()}},
    lifecycle: {goingOffline: Observable(), online: Observable(), destroyed: Observable()},
    state: {commissioning: {peerAddress: {nodeId, fabricIndex}}},
  };
  node.interaction = new ClientNodeInteraction(node);
  const behavior = new NetworkClient();
  const trigger = Observable();
  let start;
  const overrides = {
    env: { get: () => node }, state: {autoSubscribe: true, maxEventNumber: 17n},
    internal: {runtime: {}, subscriptionChanges: {produce: f => f()}},
    events: {autoSubscribe$Changed: trigger},
    reactTo: (event, fn) => { if (event === trigger) start = () => fn.call(behavior); },
    asyncCallback: f => f,
  };
  for (const [name, value] of Object.entries(overrides)) Object.defineProperty(behavior, name, {value});
  behavior.initialize();
  await start();
  assert.equal(sent.bootstrapWithRead, true);
  for (const request of [sent, sent.refreshRequest(sent)]) {
    assert.deepEqual(request.attributeRequests, [{}]);
    assert.deepEqual(request.eventRequests, [{isUrgent: true}]);
    assert.deepEqual(request.eventFilters, [{eventMin: 18n}]);
    assert.equal(request.isFabricFiltered, true);
    assert.equal(request.keepSubscriptions, false);
    assert.equal(request.dataVersionFilters?.length ?? 0, compact ? 0 : versions.length);
    const wire = {...request, minIntervalFloorSeconds: 1, maxIntervalCeilingSeconds: 60};
    const sub = TlvSubscribeRequest.encode(wire);
    const read = TlvReadRequest.encode(wire);
    const decoded = TlvSubscribeRequest.decode(sub);
    assert.deepEqual(decoded.eventFilters, [{eventMin: 18}]);
    assert.equal(decoded.attributeRequests.length, 1);
    assert.equal(decoded.eventRequests.length, 1);
    assert.equal(decoded.dataVersionFilters?.length ?? 0, compact ? 0 : versions.length);
    if (compact) assert(sub.length <= 64 && read.length <= 64);
    else assert(sub.length > 500 && read.length > 500);
    if (request === sent) console.log(`fabric ${fabricIndex} peer ${nodeId}: bootstrap ${read.length} bytes, subscribe ${sub.length} bytes`);
  }
}
await check(1, 715n, trial);
await check(1, 700n, false);
await check(2, 715n, false);
