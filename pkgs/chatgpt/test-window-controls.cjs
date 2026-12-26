// Exercise the actual patched upstream methods, without launching a user profile.
const assert = require('node:assert/strict');
const vm = require('node:vm');
const source = require('node:fs').readFileSync(0, 'utf8');
function between(start, end) {
  assert.equal(source.split(start).length, 2, `unique start: ${start}`);
  const tail = source.slice(source.indexOf(start));
  assert.ok(tail.includes(end), `end: ${end}`);
  return tail.slice(0, tail.indexOf(end));
}
const ensure = between('async ensureWindow(e){', 'refreshNativeActiveAppearance(e){');
const present = between('shouldPresentWindow(){', 'updateRendererActivity(){');
const initial = between('let tR=ta.deepLinks.isWakeOnlyLaunch()', ',eg("startup window created"');
const fallback = between('let tY=tR;', ',ev.add((d=');
(async () => {
  assert.ok(!source.includes('codexNixDisableMini'), 'no injected Mini suppression');
  const manager = vm.runInNewContext(`({${ensure},${present}})`, {
    fV: {$: w => w != null && !w.isDestroyed()},
  });
  let created = 0;
  const window = {isDestroyed: () => false};
  Object.assign(manager, {
    petOpenIntent: false,
    realtimeController: {prepareForWindowCreation() {}},
    createWindow: async () => { created++; return window; },
  });
  assert.equal(await manager.ensureWindow(0), window, 'native overlay allocation preserved');
  assert.equal(created, 1);
  assert.equal(manager.shouldPresentWindow(), false, 'native hidden preference respected');
  manager.petOpenIntent = true;
  assert.equal(manager.shouldPresentWindow(), true, 'native Show pet remains available');
  for (const hidden of [false, true]) {
    for (const background of [false, true]) {
      for (const isInitial of [true, false]) {
        const creations = [], reveals = [];
        const window = {once() {}, isDestroyed: () => false};
        const launch = {shouldShowPrimaryWindow: !background};
        const code = isInitial ? initial + ';return tR;' : fallback + ';return tY;';
        const result = await vm.runInNewContext(`(async()=>{${code}})()`, {
          codexNixStartHidden: hidden, V: launch, fV: {$: w => w != null && !w.isDestroyed()},
          ta: {deepLinks: {isWakeOnlyLaunch: () => false}}, eV: false,
          eq: {
            ensureWindow: async options => { creations.push(options.background); return window; },
            windowManager: {
              getPersistenceWindowId: () => "primary",
              whenReadyToShow: (w, callback) => callback(),
            },
          },
          tl: w => reveals.push(w), to: false, eW: {handleInitialWindowVisible() {}},
          tR: null, tu: null, td: () => undefined, er: {reach() {}},
        });
        assert.equal(result, window);
        assert.deepEqual(creations, [isInitial || hidden || background]);
        assert.equal(reveals.length, hidden || background ? 0 : 1);
        if (isInitial) {
          launch.shouldShowPrimaryWindow = true;
          launch.onInteractiveLaunch();
          assert.equal(reveals.at(-1), window, 'interactive reopen reveals initial window');
        }
      }
    }
  }
  console.log('Window controls: actual hidden startup and native overlay methods passed');
})().catch(error => { console.error(error); process.exitCode = 1; });
