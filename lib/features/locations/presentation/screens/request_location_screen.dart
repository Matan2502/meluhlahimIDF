import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/domain/entities/location_entity.dart';
import '../../../map/presentation/providers/map_provider.dart';
import '../providers/locations_provider.dart';

class RequestLocationScreen extends ConsumerStatefulWidget {
  const RequestLocationScreen({super.key});

  @override
  ConsumerState<RequestLocationScreen> createState() =>
      _RequestLocationScreenState();
}

class _RequestLocationScreenState extends ConsumerState<RequestLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cityController = TextEditingController();
  final _notesController = TextEditingController();
  LocationType _type = LocationType.base;
  bool _submitting = false;
  LatLng? _picked;
  GoogleMapController? _pickerController;

  static const LatLng _israelCenter = LatLng(31.5, 34.9);

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _notesController.dispose();
    _pickerController?.dispose();
    super.dispose();
  }

  Future<void> _usePickerMyLocation() async {
    await ref.read(myLocationProvider.notifier).request();
    if (!mounted) return;
    final pos = ref.read(myLocationProvider).position;
    if (pos == null) {
      context.showSnack('לא ניתן לאתר מיקום נוכחי — אפשר הרשאת מיקום',
          isError: true);
      return;
    }
    final target = LatLng(pos.lat, pos.lng);
    setState(() => _picked = target);
    _pickerController?.animateCamera(CameraUpdate.newLatLngZoom(target, 14));
  }

  static IconData _iconFor(LocationType t) {
    switch (t) {
      case LocationType.base:
        return Icons.shield;
      case LocationType.trainStation:
        return Icons.train;
      case LocationType.busStation:
        return Icons.directions_bus;
      case LocationType.other:
        return Icons.place;
    }
  }

  static String _labelFor(LocationType t) {
    switch (t) {
      case LocationType.base:
        return 'בסיס';
      case LocationType.trainStation:
        return 'תחנת רכבת';
      case LocationType.busStation:
        return 'תחנה מרכזית';
      case LocationType.other:
        return 'אחר';
    }
  }

  String get _nameHint {
    switch (_type) {
      case LocationType.base:
        return 'לדוגמה: מחנה צריפין';
      case LocationType.trainStation:
        return 'לדוגמה: תחנת רכבת חיפה';
      case LocationType.busStation:
        return 'לדוגמה: תחנה מרכזית באר שבע';
      case LocationType.other:
        return 'לדוגמה: קניון עזריאלי';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final notes = _notesController.text.trim();
    final error = await ref.read(locationRequestControllerProvider).submit(
          name: _nameController.text.trim(),
          type: _type,
          city: _cityController.text.trim(),
          notes: notes.isEmpty ? null : notes,
          lat: _picked?.latitude,
          lng: _picked?.longitude,
        );

    if (!mounted) return;
    if (error == null) {
      context.showSnack('הבקשה נשלחה לאישור');
      context.pop();
    } else {
      setState(() => _submitting = false);
      context.showSnack(error, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('הוספת מיקום')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'בחר את סוג המקום — לא כל מקום הוא בסיס. הבקשה תישלח לאישור מנהל.',
                  style: context.text.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),
                const _FieldLabel('סוג המקום'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 2.4,
                  children: [
                    for (final t in LocationType.values)
                      _TypeCard(
                        icon: _iconFor(t),
                        label: _labelFor(t),
                        selected: _type == t,
                        onTap: _submitting
                            ? null
                            : () => setState(() => _type = t),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                const _FieldLabel('שם המקום'),
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  enabled: !_submitting,
                  validator: (v) => Validators.required(v, field: 'שם המקום'),
                  decoration: InputDecoration(
                    hintText: _nameHint,
                    prefixIcon: Icon(_iconFor(_type)),
                  ),
                ),
                const SizedBox(height: 16),
                const _FieldLabel('עיר'),
                TextFormField(
                  controller: _cityController,
                  textInputAction: TextInputAction.next,
                  enabled: !_submitting,
                  validator: (v) => Validators.required(v, field: 'עיר'),
                  decoration: const InputDecoration(
                    hintText: 'לדוגמה: ראשון לציון',
                    prefixIcon: Icon(Icons.location_city_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const _FieldLabel('מיקום על המפה'),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _submitting ? null : _usePickerMyLocation,
                      icon: const Icon(Icons.my_location, size: 18),
                      label: const Text('המיקום שלי'),
                    ),
                  ],
                ),
                Text(
                  _picked == null
                      ? 'הקש על המפה כדי לסמן את המיקום — בלי סימון, המקום לא יוצג במפה.'
                      : 'נקודה סומנה ✓',
                  style: TextStyle(
                    color: _picked == null
                        ? AppColors.textSecondary
                        : AppColors.statusClean,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 220,
                    child: GoogleMap(
                      initialCameraPosition: const CameraPosition(
                        target: _israelCenter,
                        zoom: 7,
                      ),
                      onMapCreated: (c) => _pickerController = c,
                      onTap: _submitting
                          ? null
                          : (pos) => setState(() => _picked = pos),
                      markers: _picked == null
                          ? const {}
                          : {
                              Marker(
                                markerId: const MarkerId('picked'),
                                position: _picked!,
                              ),
                            },
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      mapToolbarEnabled: false,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const _FieldLabel('הערות (אופציונלי)'),
                TextFormField(
                  controller: _notesController,
                  enabled: !_submitting,
                  maxLines: 3,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    hintText: 'פרטים נוספים שיעזרו באישור (כתובת מדויקת וכו׳)',
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send),
                    label: Text(_submitting ? 'שולח...' : 'שלח בקשה'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const _TypeCard({
    required this.icon,
    required this.label,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.primary.withValues(alpha: 0.18)
          : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.divider,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 20,
                  color:
                      selected ? AppColors.primaryLight : AppColors.textSecondary),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.textPrimary : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, right: 2),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    );
  }
}
