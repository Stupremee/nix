"""On and off states the controller reports."""

from collections.abc import Callable
from dataclasses import dataclass
from typing import override

from homeassistant.components.binary_sensor import (
    BinarySensorDeviceClass,
    BinarySensorEntity,
    BinarySensorEntityDescription,
)
from homeassistant.const import Platform
from homeassistant.core import HomeAssistant
from homeassistant.helpers.entity_platform import AddConfigEntryEntitiesCallback

from .coordinator import OvumConfigEntry, Snapshot
from .entity import OvumEntity
from .registers import CIRCULATION_PUMP

PARALLEL_UPDATES = 0


@dataclass(frozen=True, kw_only=True)
class OvumBinarySensorDescription(BinarySensorEntityDescription):
    """A binary sensor, and how to read it off a poll."""

    value_fn: Callable[[Snapshot], bool | None]


def _flag(data: Snapshot) -> bool | None:
    raw = data[CIRCULATION_PUMP]
    return None if raw is None else raw != 0


BINARY_SENSORS: tuple[OvumBinarySensorDescription, ...] = (
    OvumBinarySensorDescription(
        key="circulation_pump",
        translation_key="circulation_pump",
        device_class=BinarySensorDeviceClass.RUNNING,
        value_fn=_flag,
    ),
)


async def async_setup_entry(
    hass: HomeAssistant,
    entry: OvumConfigEntry,
    async_add_entities: AddConfigEntryEntitiesCallback,
) -> None:
    """Set up the Ovum binary sensors."""
    async_add_entities(
        OvumBinarySensor(entry.runtime_data, description)
        for description in BINARY_SENSORS
    )


class OvumBinarySensor(OvumEntity, BinarySensorEntity):
    """A flag read off the controller."""

    platform_domain = Platform.BINARY_SENSOR
    entity_description: OvumBinarySensorDescription

    @property
    @override
    def is_on(self) -> bool | None:
        """Return the flag from the last poll."""
        return self.entity_description.value_fn(self.coordinator.data)
