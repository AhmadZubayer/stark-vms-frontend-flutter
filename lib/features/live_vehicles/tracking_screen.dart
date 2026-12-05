import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/fleet_scope.dart';
import '../../theme/app_theme.dart';
import 'live_position.dart';
import 'sse_client.dart';

class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key});

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

enum _Connection { connecting, live, reconnecting, forbidden }

class _TrackingScreenState extends State<TrackingScreen>
    with WidgetsBindingObserver {
  static const _dhaka = LatLng(23.7806, 90.4070);
  static const _streamPath = '/api/tracking/stream';
  static const _panelWidth = 320.0;

  final _mapController = MapController();
  StreamSubscription<List<LivePosition>>? _subscription;
  SseClient? _client;
  List<LivePosition> _vehicles = const [];
  String? _selectedId;
  String _search = '';
  _Connection _connection = _Connection.connecting;
  bool _fitted = false;
  bool _mapReady = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  void _open() {
    if (_client != null) return;
    final api = FleetScope.of(context);
    final client = SseClient(
      url: api.baseUri.resolve(_streamPath),
      tokenProvider: () async => api.session.token,
    );
    _client = client;
    setState(() => _connection = _Connection.connecting);
    _subscription = client.connect().listen(
      (positions) {
        if (!mounted || _client != client) return;
        setState(() {
          _vehicles = positions;
          _connection = _Connection.live;
        });
        _fitOnce();
      },
      onError: (Object error) {
        if (!mounted || _client != client) return;
        if (error == SseFailure.unauthorized) {
          api.session.close();
          return;
        }
        setState(() {
          _connection = error == SseFailure.forbidden
              ? _Connection.forbidden
              : _Connection.reconnecting;
        });
      },
    );
  }

  void _close() {
    _client?.dispose();
    _client = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  bool get _wide => MediaQuery.sizeOf(context).width >= 660;

  void _fitOnce() {
    if (_fitted ||
        !_mapReady ||
        !_vehicles.any((vehicle) => vehicle.hasPosition)) {
      return;
    }
    _fitted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fitFleet();
    });
  }

  void _fitFleet() {
    if (!_mapReady) return;
    final points = _vehicles
        .where((vehicle) => vehicle.hasPosition)
        .map((vehicle) => LatLng(vehicle.lat!, vehicle.lng!))
        .toList();
    if (points.isEmpty) {
      _mapController.move(_dhaka, 12, offset: _mapOffset());
      return;
    }
    if (points.length == 1) {
      _mapController.move(points.single, 14, offset: _mapOffset());
      return;
    }
    final insets = MediaQuery.paddingOf(context);
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        maxZoom: 15,
        padding: EdgeInsets.fromLTRB(
          _wide ? _panelWidth + 45 + insets.left : 26 + insets.left,
          42 + insets.top,
          40 + insets.right,
          _wide ? 32 + insets.bottom : _mobilePanelHeight + 38 + insets.bottom,
        ),
      ),
    );
  }

  double get _mobilePanelHeight => MediaQuery.sizeOf(context).height * .36;

  Offset _mapOffset() {
    final insets = MediaQuery.paddingOf(context);
    return _wide
        ? Offset((_panelWidth + 16) / 2, insets.top / 2)
        : Offset(0, -(_mobilePanelHeight + insets.bottom) / 2);
  }

  void _zoom(double step) {
    if (!_mapReady) return;
    final camera = _mapController.camera;
    _mapController.move(
      camera.center,
      (camera.zoom + step).clamp(3, 19).toDouble(),
    );
  }

  void _refresh() {
    _close();
    _open();
  }

  void _select(LivePosition vehicle, {required bool focusMap}) {
    setState(() => _selectedId = vehicle.vehicleId);
    if (focusMap && vehicle.hasPosition && _mapReady) {
      _mapController.move(
        LatLng(vehicle.lat!, vehicle.lng!),
        math.max(_mapController.camera.zoom, 14),
        offset: _mapOffset(),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _close();
    } else if (state == AppLifecycleState.resumed) {
      _open();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _close();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = _wide;
    final search = _search.trim().toLowerCase();
    final filtered = _vehicles
        .where(
          (vehicle) =>
              vehicle.vehicleNumber.toLowerCase().contains(search) ||
              (vehicle.driverName ?? '').toLowerCase().contains(search),
        )
        .toList();
    final online = _vehicles
        .where((vehicle) => (_connection == _Connection.live && vehicle.online))
        .length;
    final insets = MediaQuery.paddingOf(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _dhaka,
            initialZoom: 12,
            minZoom: 3,
            maxZoom: 19,
            backgroundColor: const Color(0xFFECEFEA),
            onMapReady: () {
              _mapReady = true;
              _fitOnce();
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.stark_vms_frontend',
            ),
            MarkerLayer(
              markers: [
                for (final vehicle in _vehicles.where(
                  (item) => item.hasPosition,
                ))
                  Marker(
                    point: LatLng(vehicle.lat!, vehicle.lng!),
                    width: 105,
                    height: 55,
                    child: GestureDetector(
                      onTap: () => _select(vehicle, focusMap: false),
                      child: _VehicleMarker(
                        position: vehicle,
                        connected: _connection == _Connection.live,
                        selected: vehicle.vehicleId == _selectedId,
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: EdgeInsets.only(bottom: insets.bottom, right: 4),
              child: SimpleAttributionWidget(
                source: const Text('OpenStreetMap contributors'),
                onTap: () =>
                    launchUrl(Uri.https('www.openstreetmap.org', '/copyright')),
              ),
            ),
          ],
        ),
        Positioned(
          top: 12 + insets.top,
          right: 14 + insets.right,
          child: _MapControls(
            onZoomIn: () => _zoom(1),
            onZoomOut: () => _zoom(-1),
            onFit: _fitFleet,
          ),
        ),
        Positioned(
          key: const ValueKey('live-locations-panel'),
          left: (wide ? 16 : 10) + insets.left,
          right: wide ? null : 10 + insets.right,
          top: wide ? 12 + insets.top : null,
          bottom: (wide ? 16 : 22) + insets.bottom,
          width: wide ? _panelWidth : null,
          height: wide ? null : _mobilePanelHeight,
          child: _sidebar(context, filtered, online),
        ),
      ],
    );
  }

  Widget _sidebar(
    BuildContext context,
    List<LivePosition> vehicles,
    int online,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = switch (_connection) {
      _Connection.live => '$online of ${_vehicles.length} online',
      _Connection.connecting => 'Connecting…',
      _Connection.reconnecting => 'Reconnecting…',
      _Connection.forbidden => 'Admin access required',
    };
    return Material(
      color: colors.surface,
      elevation: 8,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 10, 13, 9),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Live locations',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh live locations',
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 2, 6, 9),
                  child: Text(
                    label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _connection == _Connection.forbidden
                          ? colors.error
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
                TextField(
                  onChanged: (value) => setState(() => _search = value),
                  decoration: const InputDecoration(
                    hintText: 'Search vehicle or driver',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                    prefixIconConstraints: BoxConstraints(minWidth: 34),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: vehicles.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _search.trim().isNotEmpty
                            ? 'No matching vehicles.'
                            : _connection == _Connection.live
                            ? 'No tracked vehicles.'
                            : _connection == _Connection.forbidden
                            ? 'Sign in with an admin account to view live locations.'
                            : 'Waiting for vehicle locations…',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(10),
                    itemCount: vehicles.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final vehicle = vehicles[index];
                      return _VehicleTile(
                        vehicle: vehicle,
                        connected: _connection == _Connection.live,
                        selected: vehicle.vehicleId == _selectedId,
                        onSelect: () => _select(vehicle, focusMap: true),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _MapControls extends StatelessWidget {
  const _MapControls({
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFit,
  });
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFit;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _button(context, 'Zoom in', Icons.add_rounded, onZoomIn),
      const SizedBox(height: 6),
      _button(context, 'Zoom out', Icons.remove_rounded, onZoomOut),
      const SizedBox(height: 6),
      _button(context, 'Fit fleet on map', Icons.my_location_rounded, onFit),
    ],
  );

  Widget _button(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) => Material(
    shape: const CircleBorder(),
    elevation: 3,
    color: Theme.of(context).colorScheme.surface,
    clipBehavior: Clip.antiAlias,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(icon, size: 19),
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
    ),
  );
}

class _VehicleMarker extends StatelessWidget {
  const _VehicleMarker({
    required this.position,
    required this.selected,
    required this.connected,
  });

  final LivePosition position;
  final bool selected;
  final bool connected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = (connected && position.online)
        ? AppColors.deepBlue
        : theme.colorScheme.outline;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: selected ? AppColors.deepBlue : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(6),
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              position.vehicleNumber,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: selected ? Colors.white : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 3),
        Material(
          elevation: 2,
          color: color,
          shape: const CircleBorder(
            side: BorderSide(color: Colors.white, width: 2),
          ),
          child: SizedBox.square(
            dimension: selected ? 25 : 22,
            child: Transform.rotate(
              angle: position.heading * math.pi / 180,
              child: const Icon(
                Icons.navigation_rounded,
                color: Colors.white,
                size: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VehicleTile extends StatelessWidget {
  const _VehicleTile({
    required this.vehicle,
    required this.selected,
    required this.onSelect,
    required this.connected,
  });

  final LivePosition vehicle;
  final bool selected;
  final bool connected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final onlineColor = theme.brightness == Brightness.dark
        ? Color.lerp(AppColors.green, Colors.white, .4)!
        : AppColors.green;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final location = vehicle.hasPosition
        ? '${vehicle.lat!.toStringAsFixed(5)}, ${vehicle.lng!.toStringAsFixed(5)}'
        : 'Location pending';
    final updated = vehicle.lastUpdate?.toLocal();
    final time = updated == null
        ? ''
        : ' · ${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(updated))}';
    final driver = vehicle.driverName?.trim();
    return Material(
      color: selected ? colors.primary.withValues(alpha: .10) : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected
              ? colors.primary
              : colors.onSurface.withValues(alpha: .13),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelect,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      vehicle.vehicleNumber,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    (connected && vehicle.online) ? 'ONLINE' : 'OFFLINE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: (connected && vehicle.online)
                          ? onlineColor
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Text('$location$time', style: muted),
              if (driver != null && driver.isNotEmpty)
                Text(driver, style: muted),
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    child: _stat(
                      theme,
                      'Speed',
                      vehicle.hasPosition
                          ? '${vehicle.speedKmh.toStringAsFixed(0)} km/h'
                          : '—',
                    ),
                  ),
                  Expanded(
                    child: _stat(theme, 'Uptime today', vehicle.runtimeToday),
                  ),
                  Expanded(
                    child: _stat(theme, 'Idle today', vehicle.idleToday),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(ThemeData theme, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: theme.textTheme.bodySmall),
      Text(value, style: theme.textTheme.labelMedium),
    ],
  );
}
