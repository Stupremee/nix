"""What every Ovum entity shares."""

from typing import ClassVar

from homeassistant.const import Platform
from homeassistant.helpers.entity import EntityDescription
from homeassistant.helpers.update_coordinator import CoordinatorEntity

from .const import DOMAIN
from .coordinator import OvumCoordinator


class OvumEntity(CoordinatorEntity[OvumCoordinator]):
    """An entity on the one Ovum device."""

    _attr_has_entity_name = True
    platform_domain: ClassVar[Platform]

    def __init__(
        self, coordinator: OvumCoordinator, description: EntityDescription
    ) -> None:
        """Initialize the entity."""
        super().__init__(coordinator)
        self.entity_description = description
        self._attr_unique_id = f"{DOMAIN}_{description.key}"
        self._attr_device_info = coordinator.device_info
        # English IDs like the first entities got, whatever the system
        # language. Only new entities take this; registered ones keep theirs.
        object_id = description.key.replace("circuit_", "heating_circuit_")
        self.entity_id = f"{self.platform_domain}.{DOMAIN}_{object_id}"
