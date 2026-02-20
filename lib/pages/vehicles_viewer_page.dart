import 'package:flutter/material.dart';
import 'package:ttd_timetable/src/rust/api/read_sav.dart';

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

  void _selectVehicle(int vehicleId) {
    setState(() {
      _selectedVehicleId = vehicleId;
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
          width: 300,
          child: VehicleListPanel(
            vehicles: widget.saveGame!.vehs,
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

class VehicleListPanel extends StatelessWidget {
  final Map<int, Vehicle> vehicles;
  final int? selectedId;
  final void Function(int) onSelect;

  const VehicleListPanel({
    super.key,
    required this.vehicles,
    required this.selectedId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final sortedVehicles = vehicles.entries.toList()
      ..sort((a, b) {
        final aHasName = a.value.name.isNotEmpty;
        final bHasName = b.value.name.isNotEmpty;
        if (aHasName && !bHasName) return -1;
        if (!aHasName && bHasName) return 1;
        return a.key.compareTo(b.key);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Vehicles (${vehicles.length})',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView.builder(
            itemCount: sortedVehicles.length,
            itemBuilder: (context, index) {
              final entry = sortedVehicles[index];
              final id = entry.key;
              final vehicle = entry.value;
              final isSelected = id == selectedId;

              return ListTile(
                selected: isSelected,
                leading: Icon(_getVehicleIcon(vehicle.vehType)),
                title: Text(
                  vehicle.name.isNotEmpty ? vehicle.name : 'Train #$id',
                ),
                subtitle: Text(
                  'ID: $id | ${vehicle.vehType.name}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                onTap: () => onSelect(id),
              );
            },
          ),
        ),
      ],
    );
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
}

class VehicleDetailPanel extends StatelessWidget {
  final int vehicleId;
  final Vehicle vehicle;
  final OrderList? orderList;

  const VehicleDetailPanel({
    super.key,
    required this.vehicleId,
    required this.vehicle,
    required this.orderList,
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
                TimetableTab(orders: orderList?.orders ?? []),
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
                Text('Type: ${order.ordType ?? "?"}'),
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

  const TimetableTab({super.key, required this.orders});

  String _formatTicks(int ticks) {
    final days = ticks ~/ 106560;
    final hours = (ticks % 106560) ~/ 4440;
    final minutes = (ticks % 4440) ~/ 74;
    return '+$days:$hours:$minutes ($ticks)';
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
