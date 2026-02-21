import 'package:flutter/material.dart';
import 'package:ttd_timetable/src/rust/api/read_sav.dart';

class VehicleFilterState {
  final Set<VehType> selectedTypes;
  final Set<int> selectedOwners;
  final bool? hasTimetable;
  final bool? hasOrder;

  const VehicleFilterState({
    this.selectedTypes = const {},
    this.selectedOwners = const {},
    this.hasTimetable,
    this.hasOrder,
  });

  bool get isActive =>
      selectedTypes.isNotEmpty ||
      selectedOwners.isNotEmpty ||
      hasTimetable != null ||
      hasOrder != null;

  VehicleFilterState copyWith({
    Set<VehType>? selectedTypes,
    Set<int>? selectedOwners,
    bool? hasTimetable,
    bool? clearHasTimetable,
    bool? hasOrder,
    bool? clearHasOrder,
  }) {
    return VehicleFilterState(
      selectedTypes: selectedTypes ?? this.selectedTypes,
      selectedOwners: selectedOwners ?? this.selectedOwners,
      hasTimetable: clearHasTimetable == true
          ? null
          : (hasTimetable ?? this.hasTimetable),
      hasOrder: clearHasOrder == true ? null : (hasOrder ?? this.hasOrder),
    );
  }
}

class VehiclesViewerPage extends StatefulWidget {
  final SaveGame? saveGame;
  final String? filePath;

  const VehiclesViewerPage({
    super.key,
    required this.saveGame,
    required this.filePath,
  });

  @override
  State<VehiclesViewerPage> createState() => _VehiclesViewerPageState();
}

class _VehiclesViewerPageState extends State<VehiclesViewerPage> {
  int? _selectedVehicleId;
  VehicleFilterState _filter = const VehicleFilterState();

  void _selectVehicle(int vehicleId) {
    setState(() {
      _selectedVehicleId = vehicleId;
    });
  }

