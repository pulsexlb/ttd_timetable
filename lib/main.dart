import 'package:flutter/material.dart';
import 'package:ttd_timetable/src/rust/api/read_sav.dart';
import 'package:ttd_timetable/src/rust/frb_generated.dart';
import 'package:ttd_timetable/pages/vehicles_viewer_page.dart';
import 'package:file_picker/file_picker.dart';

Future<void> main() async {
  await RustLib.init();
  runApp(const TtdTimetableApp());
}

class TtdTimetableApp extends StatelessWidget {
  const TtdTimetableApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TTD Timetable',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  SaveGame? _saveGame;
  String? _filePath;
  bool _isLoading = false;

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['sav'],
      );

      if (result != null && result.files.single.path != null) {
        setState(() {
          _isLoading = true;
        });

        final saveGame = await Future(
          () => readSav(filename: result.files.single.path!),
        );

        if (mounted) {
          setState(() {
            _filePath = result.files.single.path;
            _saveGame = saveGame;
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      print(e);
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading file: $e')));
      }
    }
  }

  void _setSaveGame(SaveGame saveGame, String filePath) {
    setState(() {
      _saveGame = saveGame;
      _filePath = filePath;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Row(
            children: [
              NavigationRail(
                selectedIndex: _selectedIndex,
                onDestinationSelected: _isLoading
                    ? null
                    : (index) {
                        setState(() {
                          _selectedIndex = index;
                        });
                      },
                labelType: NavigationRailLabelType.all,
                destinations: const [
                  NavigationRailDestination(
                    icon: Icon(Icons.info_outline),
                    selectedIcon: Icon(Icons.info),
                    label: Text('Info'),
                  ),
                  NavigationRailDestination(
                    icon: Icon(Icons.train_outlined),
                    selectedIcon: Icon(Icons.train),
                    label: Text('Vehicles'),
                  ),
                ],
              ),
              const VerticalDivider(thickness: 1, width: 1),
              Expanded(
                child: _selectedIndex == 0
                    ? HomePage(
                        saveGame: _saveGame,
                        filePath: _filePath,
                        onLoadSave: _setSaveGame,
                        onNavigateToViewer: () {
                          setState(() {
                            _selectedIndex = 1;
                          });
                        },
                        onPickFile: _pickFile,
                      )
                    : VehiclesViewerPage(
                        saveGame: _saveGame,
                        filePath: _filePath,
                      ),
              ),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(height: 16),
                        Text('Loading save file...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  final SaveGame? saveGame;
  final String? filePath;
  final void Function(SaveGame, String) onLoadSave;
  final VoidCallback onNavigateToViewer;
  final VoidCallback onPickFile;

  const HomePage({
    super.key,
    required this.saveGame,
    required this.filePath,
    required this.onLoadSave,
    required this.onNavigateToViewer,
    required this.onPickFile,
  });

  @override
  Widget build(BuildContext context) {
    if (saveGame == null) {
      return _buildNoFileView(context);
    }
    return _buildInfoView(context);
  }

  Widget _buildNoFileView(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.train, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No save file loaded',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onPickFile,
            icon: const Icon(Icons.folder_open),
            label: const Text('Load Save File'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoView(BuildContext context) {
    final vehCounts = <VehType, int>{};
    for (final veh in saveGame!.vehs.values) {
      vehCounts[veh.vehType] = (vehCounts[veh.vehType] ?? 0) + 1;
    }

    final orderListCount = saveGame!.ordl.length;
    final vehiclesWithOrders = saveGame!.vehs.values
        .where((v) => v.orderListIndex != null)
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Save File Info',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            filePath?.split('/').last ?? 'Unknown',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 32),
          _buildStatCard(
            context,
            'Total Vehicles',
            '${saveGame!.vehs.length}',
            Icons.directions_car,
          ),
          const SizedBox(height: 16),
          _buildStatCard(
            context,
            'Order Lists',
            '$orderListCount',
            Icons.format_list_numbered,
          ),
          const SizedBox(height: 16),
          _buildStatCard(
            context,
            'Vehicles with Orders',
            '$vehiclesWithOrders',
            Icons.checklist,
          ),
          const SizedBox(height: 16),
          _buildStatCard(
            context,
            'Ticks per Minute',
            '${saveGame!.pats.ticksPerMinute}',
            Icons.timer,
          ),
          const SizedBox(height: 32),
          Text(
            'Vehicles by Type',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: vehCounts.entries.map((e) {
              return SizedBox(
                width: 200,
                child: _buildTypeCard(context, e.key, e.value),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              FilledButton.icon(
                onPressed: onNavigateToViewer,
                icon: const Icon(Icons.visibility),
                label: const Text('View Vehicles'),
              ),
              const SizedBox(width: 16),
              OutlinedButton.icon(
                onPressed: onPickFile,
                icon: const Icon(Icons.folder_open),
                label: const Text('Change Save File'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String value,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                Text(value, style: Theme.of(context).textTheme.headlineMedium),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeCard(BuildContext context, VehType type, int count) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(_getVehicleIcon(type)),
            const SizedBox(width: 12),
            Text(
              '${type.name}: $count',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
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
