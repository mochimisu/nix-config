import { defineRules } from "matter-layer/rules";
import cars from "./rooms/cars.devices";
import office from "./rooms/office";
import bathroom from "./rooms/mbr-bathroom.rules";
import bedroom from "./rooms/mbr.rules";
import smallRooms from "./rooms/small-rooms";

export default defineRules([cars, office, bathroom, bedroom, smallRooms], { latitude: 45.5152 });