  void _updateFilter(VehicleFilterState newFilter) {
    setState(() {
      _filter = newFilter;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.saveGame == null) {
      return const Center(child: Text('Please load a save file first'));
    }

    return Row(
      children: [
        SizedBox(
          width: 320,
          child: VehicleListPanel(
            vehicles: widget.saveGame!.vehs,
            orderLists: widget.saveGame!.ordl,
            filter: _filter,
            onFilterChanged: _updateFilter,
            selectedId: _selectedVehicleId,
            onSelect: _selectVehicle,
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child:
              _selectedVehicleId != null &&
                  widget.saveGame!.vehs[_selectedVehicleId] != null
              ? VehicleDetailPanel(
                  vehicleId: _selectedVehicleId!,
                  vehicle: widget.saveGame!.vehs[_selectedVehicleId]!,
                  orderList: _getOrderList(
                    widget.saveGame!.vehs[_selectedVehicleId]!,
                  ),
                  ticksPerMinute: widget.saveGame!.pats.ticksPerMinute,
                )
              : const Center(child: Text('Select a vehicle to view details')),
        ),
      ],
    );
  }

  OrderList? _getOrderList(Vehicle vehicle) {
    if (vehicle.orderListIndex == null) {
      return null;
    }
    final index = vehicle.orderListIndex!.toInt();
    return widget.saveGame!.ordl[index];
  }
}

class VehicleListPanel extends StatefulWidget {
  final Map<int, Vehicle> vehicles;
  final Map<int, OrderList> orderLists;
  final VehicleFilterState filter;
  final void Function(VehicleFilterState) onFilterChanged;
  final int? selectedId;
  final void Function(int) onSelect;

  const VehicleListPanel({
    super.key,
    required this.vehicles,
    required this.orderLists,
    required this.filter,
    required this.onFilterChanged,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  State<VehicleListPanel> createState() => _VehicleListPanelState();
}

class _VehicleListPanelState extends State<VehicleListPanel> {
  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        VehicleFilterState localFilter = widget.filter;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return _FilterDialogContent(
              filter: localFilter,
              allOwners: _getAllOwners(),
              onFilterChanged: (newFilter) {
                localFilter = newFilter;
                setDialogState(() {});
              },
              onApply: () {
                widget.onFilterChanged(localFilter);
                Navigator.of(dialogContext).pop();
              },
              onCancel: () {
                Navigator.of(dialogContext).pop();
              },
            );
          },
        );
      },
    );
  }

  Set<int> _getAllOwners() {
    return widget.vehicles.values.map((v) => v.owner).toSet();
  }

  bool _hasTimetable(Vehicle vehicle) {
    if (vehicle.orderListIndex == null) return false;
    final index = vehicle.orderListIndex!.toInt();
    final orderList = widget.orderLists[index];
    if (orderList == null) return false;
    return orderList.orders.any((o) => o.dispatchRecords != null);
  }

  bool _hasOrder(Vehicle vehicle) {
    return vehicle.orderListIndex != null;
  }

  bool _matchesFilter(Vehicle vehicle) {
    if (widget.filter.selectedTypes.isNotEmpty &&
        !widget.filter.selectedTypes.contains(vehicle.vehType)) {
      return false;
    }
    if (widget.filter.selectedOwners.isNotEmpty &&
        !widget.filter.selectedOwners.contains(vehicle.owner)) {
      return false;
    }
    if (widget.filter.hasTimetable == true && !_hasTimetable(vehicle)) {
      return false;
    }
    if (widget.filter.hasOrder == true && !_hasOrder(vehicle)) {
      return false;
    }
    return true;
  }

  List<MapEntry<int, Vehicle>> _getFilteredVehicles() {
    var filtered = widget.vehicles.entries
        .where((e) => _matchesFilter(e.value))
        .toList();
    filtered.sort((a, b) {
      final aHasName = a.value.name.isNotEmpty;
      final bHasName = b.value.name.isNotEmpty;
      if (aHasName && !bHasName) return -1;
      if (!aHasName && bHasName) return 1;
      return a.key.compareTo(b.key);
    });
    return filtered;
  }

  String _getVehicleDefaultName(VehType type, int id) {
    switch (type) {
      case VehType.train:
        return 'Train #$id';
      case VehType.roadVeh:
        return 'Road Vehicle #$id';
      case VehType.airCraft:
        return 'Aircraft #$id';
      case VehType.ship:
        return 'Ship #$id';
    }
  }

  IconData _getVehicleIcon(VehType type) {
    switch (type) {
      case VehType.train:
        return Icons.train;
      case VehType.roadVeh:
        return Icons.directions_bus;
      case VehType.airCraft:
        return Icons.flight;
      case VehType.ship:
        return Icons.directions_boat;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredVehicles = _getFilteredVehicles();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Vehicles (${filteredVehicles.length}/${widget.vehicles.length})',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: Icon(
                  Icons.filter_list,
                  color: widget.filter.isActive ? Colors.blue : null,
                ),
                onPressed: _showFilterDialog,
                tooltip: 'Filter',
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: filteredVehicles.isEmpty
              ? const Center(child: Text('No vehicles match filter'))
              : ListView.builder(
                  itemCount: filteredVehicles.length,
                  itemBuilder: (context, index) {
                    final entry = filteredVehicles[index];
                    final id = entry.key;
                    final vehicle = entry.value;
                    final isSelected = id == widget.selectedId;
                    final hasTimetable = _hasTimetable(vehicle);

                    return ListTile(
                      selected: isSelected,
                      leading: Icon(_getVehicleIcon(vehicle.vehType)),
                      title: Text(
                        vehicle.name.isNotEmpty
                            ? vehicle.name
                            : _getVehicleDefaultName(vehicle.vehType, id),
                      ),
                      subtitle: Row(
                        children: [
                          Text(
                            'ID: $id',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          Text(
                            ' | Owner: ${vehicle.owner}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                          if (hasTimetable) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Timetable',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.green,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      onTap: () => widget.onSelect(id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _FilterDialogContent extends StatelessWidget {
  final VehicleFilterState filter;
  final Set<int> allOwners;
  final void Function(VehicleFilterState) onFilterChanged;
  final VoidCallback onApply;
  final VoidCallback onCancel;

  const _FilterDialogContent({
    super.key,
    required this.filter,
    required this.allOwners,
    required this.onFilterChanged,
    required this.onApply,
    required this.onCancel,
  });

  String _getTypeLabel(VehType type) {
    switch (type) {
      case VehType.train:
        return 'Train';
      case VehType.roadVeh:
        return 'Road';
      case VehType.airCraft:
        return 'Aircraft';
      case VehType.ship:
        return 'Ship';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        padding: const EdgeInsets.all(20),
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter Vehicles',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(icon: const Icon(Icons.close), onPressed: onCancel),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Vehicle Type',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: VehType.values.map((type) {
                final isSelected = filter.selectedTypes.contains(type);
                return FilterChip(
                  label: Text(_getTypeLabel(type)),
                  selected: isSelected,
                  onSelected: (selected) {
                    final newTypes = Set<VehType>.from(filter.selectedTypes);
                    if (selected) {
                      newTypes.add(type);
                    } else {
                      newTypes.remove(type);
                    }
                    onFilterChanged(filter.copyWith(selectedTypes: newTypes));
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            const Text('Owner', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (allOwners.isEmpty)
              const Text('No owner info', style: TextStyle(color: Colors.grey))
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: allOwners.map((owner) {
                  final isSelected = filter.selectedOwners.contains(owner);
                  return FilterChip(
                    label: Text('Owner $owner'),
                    selected: isSelected,
                    onSelected: (selected) {
                      final newOwners = Set<int>.from(filter.selectedOwners);
                      if (selected) {
                        newOwners.add(owner);
                      } else {
                        newOwners.remove(owner);
                      }
                      onFilterChanged(
                        filter.copyWith(selectedOwners: newOwners),
                      );
                    },
                  );
                }).toList(),
              ),
            const SizedBox(height: 16),
            const Text('Other', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilterChip(
                  label: const Text('Has Timetable'),
                  selected: filter.hasTimetable == true,
                  onSelected: (selected) {
                    onFilterChanged(
                      filter.copyWith(
                        hasTimetable: selected ? true : null,
                        clearHasTimetable: !selected,
                      ),
                    );
                  },
                ),
                FilterChip(
                  label: const Text('Has Order'),
                  selected: filter.hasOrder == true,
                  onSelected: (selected) {
                    onFilterChanged(
                      filter.copyWith(
                        hasOrder: selected ? true : null,
                        clearHasOrder: !selected,
                      ),
                    );
                  },
                ),
              ],
            ),
            if (filter.isActive) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => onFilterChanged(const VehicleFilterState()),
                  child: const Text('Clear All'),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: onCancel, child: const Text('Cancel')),
                const SizedBox(width: 8),
                FilledButton(onPressed: onApply, child: const Text('Apply')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class VehicleDetailPanel extends StatelessWidget {
  final int vehicleId;
  final Vehicle vehicle;
  final OrderList? orderList;
  final int ticksPerMinute;

  const VehicleDetailPanel({
    super.key,
    required this.vehicleId,
    required this.vehicle,
    required this.orderList,
    required this.ticksPerMinute,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            child: TabBar(
              tabs: const [
                Tab(text: 'Orders'),
                Tab(text: 'Timetable'),
              ],
              labelColor: Theme.of(context).colorScheme.primary,
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                OrdersTab(orders: orderList?.orders ?? []),
                TimetableTab(
                  orders: orderList?.orders ?? [],
                  ticksPerMinute: ticksPerMinute,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class OrdersTab extends StatelessWidget {
  final List<Order> orders;

  const OrdersTab({super.key, required this.orders});

  String _getOrderTypeLabel(OrderType? type) {
    if (type == null) return '?';
    switch (type) {
      case OrderType.begin:
        return 'Begin';
      case OrderType.nothing:
        return 'Nothing';
      case OrderType.goToStation:
        return 'To Station';
      case OrderType.goToDepot:
        return 'To Depot';
      case OrderType.loading:
        return 'Loading';
      case OrderType.leaveStation:
        return 'Leave Station';
      case OrderType.dummy:
        return 'Dummy';
      case OrderType.goToWaypoint:
        return 'To Waypoint';
      case OrderType.conditional:
        return 'Conditional';
      case OrderType.implicit:
        return 'Implicit';
      case OrderType.end:
        return 'End';
      case OrderType.invaild:
        return 'Invalid';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Center(child: Text('No orders for this vehicle'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: orders.length,
      itemBuilder: (context, index) {
        final order = orders[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(child: Text('${index + 1}')),
            title: Text('Order #${index + 1}'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Type: ${_getOrderTypeLabel(order.ordType)}'),
                Text('Dest: ${order.dest ?? "?"}'),
                if (order.travelTime != null)
                  Text('Travel: ${order.travelTime} ticks'),
                if (order.waitTime != null)
                  Text('Wait: ${order.waitTime} ticks'),
              ],
            ),
            isThreeLine: true,
          ),
        );
      },
    );
  }
}

class TimetableTab extends StatelessWidget {
  final List<Order> orders;
  final int ticksPerMinute;

  const TimetableTab({
    super.key,
    required this.orders,
    required this.ticksPerMinute,
  });

  String _formatTicks(int ticks) {
    final ticksPerDay = ticksPerMinute * 60 * 24;
    final ticksPerHour = ticksPerMinute * 60;
    final days = ticks ~/ ticksPerDay;
    final hours = (ticks % ticksPerDay) ~/ ticksPerHour;
    final minutes = (ticks % ticksPerHour) ~/ ticksPerMinute;
    return '+${days}d ${hours}h ${minutes}m ($ticks ticks)';
  }

  @override
  Widget build(BuildContext context) {
    final ordersWithTimetable = orders
        .where((o) => o.dispatchRecords != null)
        .toList();

    if (ordersWithTimetable.isEmpty) {
      return const Center(
        child: Text('No timetable/dispatch records for this vehicle'),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: ordersWithTimetable.length,
      itemBuilder: (context, index) {
        final order = ordersWithTimetable[index];
        final dispatch = order.dispatchRecords!;

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order #${index + 1} - Timetable',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (dispatch.startTime != null)
                  Text('Start Time: ${dispatch.startTime} ticks'),
                if (dispatch.name != null && dispatch.name!.isNotEmpty)
                  Text('Name: ${dispatch.name}'),
                const SizedBox(height: 8),
                Text('Slots (${dispatch.slots.length}):'),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: dispatch.slots.asMap().entries.map((e) {
                    return Chip(label: Text(_formatTicks(e.value)));
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
