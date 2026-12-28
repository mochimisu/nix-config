import { pulse, signal } from "matter-layer/rules";

// Observe the contact independently of motion sensor availability.
// A new baseline isn't an edge, and a restart only keeps the remainder.
export function doorPulse(door: { readonly open: boolean | undefined }) {
  return signal(() => pulse(door.open, { for: "15s", key: { id: "door", resumeFor: "15s" } }));
}
