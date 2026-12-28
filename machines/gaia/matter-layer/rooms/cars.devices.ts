import { defineRoom } from "matter-layer/rules";
import { matterDevice } from "matter-layer/devices";

const camera = { provider: "ha", vendor: "Car Presence", product: "Camera Presence" } as const;

function cars(area: string) {
  return { property: "cars", label: "Cars", path: `sensor.cars_in_${area}`, valueType: "string" } as const;
}

// An unidentified vehicle and unavailable video are distinct readings.
export default defineRoom("cars", key => ({
  garage: matterDevice(key("garage"), {
    ...camera,
    displayName: "Cars in garage",
    metrics: [cars("garage")],
  }),
  driveway: matterDevice(key("driveway"), {
    ...camera,
    displayName: "Cars in driveway",
    metrics: [
      cars("driveway"),
      { property: "vehicleCount", label: "Vehicles detected", path: "sensor.driveway_vehicle_count", encoding: "ha-number" },
      { property: "unknownCount", label: "Unidentified vehicles", path: "sensor.driveway_unknown_vehicle_count", encoding: "ha-number" },
    ],
  }),
}));
