// Entity IDs of the Ovum heat pump, the WP-Steuerung ESP and the FoxESS inverter.

const E = "sensor.ess_1_";

export const GRID = {
  mode: `${E}grid_mode`,
  /** Negative while importing. */
  power: `${E}meter1_active_power_total`,
  imported: `${E}energy_consumed_total`,
  exported: `${E}feeder_network_energy_total`,
  outageLast: `${E}grid_outage_last`,
  outageMinutes: `${E}grid_outage_duration`,
} as const;

export const BATTERY = {
  soc: `${E}bms1_state_of_charge`,
  /** Negative while charging. */
  power: `${E}battery_power_total`,
  remaining: `${E}battery_time_remaining`,
  toFull: `${E}battery_time_to_full`,
} as const;

export const HOUSE_ENERGY = `${E}load_energy_total`;

export const OUTDOOR = "sensor.ovum_outdoor_temperature";

export const HEAT_PUMP = {
  status: "sensor.ovum_status",
  demand: "sensor.ovum_demand",
  powerInput: "sensor.ovum_electrical_power",
  heatOutput: "sensor.ovum_heat_output",
  cop: "sensor.ovum_cop",
  condenserIn: "sensor.ovum_condenser_inlet",
  condenserOut: "sensor.ovum_condenser_outlet",
  runtime: "sensor.ovum_compressor_runtime",
  pvStatus: "select.ovum_ems_pv_status",
  /** Whether the Ovum lets PV raise hot water and heating; see PV_RELEASE. */
  pvReleaseHotWater: "sensor.ovum_pv_release_heat_pump_hot_water",
  pvReleaseHeating: "sensor.ovum_pv_release_heat_pump_heating",
} as const;

/** Short labels for the Ovum's PV release states. */
export const PV_RELEASE: Record<string, string> = {
  not_configured: "aus",
  disabled: "aus",
  waiting: "wartet",
  released: "frei",
  no_demand: "kein Bedarf",
  too_warm: "zu warm",
  serving: "läuft",
};

export const EMS = {
  enabled: "switch.ovum_pv_surplus",
  state: "sensor.ovum_ems_state",
  /** Watts. */
  target: "number.ovum_ems_target_power",
} as const;

export const TANK = {
  hotWaterTop: "sensor.ovum_hot_water_top",
  hotWaterBottom: "sensor.ovum_hot_water_bottom",
  hotWaterTargetActive: "sensor.ovum_hot_water_active_target",
  bufferTop: "sensor.ovum_buffer_top",
  bufferBottom: "sensor.ovum_buffer_bottom",
  bufferTargetActive: "sensor.ovum_buffer_active_target",
  hotWater: "select.ovum_hot_water",
  hotWaterTarget: "number.ovum_hot_water_target",
  hotWaterTargetPv: "number.ovum_hot_water_target_with_pv",
  bufferTargetPv: "number.ovum_buffer_target_with_pv",
  hotWaterDemand: "sensor.ovum_hot_water_demand",
  bufferCharge: "sensor.ovum_buffer_charge",
  circulation: "sensor.ovum_circulation_temperature",
  circulationPump: "binary_sensor.ovum_circulation_pump",
} as const;

export const ROD = {
  power: "sensor.wp_steuerung_heizstab_leistung",
  temperature: "sensor.wp_steuerung_heizstab_temperatur",
  level: "sensor.wp_steuerung_heizstab_leistungsstufe",
  mode: "select.wp_steuerung_heizstab_modus",
  demand: "binary_sensor.wp_steuerung_heizstab_anforderung",
  boost: "button.wp_steuerung_heizstab_boost",
  boostActive: "binary_sensor.wp_steuerung_heizstab_boost_aktiv",
  fault: "binary_sensor.wp_steuerung_heizstab_storung",
  energy: "sensor.wp_steuerung_heizstab_energie",
  /** kW the PV surplus regulation asks for, honoured in mode Auto. */
  pvPower: "number.wp_steuerung_heizstab_pv_leistung",
} as const;

/** Sensus PolluStat heat meter of a circuit, read over M-Bus by the waermemengenzaehler ESP. */
export interface HeatMeter {
  power: string;
  powerMax: string;
  volumeFlow: string;
  volumeFlowMax: string;
  supplyTemp: string;
  returnTemp: string;
  spread: string;
  energy: string;
  volume: string;
  fault: string;
}

export interface Circuit {
  key: `hk${1 | 2 | 3}`;
  label: string;
  name: string;
  flow: string;
  flowTarget: string;
  room: string;
  roomTarget: string;
  mode: string;
  pvRaise: string;
  pvLower: string;
  heatingLimit: string;
  holiday: string;
  holidayFlow: string;
  fixedMode: string;
  fixedFlow: string;
  meter: HeatMeter;
}

function heatMeter(key: Circuit["key"]): HeatMeter {
  const id = (name: string) => `sensor.${key}_${name}`;
  return {
    power: id("leistung"),
    powerMax: id("leistung_maximum"),
    volumeFlow: id("durchfluss"),
    volumeFlowMax: id("durchfluss_maximum"),
    supplyTemp: id("vorlauf"),
    returnTemp: id("rucklauf"),
    spread: id("spreizung"),
    energy: id("energie"),
    volume: id("volumen"),
    fault: `binary_sensor.${key}_storung`,
  };
}

function circuit(number: 1 | 2 | 3, name: string): Circuit {
  const id = (domain: string, key: string) => `${domain}.ovum_heating_circuit_${number}_${key}`;
  return {
    key: `hk${number}`,
    label: `HK${number}`,
    name,
    flow: id("sensor", "flow_temperature"),
    flowTarget: id("sensor", "flow_target"),
    room: id("sensor", "room_temperature"),
    roomTarget: id("number", "room_target"),
    mode: id("select", "mode"),
    pvRaise: id("number", "pv_raise"),
    pvLower: id("number", "pv_reduction"),
    heatingLimit: id("number", "heating_limit"),
    holiday: id("select", "holiday"),
    holidayFlow: id("number", "holiday_flow"),
    fixedMode: id("select", "fixed_mode"),
    fixedFlow: id("number", "fixed_flow"),
    meter: heatMeter(`hk${number}`),
  };
}

export const CIRCUITS: readonly Circuit[] = [circuit(1, "Löwenzahn"), circuit(2, "Rosenrot"), circuit(3, "Haus")];
